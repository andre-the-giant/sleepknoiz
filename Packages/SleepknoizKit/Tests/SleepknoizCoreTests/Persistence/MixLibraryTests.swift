import Foundation
import Testing
@testable import SleepknoizCore

struct MixLibraryTests {
    private func mixer(_ ids: String...) -> MixerState {
        var state = MixerState()
        for id in ids { _ = state.add(id) }
        return state
    }

    @Test func builtInsComeFirstAndUseFreeSoundsOnly() {
        let library = MixLibrary()
        #expect(library.all.map(\.id) == BuiltInMixes.all.map(\.id))
        let free: Set = ["white", "pink", "brown", "rain"]
        #expect(BuiltInMixes.all.allSatisfy { Set($0.soundIDs).isSubset(of: free) })
        #expect(BuiltInMixes.all.allSatisfy { $0.isBuiltIn && $0.nameKey != nil })
    }

    @Test func savesTheMixerNewestFirst() {
        var library = MixLibrary()
        let first = library.save(name: "  Calm  ", from: mixer("rain"), now: Date(timeIntervalSince1970: 100))
        let second = library.save(name: "Storm", from: mixer("thunder", "wind"), now: Date(timeIntervalSince1970: 200))
        #expect(first?.name == "Calm")
        #expect(library.all.suffix(2).map(\.name) == ["Storm", "Calm"])
        #expect(second?.items.count == 2)
    }

    @Test func refusesEmptyMixesAndNames() {
        var library = MixLibrary()
        let v1 = library.save(name: "Nothing", from: MixerState())
        #expect(v1 == nil)
        let v2 = library.save(name: "   ", from: mixer("rain"))
        #expect(v2 == nil)
        #expect(library.userMixes.isEmpty)
    }

    @Test func longNamesAreShortened() {
        #expect(MixLibrary.cleanName(String(repeating: "a", count: 60))?.count == MixLibrary.maxNameLength)
    }

    @Test func builtInsCannotBeDeletedOrRenamed() {
        var library = MixLibrary()
        let v3 = library.delete(BuiltInMixes.rainyNight.id)
        #expect(!v3)
        let v4 = library.rename(BuiltInMixes.rainyNight.id, to: "Mine")
        #expect(!v4)
        #expect(library.all.count == 3)
    }

    @Test func renameAndDeleteUserMixes() throws {
        var library = MixLibrary()
        let savedMix = library.save(name: "Calm", from: mixer("rain"))
        let mix = try #require(savedMix)
        let v5 = library.rename(mix.id, to: "Calmer")
        #expect(v5)
        #expect(library.mix(id: mix.id)?.name == "Calmer")
        let v6 = library.rename(mix.id, to: " ")
        #expect(!v6)
        let v7 = library.delete(mix.id)
        #expect(v7)
        #expect(library.mix(id: mix.id) == nil)
    }

    @Test func favoritesWorkForBothKinds() throws {
        var library = MixLibrary()
        let savedMine = library.save(name: "Calm", from: mixer("rain"))
        let mine = try #require(savedMine)
        library.toggleFavorite(BuiltInMixes.softStatic.id)
        library.toggleFavorite(mine.id)
        #expect(Set(library.favorites.map(\.id)) == [BuiltInMixes.softStatic.id, mine.id])
        library.toggleFavorite(BuiltInMixes.softStatic.id)
        #expect(library.favorites.map(\.id) == [mine.id])
    }

    @Test func storeRoundTripsAndToleratesAMissingFile() throws {
        let dir = FileManager.default.temporaryDirectory.appending(path: "mixstore-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = MixStore(fileURL: dir.appending(path: "mixes.json"))
        #expect(try store.load() == MixLibrary())

        var library = MixLibrary()
        let saved = library.save(name: "Calm", from: mixer("rain", "pink"), now: Date(timeIntervalSince1970: 1_000))
        library.toggleFavorite(BuiltInMixes.deepRumble.id)
        library.lastMix = saved
        try store.save(library)
        #expect(try store.load() == library)
    }

    @Test func damagedFileThrows() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "bad-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try Data("{nope".utf8).write(to: url)
        #expect(throws: (any Error).self) { try MixStore(fileURL: url).load() }
    }

    @Test func mixStartsAClampedMixer() {
        let mix = Mix(name: "x", items: (0..<7).map { MixItem(soundID: "s\($0)", volume: 0.5) }, masterVolume: 2)
        #expect(mix.mixerState.count == 5)
        #expect(mix.mixerState.masterVolume == 1)
    }
}
