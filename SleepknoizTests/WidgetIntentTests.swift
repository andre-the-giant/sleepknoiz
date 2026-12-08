import Foundation
import SleepknoizCore
import Testing
@testable import Sleepknoiz

@MainActor
struct WidgetIntentTests {
    let defaults: UserDefaults
    let mixURL: URL

    init() {
        let suite = "tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        mixURL = FileManager.default.temporaryDirectory.appending(path: "mixes-\(UUID().uuidString).json")
    }

    private func makeApp() -> AppModel {
        AppModel(mixStore: MixStore(fileURL: mixURL), purchases: FakePurchaseService(), defaults: defaults)
    }

    @Test func snapshotListsFavoritesFirstWithSymbols() {
        let app = makeApp()
        app.toggleFavorite(BuiltInMixes.deepRumble)
        let snapshot = app.widgetSnapshot()
        #expect(snapshot.mixes.first?.id == BuiltInMixes.deepRumble.id)
        #expect(snapshot.mixes.first?.symbols == ["mountain.2", "cloud.rain"])
        #expect(snapshot.favorites.count == 1)
        #expect(!snapshot.isPlaying)
    }

    @Test func snapshotIsWrittenForTheWidget() async throws {
        let app = makeApp()
        await app.playFromIntent(mixID: BuiltInMixes.softStatic.id)
        for _ in 0..<40 where !WidgetSnapshot.load(from: defaults).isPlaying {
            try await Task.sleep(for: .milliseconds(50))
        }
        let saved = WidgetSnapshot.load(from: defaults)
        #expect(saved.isPlaying)
        #expect(saved.playingMixID == BuiltInMixes.softStatic.id)
        app.player.stopAll()
    }

    @Test func intentWithoutAMixPlaysTheLastMixOrRainyNight() async throws {
        let app = makeApp()
        await app.playFromIntent(mixID: nil)
        #expect(app.player.activeMix?.id == BuiltInMixes.rainyNight.id)
        app.player.stopAll()

        await app.playFromIntent(mixID: BuiltInMixes.softStatic.id)
        for _ in 0..<40 where app.library.lastMix?.id != BuiltInMixes.softStatic.id {
            try await Task.sleep(for: .milliseconds(20))
        }
        app.player.stopAll()
        await app.playFromIntent(mixID: nil)
        #expect(app.player.mixer.soundIDs == ["pink", "white"])
        app.player.stopAll()
    }

    @Test func snapshotRoundTrips() {
        let snapshot = WidgetSnapshot(lastMix: .init(id: UUID(), name: "Calm", symbols: ["leaf"], isFavorite: false),
                                      mixes: [], isPlaying: true, playingMixID: nil)
        snapshot.save(to: defaults)
        #expect(WidgetSnapshot.load(from: defaults) == snapshot)
    }
}
