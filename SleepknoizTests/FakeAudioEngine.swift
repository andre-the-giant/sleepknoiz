import SleepknoizCore
@testable import Sleepknoiz

/// Records calls and lets a test push engine events.
@MainActor
final class FakeAudioEngine: AudioEngineService {
    enum Call: Equatable {
        case start(String, Float), stop(String), volume(String, Float), master(Float)
        case pause, resume, stopAll
    }

    let events: AsyncStream<AudioEngineEvent>
    private let continuation: AsyncStream<AudioEngineEvent>.Continuation
    private(set) var calls: [Call] = []
    var startError: Error?

    init() {
        (events, continuation) = AsyncStream.makeStream()
    }

    func send(_ event: AudioEngineEvent) { continuation.yield(event) }

    func start(soundID: String, source: SoundSource, volume: Float) async throws {
        calls.append(.start(soundID, volume))
        if let startError { throw startError }
    }
    func stop(soundID: String) { calls.append(.stop(soundID)) }
    func setVolume(_ volume: Float, for soundID: String) { calls.append(.volume(soundID, volume)) }
    func setMasterVolume(_ volume: Float) { calls.append(.master(volume)) }
    func pause() { calls.append(.pause) }
    func resume() throws { calls.append(.resume) }
    func stopAll() { calls.append(.stopAll) }
}
