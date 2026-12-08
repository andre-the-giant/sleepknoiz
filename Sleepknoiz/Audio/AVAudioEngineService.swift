import AVFoundation
import SleepknoizCore
import os

/// The real audio engine: one `AVAudioEngine`, one source node per active sound.
///
/// - Generated noise → `AVAudioSourceNode` with a real-time-safe render block.
/// - Recorded sound → `AVAudioPlayerNode` looping a preloaded, crossfaded buffer.
/// - Per-sound volume on each node, master volume on the main mixer.
/// - Sounds fade in and out briefly, so nothing clicks.
/// - After a minute with nothing playing, the engine stops and the session is released.
@MainActor
final class AVAudioEngineService: AudioEngineService {
    let events: AsyncStream<AudioEngineEvent>
    private let continuation: AsyncStream<AudioEngineEvent>.Continuation

    private let session: AudioSessionController
    private let resolveFile: (String) -> URL?
    private var engine = AVAudioEngine()
    private var configurationObserver: NSObjectProtocol?
    private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "AudioEngine")

    private var voices: [String: Voice] = [:]
    private var pendingStarts: Set<String> = []
    private var masterVolume: Float = 1
    private var isPaused = false
    private var needsFullRestart = false
    private var wasPlayingBeforeInterruption = false
    private var idleStopTask: Task<Void, Never>?
    private var masterRamp: Task<Void, Never>?

    static let fadeIn: Duration = .milliseconds(300)
    static let fadeOut: Duration = .milliseconds(200)
    static let pauseFade: Duration = .milliseconds(150)
    static let idleTimeout: Duration = .seconds(60)

    private final class Voice {
        let soundID: String
        let source: SoundSource
        let node: AVAudioNode & AVAudioMixing
        let player: AVAudioPlayerNode?
        /// Decoded audio of a recorded sound, kept only while the sound is active.
        let buffer: AVAudioPCMBuffer?
        var volume: Float
        var ramp: Task<Void, Never>?
        var isStopping = false

        init(soundID: String, source: SoundSource, node: AVAudioNode & AVAudioMixing,
             player: AVAudioPlayerNode?, buffer: AVAudioPCMBuffer?, volume: Float) {
            self.soundID = soundID
            self.source = source
            self.node = node
            self.player = player
            self.buffer = buffer
            self.volume = volume
        }
    }

    init(session: AudioSessionController, resolveFile: @escaping (String) -> URL?) {
        self.session = session
        self.resolveFile = resolveFile
        (events, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(8))
        session.onEvent = { [weak self] event in self?.handle(event) }
        observeConfigurationChanges()
    }

    // MARK: - AudioEngineService

    func start(soundID: String, source: SoundSource, volume: Float) async throws {
        if let voice = voices[soundID] {
            voice.isStopping = false
            voice.volume = volume
            ramp(voice, to: volume, over: Self.fadeIn)
            if isPaused { try resume() }
            return
        }
        guard !pendingStarts.contains(soundID) else { return }
        pendingStarts.insert(soundID)
        defer { pendingStarts.remove(soundID) }

        var buffer: AVAudioPCMBuffer?
        if case .file(let name) = source {
            guard let url = resolveFile(name) else { throw AudioEngineError.fileNotFound(name) }
            buffer = try await LoopBufferLoader.load(url: url)
            // The sound may have been stopped, or started twice, while it was loading.
            guard pendingStarts.contains(soundID), voices[soundID] == nil else { return }
        }

        idleStopTask?.cancel()
        if !session.isActive { try session.activate() }

        let voice = makeVoice(soundID: soundID, source: source, volume: volume, buffer: buffer)
        voice.node.volume = 0
        voices[soundID] = voice

        if isPaused {
            try resume()
        } else {
            try startEngineIfNeeded()
        }
        play(voice)
        ramp(voice, to: volume, over: Self.fadeIn)
    }

    func stop(soundID: String) {
        pendingStarts.remove(soundID)
        guard let voice = voices[soundID], !voice.isStopping else { return }
        voice.isStopping = true
        guard engine.isRunning, !isPaused else {
            remove(voice)
            return
        }
        ramp(voice, to: 0, over: Self.fadeOut) { [weak self] in
            self?.remove(voice)
        }
    }

    func setVolume(_ volume: Float, for soundID: String) {
        guard let voice = voices[soundID], !voice.isStopping else { return }
        voice.ramp?.cancel()
        voice.volume = volume
        voice.node.volume = volume
    }

    func setMasterVolume(_ volume: Float) {
        masterVolume = volume
        if masterRamp == nil {
            engine.mainMixerNode.outputVolume = volume
        }
    }

    func pause() {
        guard !isPaused, !voices.isEmpty else { return }
        isPaused = true
        rampMaster(toZero: true, over: Self.pauseFade) { [weak self] in
            guard let self, self.isPaused else { return }
            self.engine.pause()
            self.scheduleIdleStop()
        }
    }

    func resume() throws {
        idleStopTask?.cancel()
        isPaused = false
        guard !voices.isEmpty else { return }
        if !session.isActive { try session.activate() }
        let restartPlayers = needsFullRestart
        engine.mainMixerNode.outputVolume = 0
        try startEngineIfNeeded()
        if restartPlayers {
            voices.values.forEach(play)
        }
        rampMaster(toZero: false, over: Self.fadeIn)
    }

    func stopAll() {
        pendingStarts.removeAll()
        for voice in voices.values { remove(voice) }
        isPaused = false
    }

    // MARK: - Graph

    private var outputSampleRate: Double {
        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        return rate > 0 ? rate : session.sampleRate
    }

    private func makeVoice(soundID: String, source: SoundSource, volume: Float,
                           buffer: AVAudioPCMBuffer?) -> Voice {
        switch source {
        case .generated(let color):
            let format = AVAudioFormat(standardFormatWithSampleRate: outputSampleRate, channels: 2)!
            let node = NoiseSourceNode.make(color: color, format: format)
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            return Voice(soundID: soundID, source: source, node: node, player: nil, buffer: nil, volume: volume)
        case .file:
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: buffer?.format)
            return Voice(soundID: soundID, source: source, node: player, player: player,
                         buffer: buffer, volume: volume)
        }
    }

    private func play(_ voice: Voice) {
        guard let player = voice.player, let buffer = voice.buffer, engine.isRunning else { return }
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()
    }

    private func remove(_ voice: Voice) {
        voice.ramp?.cancel()
        voice.player?.stop()
        engine.disconnectNodeOutput(voice.node)
        engine.detach(voice.node)
        if voices[voice.soundID] === voice {
            voices[voice.soundID] = nil
        }
        if voices.isEmpty {
            // Nothing left to render: stop doing work now, release the session later.
            masterRamp?.cancel()
            masterRamp = nil
            engine.pause()
            engine.mainMixerNode.outputVolume = masterVolume
            scheduleIdleStop()
        }
    }

    private func startEngineIfNeeded() throws {
        guard !engine.isRunning else { return }
        engine.prepare()
        try engine.start()
        needsFullRestart = false
    }

    private func scheduleIdleStop() {
        idleStopTask?.cancel()
        idleStopTask = Task { [weak self] in
            try? await Task.sleep(for: Self.idleTimeout)
            guard !Task.isCancelled, let self, self.isPaused || self.voices.isEmpty else { return }
            self.engine.stop()
            self.needsFullRestart = true
            self.session.deactivate()
            self.log.info("Engine stopped after idle timeout")
        }
    }

    // MARK: - Ramps

    private func ramp(_ voice: Voice, to target: Float, over duration: Duration,
                      then completion: (@MainActor () -> Void)? = nil) {
        voice.ramp?.cancel()
        let node = voice.node
        let start = node.volume
        voice.ramp = Task {
            let steps = Self.steps(for: duration)
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(15))
                if Task.isCancelled { return }
                node.volume = start + (target - start) * Float(step) / Float(steps)
            }
            completion?()
        }
    }

    /// Ramps the main mixer to zero, or back up to the current master volume.
    /// Reading `masterVolume` at each step lets the sleep timer keep fading during a ramp.
    private func rampMaster(toZero: Bool, over duration: Duration,
                            then completion: (@MainActor () -> Void)? = nil) {
        masterRamp?.cancel()
        let mixer = engine.mainMixerNode
        let start = mixer.outputVolume
        masterRamp = Task { [weak self] in
            let steps = Self.steps(for: duration)
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(15))
                guard !Task.isCancelled, let self else { return }
                let target = toZero ? 0 : self.masterVolume
                mixer.outputVolume = start + (target - start) * Float(step) / Float(steps)
            }
            self?.masterRamp = nil
            completion?()
        }
    }

    private static func steps(for duration: Duration) -> Int {
        max(1, Int(duration / .milliseconds(15)))
    }

    // MARK: - System events

    private func handle(_ event: AudioSessionController.Event) {
        switch event {
        case .interruptionBegan:
            wasPlayingBeforeInterruption = !isPaused && !voices.isEmpty
            guard wasPlayingBeforeInterruption else { return }
            masterRamp?.cancel()
            masterRamp = nil
            isPaused = true
            engine.pause()
            continuation.yield(.interrupted)

        case .interruptionEnded(let shouldResume):
            let resumeNow = shouldResume && wasPlayingBeforeInterruption
            wasPlayingBeforeInterruption = false
            guard resumeNow else {
                if isPaused { scheduleIdleStop() }
                return
            }
            do {
                // The system may have stopped the engine: restart the players from scratch.
                needsFullRestart = true
                try resume()
                continuation.yield(.resumed)
            } catch {
                log.error("Resume after interruption failed: \(error.localizedDescription)")
                scheduleIdleStop()
            }

        case .routeLost:
            guard !isPaused, !voices.isEmpty else { return }
            pause()
            continuation.yield(.routeLost)

        case .mediaServicesReset:
            rebuild(withNewEngine: true)
            continuation.yield(.mediaReset)
        }
    }

    private func observeConfigurationChanges() {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuild(withNewEngine: false) }
        }
    }

    /// Rebuilds the graph after the hardware changed (sample rate, route) or the media services
    /// restarted, then restores every sound at its volume.
    private func rebuild(withNewEngine: Bool) {
        let snapshot = voices.values.filter { !$0.isStopping }
        for voice in voices.values {
            voice.ramp?.cancel()
            voice.player?.stop()
            engine.detach(voice.node)
        }
        voices.removeAll()
        masterRamp?.cancel()
        masterRamp = nil

        if withNewEngine {
            engine = AVAudioEngine()
            observeConfigurationChanges()
        } else {
            engine.stop()
        }
        engine.mainMixerNode.outputVolume = masterVolume
        guard !snapshot.isEmpty else { return }

        for old in snapshot {
            let voice = makeVoice(soundID: old.soundID, source: old.source, volume: old.volume, buffer: old.buffer)
            voice.node.volume = old.volume
            voices[old.soundID] = voice
        }
        guard !isPaused else {
            needsFullRestart = true
            return
        }
        do {
            if !session.isActive { try session.activate() }
            try startEngineIfNeeded()
            voices.values.forEach(play)
        } catch {
            log.error("Engine rebuild failed: \(error.localizedDescription)")
        }
    }
}
