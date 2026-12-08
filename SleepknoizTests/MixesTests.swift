import Foundation
import SleepknoizCore
import Testing
@testable import Sleepknoiz

@MainActor
struct MixesTests {
    let engine = FakeAudioEngine()
    private let player: PlayerModel

    init() {
        player = PlayerModel(engine: engine)
    }

    @Test func playingAMixSkipsLockedSoundsAndNamesTheMix() async {
        let mix = Mix(name: "Storm", items: [MixItem(soundID: "rain", volume: 0.5), MixItem(soundID: "thunder", volume: 0.9)],
                      masterVolume: 0.6)
        await player.play(mix) { $0 == "thunder" ? nil : .file("\($0).m4a") }
        #expect(player.mixer.soundIDs == ["rain"])
        #expect(player.mixer.volume(for: "rain") == 0.5)
        #expect(player.mixer.masterVolume == 0.6)
        #expect(player.isPlaying)
        // Only part of the mix plays, so it is not "that mix" any more.
        #expect(player.activeMix == nil)
    }

    @Test func activeMixFollowsTheSounds() async {
        await player.play(BuiltInMixes.softStatic) { _ in .generated(.pink) }
        #expect(player.activeMix?.id == BuiltInMixes.softStatic.id)
        player.setVolume(0.1, for: "pink")
        #expect(player.activeMix?.id == BuiltInMixes.softStatic.id)
        player.remove("white")
        #expect(player.activeMix == nil)
    }

    @Test func switchingMixesKeepsTheTimer() async {
        await player.play(BuiltInMixes.softStatic) { _ in .generated(.pink) }
        player.setTimer(.seconds(1800))
        await player.play(BuiltInMixes.deepRumble) { _ in .generated(.brown) }
        #expect(player.timer != nil)
        #expect(player.mixer.soundIDs == ["brown", "rain"])
    }

    @Test func aMixWithNothingPlayableStopsCleanly() async {
        await player.play(BuiltInMixes.rainyNight) { _ in nil }
        #expect(player.mixer.isEmpty)
        #expect(!player.isPlaying)
    }

    @Test func appModelSavesRenamesAndPersists() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "mixes-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let store = MixStore(fileURL: url)
        let app = AppModel(mixStore: store)
        await app.play(BuiltInMixes.softStatic)
        let saved = try #require(app.saveCurrentMix(named: "Mine"))
        app.rename(saved, to: "Ours")
        app.toggleFavorite(BuiltInMixes.deepRumble)

        var onDisk = MixLibrary()
        for _ in 0..<40 {
            try await Task.sleep(for: .milliseconds(50))
            onDisk = try store.load()
            if onDisk.lastMix != nil, onDisk.userMixes.first?.name == "Ours", !onDisk.favoriteBuiltInIDs.isEmpty { break }
        }
        #expect(onDisk.userMixes.map(\.name) == ["Ours"])
        #expect(onDisk.favoriteBuiltInIDs == [BuiltInMixes.deepRumble.id])
        #expect(onDisk.lastMix?.items.map(\.soundID) == ["pink", "white"])

        app.delete(saved)
        #expect(app.library.userMixes.isEmpty)
        app.player.stopAll()
    }
}
