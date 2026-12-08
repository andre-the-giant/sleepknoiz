import Foundation
import Observation
import SleepknoizCore
import os

/// What is playing, and the only object that talks to the audio engine.
/// The rules live in the pure `MixerState`; this model applies them to the engine.
@MainActor
@Observable
final class PlayerModel {
    private(set) var mixer = MixerState()
    private(set) var isPlaying = false
    /// Goes up each time a sixth sound is refused, so the UI can react.
    private(set) var limitReachedCount = 0
    /// `nil` means "play until I stop".
    private(set) var timer: SleepTimer?
    /// The saved mix that was last loaded, if any.
    private(set) var loadedMix: Mix?

    @ObservationIgnored private let engine: AudioEngineService
    @ObservationIgnored private let now: () -> ContinuousClock.Instant
    @ObservationIgnored private var timerGain: Float = 1
    @ObservationIgnored private var timerTask: Task<Void, Never>?
    @ObservationIgnored private var eventsTask: Task<Void, Never>?
    @ObservationIgnored private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "Player")

    init(engine: AudioEngineService, now: @escaping () -> ContinuousClock.Instant = { .now }) {
        self.engine = engine
        self.now = now
        let events = engine.events
        eventsTask = Task { [weak self] in
            for await event in events {
                self?.handle(event)
            }
        }
    }

    /// Active sounds and their volumes.
    var volumes: [String: Float] {
        Dictionary(uniqueKeysWithValues: mixer.items.map { ($0.soundID, $0.volume) })
    }

    /// The loaded mix, as long as the same sounds are still playing (volumes may differ).
    var activeMix: Mix? {
        guard let loadedMix, !mixer.isEmpty, Set(loadedMix.soundIDs) == Set(mixer.soundIDs) else { return nil }
        return loadedMix
    }

    /// Replaces the mix. `source` returns `nil` for sounds that cannot play (locked, unknown):
    /// they are skipped and the rest plays. A running sleep timer keeps going.
    func play(_ mix: Mix, source: (String) -> SoundSource?) async {
        engine.stopAll()
        mixer.removeAll()
        setMasterVolume(mix.masterVolume)
        loadedMix = mix
        for item in mix.mixerState.items {
            guard let itemSource = source(item.soundID) else { continue }
            await add(item.soundID, source: itemSource, volume: item.volume)
        }
        if mixer.isEmpty {
            isPlaying = false
            setTimer(nil)
        } else if let current = timer, current.isPaused {
            timer?.resume(at: now())
            runTimer()
        }
    }

    /// Names the current sounds after a mix that was just saved from them.
    func adopt(_ mix: Mix) {
        loadedMix = mix
    }

    func isActive(_ soundID: String) -> Bool {
        mixer.contains(soundID)
    }

    /// Plays the sound, or stops it if it is already in the mix.
    func toggle(_ soundID: String, source: SoundSource) async {
        if mixer.contains(soundID) {
            remove(soundID)
        } else {
            await add(soundID, source: source)
        }
    }

    /// Adds a sound to the mix. Refused politely when five are already playing.
    @discardableResult
    func add(_ soundID: String, source: SoundSource, volume: Float = MixerState.defaultVolume) async -> MixerState.AddResult {
        let result = mixer.add(soundID, volume: volume)
        switch result {
        case .alreadyActive:
            return result
        case .limitReached:
            limitReachedCount += 1
            return result
        case .added:
            break
        }
        isPlaying = true
        do {
            try await engine.start(soundID: soundID, source: source, volume: mixer.volume(for: soundID) ?? volume)
        } catch {
            log.error("Could not start \(soundID): \(error.localizedDescription)")
            mixer.remove(soundID)
            if mixer.isEmpty { isPlaying = false }
        }
        return result
    }

    func remove(_ soundID: String) {
        guard mixer.remove(soundID) else { return }
        engine.stop(soundID: soundID)
        if mixer.isEmpty {
            isPlaying = false
            setTimer(nil)
        }
    }

    func setVolume(_ volume: Float, for soundID: String) {
        guard let applied = mixer.setVolume(volume, for: soundID) else { return }
        engine.setVolume(applied, for: soundID)
    }

    func setMasterVolume(_ volume: Float) {
        engine.setMasterVolume(mixer.setMasterVolume(volume) * timerGain)
    }

    func play() {
        if !isPlaying { togglePlayback() }
    }

    func pause() {
        if isPlaying { togglePlayback() }
    }

    /// Pauses or resumes the whole mix.
    func togglePlayback() {
        if isPlaying {
            engine.pause()
            isPlaying = false
            timer?.pause(at: now())
            timerTask?.cancel()
        } else if !mixer.isEmpty {
            do {
                try engine.resume()
                isPlaying = true
                if timer != nil {
                    timer?.resume(at: now())
                    runTimer()
                }
            } catch {
                log.error("Could not resume: \(error.localizedDescription)")
            }
        }
    }

    func stopAll() {
        engine.stopAll()
        mixer.removeAll()
        isPlaying = false
        setTimer(nil)
    }

    // MARK: - Sleep timer

    /// Starts a sleep timer, or cancels it with `nil`. A paused mix starts with a paused timer.
    func setTimer(_ duration: Duration?) {
        timerTask?.cancel()
        timerTask = nil
        guard let duration, !mixer.isEmpty else {
            timer = nil
            applyTimerGain(1)
            return
        }
        var newTimer = SleepTimer(duration: duration, now: now())
        if !isPlaying { newTimer.pause(at: now()) }
        timer = newTimer
        applyTimerGain(1)
        if isPlaying { runTimer() }
    }

    func timerRemaining(at instant: ContinuousClock.Instant) -> Duration? {
        timer?.remaining(at: instant)
    }

    /// Wakes up rarely until the fade, then ten times a second to lower the volume smoothly.
    /// An interruption does not move the deadline: the sound still stops when you chose.
    private func runTimer() {
        timerTask?.cancel()
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let timer = self.timer, !timer.isPaused else { return }
                let instant = self.now()
                if timer.isFinished(at: instant) {
                    self.stopAll()
                    return
                }
                self.applyTimerGain(timer.gain(at: instant))
                let untilFade = timer.remaining(at: instant) - timer.fadeLength
                let step: Duration = untilFade > .zero ? min(untilFade, .seconds(30)) : .milliseconds(100)
                try? await Task.sleep(for: step)
            }
        }
    }

    private func applyTimerGain(_ gain: Float) {
        guard gain != timerGain else { return }
        timerGain = gain
        engine.setMasterVolume(mixer.masterVolume * gain)
    }

    private func handle(_ event: AudioEngineEvent) {
        switch event {
        case .interrupted, .routeLost: isPlaying = false
        case .resumed: isPlaying = !mixer.isEmpty
        case .mediaReset: break
        }
    }
}
