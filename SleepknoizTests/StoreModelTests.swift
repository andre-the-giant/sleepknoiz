import Foundation
import SleepknoizCore
import Testing
@testable import Sleepknoiz

@MainActor
struct StoreModelTests {
    let service = FakePurchaseService()
    let defaults: UserDefaults
    let catalog: SoundCatalog

    init() throws {
        let suite = "tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let url = try #require(Bundle.main.url(forResource: "Catalog", withExtension: "json"))
        catalog = try SoundCatalog(data: Data(contentsOf: url))
        let prices: [(String, Decimal)] = [("rainstorm", 1.99), ("forests", 1.99), ("water", 1.99), ("home", 1.99), ("all", 5.99)]
        service.catalogProducts = prices.map { pack, price in
            StoreProduct(id: "com.yourwebsquad.sleepknoiz.pack.\(pack)", displayName: pack, description: "",
                         displayPrice: "$\(price)", price: price)
        }
    }

    private func id(_ pack: String) -> String { "com.yourwebsquad.sleepknoiz.pack.\(pack)" }

    @Test func loadsProductsAndComputesTheBundleSaving() async throws {
        let store = StoreModel(service: service, catalog: catalog, defaults: defaults)
        await store.load()
        #expect(store.products.count == 5)
        let saving = try #require(store.bundleSaving)
        #expect(abs(saving - 0.247) < 0.001)
        #expect(store.message == nil)
    }

    @Test func emptyProductListSaysTheStoreIsUnavailable() async {
        service.catalogProducts = []
        let store = StoreModel(service: service, catalog: catalog, defaults: defaults)
        await store.load()
        #expect(store.message == .unavailable)
    }

    @Test func buyingUnlocksAndIsCached() async {
        let store = StoreModel(service: service, catalog: catalog, defaults: defaults)
        await store.buy(id("forests"))
        #expect(store.unlockedPacks == ["forests"])
        #expect(store.purchaseCount == 1)
        let again = StoreModel(service: FakePurchaseService(), catalog: catalog, defaults: defaults)
        #expect(again.unlockedPacks == ["forests"], "a new launch reads the cache before StoreKit answers")
    }

    @Test func cancelledAndPendingPurchasesUnlockNothing() async {
        let store = StoreModel(service: service, catalog: catalog, defaults: defaults)
        service.outcome = .cancelled
        await store.buy(id("home"))
        #expect(store.unlockedPacks.isEmpty)
        #expect(store.message == nil)
        service.outcome = .pending
        await store.buy(id("home"))
        #expect(store.unlockedPacks.isEmpty)
        #expect(store.message == .pending)
    }

    @Test func failedPurchaseShowsAnError() async {
        service.failPurchase = true
        let store = StoreModel(service: service, catalog: catalog, defaults: defaults)
        await store.buy(id("water"))
        #expect(store.message == .failed)
        #expect(store.purchasing == nil)
    }

    @Test func restoreRefreshes() async {
        let store = StoreModel(service: service, catalog: catalog, defaults: defaults)
        service.owned = [id("all")]
        await store.restore()
        #expect(service.restoreCount == 1)
        #expect(store.ownsEverything)
        #expect(store.message == .restored)
    }

    @Test func refundLocksAndStopsThePlayingSound() async throws {
        service.owned = [id("rainstorm")]
        let app = AppModel(purchases: service, defaults: defaults)
        await app.store.refreshEntitlements()
        await app.player.add("cloudburst", source: .file("cloudburst.m4a"))
        await app.player.add("pink", source: .generated(.pink))
        #expect(app.player.isActive("cloudburst"))

        service.owned = []
        service.pushUpdate()
        for _ in 0..<50 where app.player.isActive("cloudburst") {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(!app.player.isActive("cloudburst"))
        #expect(app.player.isActive("pink"))
        #expect(app.isLocked("cloudburst"))
        app.player.stopAll()
    }
}
