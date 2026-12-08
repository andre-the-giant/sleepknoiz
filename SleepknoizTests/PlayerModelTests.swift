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
        #expect(engine.calls == [.start("pink", MixerState.defaultVolume)])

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

    @Test func sixthSoundIsRefusedAndCounted() async {
        for color in ["a", "b", "c", "d", "e"] {
            await player.toggle(color, source: .generated(.white))
        }
        let startsBefore = engine.calls.count
        let result = await player.add("f", source: .generated(.pink))
        #expect(result == .limitReached)
        #expect(player.limitReachedCount == 1)
        #expect(!player.isActive("f"))
        #expect(engine.calls.count == startsBefore)
    }

    @Test func volumesAreClampedAndSentToTheEngine() async {
        await player.toggle("rain", source: .file("rain.m4a"))
        player.setVolume(1.4, for: "rain")
        player.setMasterVolume(0.5)
        player.setVolume(0.3, for: "missing")
        #expect(player.volumes["rain"] == 1)
        #expect(player.mixer.masterVolume == 0.5)
        #expect(engine.calls.suffix(2) == [.volume("rain", 1), .master(0.5)])
    }

    @Test func menuVolumeStepPicksTheNearest() {
        #expect(SoundGridView.volumeStep(0.68) == 0.7)
        #expect(SoundGridView.volumeStep(0.1) == 0.25)
        #expect(SoundGridView.volumeStep(0.9) == 1)
    }

    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<100 where !condition() {
            await Task.yield()
        }
    }
}
