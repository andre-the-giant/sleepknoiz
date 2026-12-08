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

    @ObservationIgnored private let engine: AudioEngineService
    @ObservationIgnored private var eventsTask: Task<Void, Never>?
    @ObservationIgnored private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "Player")

    init(engine: AudioEngineService) {
        self.engine = engine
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
        if mixer.isEmpty { isPlaying = false }
    }

    func setVolume(_ volume: Float, for soundID: String) {
        guard let applied = mixer.setVolume(volume, for: soundID) else { return }
        engine.setVolume(applied, for: soundID)
    }

    func setMasterVolume(_ volume: Float) {
        engine.setMasterVolume(mixer.setMasterVolume(volume))
    }

    /// Pauses or resumes the whole mix.
    func togglePlayback() {
        if isPlaying {
            engine.pause()
            isPlaying = false
        } else if !mixer.isEmpty {
            do {
                try engine.resume()
                isPlaying = true
            } catch {
                log.error("Could not resume: \(error.localizedDescription)")
            }
        }
    }

    func stopAll() {
        engine.stopAll()
        mixer.removeAll()
        isPlaying = false
    }

    private func handle(_ event: AudioEngineEvent) {
        switch event {
        case .interrupted, .routeLost: isPlaying = false
        case .resumed: isPlaying = !mixer.isEmpty
        case .mediaReset: break
        }
    }
}
