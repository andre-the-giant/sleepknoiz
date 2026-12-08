/// Something the audio engine reports on its own (not in reply to a call).
public enum AudioEngineEvent: Sendable, Equatable {
    /// The system interrupted playback (a call, an alarm, Siri). Playback is paused.
    case interrupted
    /// Playback resumed after an interruption that allowed it.
    case resumed
    /// Headphones or a Bluetooth device went away. Playback is paused.
    case routeLost
    /// The media services restarted. The engine was rebuilt and playback restored.
    case mediaReset
}

/// The audio engine as the rest of the app sees it. `PlayerModel` is its only caller.
/// The real implementation wraps `AVAudioEngine`; tests use a fake.
@MainActor
public protocol AudioEngineService: AnyObject {
    /// Events the engine reports on its own. There is a single consumer.
    var events: AsyncStream<AudioEngineEvent> { get }

    /// Starts a sound (with a short fade-in) and starts the engine if needed.
    func start(soundID: String, source: SoundSource, volume: Float) async throws
    /// Stops a sound with a short fade-out.
    func stop(soundID: String)
    func setVolume(_ volume: Float, for soundID: String)
    /// Master volume, 0...1. The sleep timer fades through it.
    func setMasterVolume(_ volume: Float)
    /// Pauses every sound. The engine stops fully after a minute of silence.
    func pause()
    /// Resumes after `pause()`.
    func resume() throws
    /// Stops every sound and releases its buffers.
    func stopAll()
}
