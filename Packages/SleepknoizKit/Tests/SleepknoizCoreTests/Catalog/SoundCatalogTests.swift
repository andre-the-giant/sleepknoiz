import Foundation
import Testing
@testable import SleepknoizCore

struct SoundCatalogTests {
    static let repoRoot = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    static func shippedCatalog() throws -> SoundCatalog {
        try SoundCatalog(data: Data(contentsOf: repoRoot.appending(path: "Sleepknoiz/Resources/Catalog.json")))
    }

    static func sample(freeSounds: Int = 4, bundleIncludes: [String] = ["calm"]) -> SoundCatalog {
        var sounds = (0..<freeSounds).map {
            Sound(id: "f\($0)", nameKey: "sound.f\($0)", symbol: "waveform", source: .generated(.white), pack: "free")
        }
        sounds.append(Sound(id: "sea", nameKey: "sound.sea", symbol: "water.waves", source: .file("sea.m4a"), pack: "calm"))
        return SoundCatalog(Catalog(
            version: 1,
            packs: [
                Pack(id: "free", nameKey: "pack.free", symbol: "gift", productID: nil),
                Pack(id: "calm", nameKey: "pack.calm", symbol: "leaf", productID: "com.example.calm"),
            ],
            bundle: PackBundle(productID: "com.example.all", nameKey: "pack.all", includes: bundleIncludes),
            sounds: sounds
        ))
    }

    @Test func shippedCatalogIsValid() throws {
        let catalog = try Self.shippedCatalog()
        #expect(catalog.validationIssues() == [])
        #expect(catalog.packs.first?.isFree == true)
        #expect(catalog.catalog.sounds.count == 25)
    }

    @Test func shippedProductIDsMatchThePlan() throws {
        let catalog = try Self.shippedCatalog()
        let ids = Set(catalog.packs.compactMap(\.productID) + [catalog.bundle.productID])
        let expected = Set(["rainstorm", "forests", "water", "home", "all"].map { "com.yourwebsquad.sleepknoiz.pack.\($0)" })
        #expect(ids == expected)
    }

    @Test func freeSoundsAreNeverLocked() {
        let catalog = Self.sample()
        #expect(!catalog.isLocked("f0", unlockedPacks: []))
    }

    @Test func paidSoundsUnlockWithTheirPack() {
        let catalog = Self.sample()
        #expect(catalog.isLocked("sea", unlockedPacks: []))
        #expect(catalog.isLocked("sea", unlockedPacks: ["other"]))
        #expect(!catalog.isLocked("sea", unlockedPacks: ["calm"]))
    }

    @Test func unknownSoundsAreLocked() {
        #expect(Self.sample().isLocked("nope", unlockedPacks: ["calm"]))
    }

    @Test func lookups() {
        let catalog = Self.sample()
        #expect(catalog.sound(id: "sea")?.pack == "calm")
        #expect(catalog.pack(ofSound: "f1")?.id == "free")
        #expect(catalog.sounds(in: "free").count == 4)
        #expect(catalog.fileNames == ["sea.m4a"])
    }

    @Test func freePackMustHaveFourSounds() {
        #expect(Self.sample(freeSounds: 3).validationIssues().contains { $0.contains("exactly 4") })
    }

    @Test func bundleMustCoverEveryPaidPack() {
        #expect(Self.sample(bundleIncludes: []).validationIssues().contains { $0.contains("does not include: calm") })
        #expect(Self.sample(bundleIncludes: ["calm", "free"]).validationIssues().contains { $0.contains("unknown or free") })
    }

    @Test func duplicatesAndDanglingPacksAreReported() {
        var raw = Self.sample().catalog
        raw.sounds.append(raw.sounds[0])
        raw.sounds.append(Sound(id: "lost", nameKey: "sound.lost", symbol: "x", source: .file("lost.m4a"), pack: "ghost"))
        let issues = SoundCatalog(raw).validationIssues()
        #expect(issues.contains { $0.contains("Duplicate sound ids: f0") })
        #expect(issues.contains { $0.contains("unknown pack ghost") })
    }
}
