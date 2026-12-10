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
        let owned = Entitlements(productIDs: [id("forests")])
        #expect(owned.unlockedPacks(in: catalog) == ["forests"])
        #expect(!catalog.isLocked("alpine-forest", unlockedPacks: owned.unlockedPacks(in: catalog)))
        #expect(catalog.isLocked("cloudburst", unlockedPacks: owned.unlockedPacks(in: catalog)))
    }

    @Test func theBundleUnlocksEveryPack() {
        let owned = Entitlements(productIDs: [id("all")])
        #expect(owned.unlockedPacks(in: catalog) == ["rainstorm", "forests", "water", "home"])
        #expect(owned.ownsEverything(in: catalog))
    }

    @Test func allFourPacksAlsoOwnEverything() {
        let owned = Entitlements(productIDs: Set(["rainstorm", "forests", "water", "home"].map(id)))
        #expect(owned.ownsEverything(in: catalog))
        #expect(!Entitlements(productIDs: [id("home")]).ownsEverything(in: catalog))
    }

    @Test func unknownProductsAreIgnored() {
        #expect(Entitlements(productIDs: ["com.example.other"]).unlockedPacks(in: catalog).isEmpty)
    }

    @Test func roundTripsForTheCache() throws {
        let owned = Entitlements(productIDs: [id("water")])
        let data = try JSONEncoder().encode(owned)
        #expect(try JSONDecoder().decode(Entitlements.self, from: data) == owned)
    }

    @Test func bundleSaving() {
        let saving = BundleOffer.saving(bundle: 5.99, packs: [1.99, 1.99, 1.99, 1.99])
        #expect(abs(saving - 0.247) < 0.001)
        #expect(BundleOffer.saving(bundle: 9.99, packs: [1.99]) == 0)
        #expect(BundleOffer.saving(bundle: 1, packs: []) == 0)
    }
}
