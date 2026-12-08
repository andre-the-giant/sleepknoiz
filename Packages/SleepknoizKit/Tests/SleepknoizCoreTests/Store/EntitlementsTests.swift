import Foundation
import Testing
@testable import SleepknoizCore

struct EntitlementsTests {
    let catalog: SoundCatalog

    init() throws {
        catalog = try SoundCatalogTests.shippedCatalog()
    }

    private func id(_ pack: String) -> String { "com.yourwebsquad.sleepknoiz.pack.\(pack)" }

    @Test func nothingOwnedUnlocksNothing() {
        #expect(Entitlements().unlockedPacks(in: catalog).isEmpty)
    }

    @Test func aPackUnlocksItself() {
        let owned = Entitlements(productIDs: [id("nature")])
        #expect(owned.unlockedPacks(in: catalog) == ["nature"])
        #expect(!catalog.isLocked("forest", unlockedPacks: owned.unlockedPacks(in: catalog)))
        #expect(catalog.isLocked("thunder", unlockedPacks: owned.unlockedPacks(in: catalog)))
    }

    @Test func theBundleUnlocksEveryPack() {
        let owned = Entitlements(productIDs: [id("all")])
        #expect(owned.unlockedPacks(in: catalog) == ["rainstorm", "nature", "home", "baby"])
        #expect(owned.ownsEverything(in: catalog))
    }

    @Test func allFourPacksAlsoOwnEverything() {
        let owned = Entitlements(productIDs: Set(["rainstorm", "nature", "home", "baby"].map(id)))
        #expect(owned.ownsEverything(in: catalog))
        #expect(!Entitlements(productIDs: [id("home")]).ownsEverything(in: catalog))
    }

    @Test func unknownProductsAreIgnored() {
        #expect(Entitlements(productIDs: ["com.example.other"]).unlockedPacks(in: catalog).isEmpty)
    }

    @Test func roundTripsForTheCache() throws {
        let owned = Entitlements(productIDs: [id("baby")])
        let data = try JSONEncoder().encode(owned)
        #expect(try JSONDecoder().decode(Entitlements.self, from: data) == owned)
    }

    @Test func bundleSaving() {
        let saving = BundleOffer.saving(bundle: 4.99, packs: [1.99, 1.99, 1.99, 0.99])
        #expect(abs(saving - 0.283) < 0.001)
        #expect(BundleOffer.saving(bundle: 9.99, packs: [1.99]) == 0)
        #expect(BundleOffer.saving(bundle: 1, packs: []) == 0)
    }
}
