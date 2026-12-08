import SleepknoizCore
import Testing
@testable import Sleepknoiz

@MainActor
struct PlayerModelTests {
    let engine = FakeAudioEngine()
    var player: PlayerModel { model }
    private let model: PlayerModel

    init() {
        model = PlayerModel(engine: engine)
    }

    @Test func toggleStartsThenStopsASound() async {
        await player.toggle("pink", source: .generated(.pink))
        #expect(player.isActive("pink"))
        #expect(player.isPlaying)
        #expect(engine.calls == [.start("pink", PlayerModel.defaultVolume)])

        await player.toggle("pink", source: .generated(.pink))
        #expect(!player.isActive("pink"))
        #expect(!player.isPlaying)
        #expect(engine.calls.last == .stop("pink"))
    }

    @Test func failedStartLeavesNothingActive() async {
        engine.startError = AudioEngineError.fileNotFound("rain.m4a")
        await player.toggle("rain", source: .file("rain.m4a"))
        #expect(!player.isActive("rain"))
        #expect(!player.isPlaying)
    }

    @Test func pauseAndResume() async {
        await player.toggle("white", source: .generated(.white))
        player.togglePlayback()
        #expect(!player.isPlaying)
        #expect(player.isActive("white"))
        player.togglePlayback()
        #expect(player.isPlaying)
        #expect(engine.calls.suffix(2) == [.pause, .resume])
    }

    @Test func playWithNothingActiveDoesNothing() {
        player.togglePlayback()
        #expect(!player.isPlaying)
        #expect(engine.calls.isEmpty)
    }

    @Test func interruptionAndRouteLossPause() async {
        await player.toggle("brown", source: .generated(.brown))
        engine.send(.interrupted)
        await waitUntil { !player.isPlaying }
        #expect(!player.isPlaying)

        engine.send(.resumed)
        await waitUntil { player.isPlaying }
        #expect(player.isPlaying)

        engine.send(.routeLost)
        await waitUntil { !player.isPlaying }
        #expect(!player.isPlaying)
        #expect(player.isActive("brown"))
    }

    @Test func stopAllClearsTheMix() async {
        await player.toggle("white", source: .generated(.white))
        await player.toggle("pink", source: .generated(.pink))
        player.stopAll()
        #expect(player.volumes.isEmpty)
        #expect(!player.isPlaying)
        #expect(engine.calls.last == .stopAll)
    }

    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<100 where !condition() {
            await Task.yield()
        }
    }
}
