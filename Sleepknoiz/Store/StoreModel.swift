import Foundation
import Observation
import SleepknoizCore
import os

/// Products, what the user owns, and the purchase flow.
///
/// Entitlements are cached in App Group defaults, so the app and the widget know what is
/// unlocked straight away and offline. StoreKit stays the source of truth.
@MainActor
@Observable
final class StoreModel {
    enum Message: Equatable {
        case pending, restored, failed, unavailable
    }

    static let cacheKey = "store.entitlements"

    private(set) var products: [String: StoreProduct] = [:]
    private(set) var entitlements: Entitlements
    /// The product being bought, while the purchase sheet is up.
    private(set) var purchasing: String?
    private(set) var isRestoring = false
    private(set) var message: Message?
    /// Goes up after each successful purchase (for the success haptic).
    private(set) var purchaseCount = 0

    @ObservationIgnored private let service: PurchaseService
    @ObservationIgnored private let catalog: SoundCatalog
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var updatesTask: Task<Void, Never>?
    @ObservationIgnored private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "Store")

    init(service: PurchaseService, catalog: SoundCatalog, defaults: UserDefaults) {
        self.service = service
        self.catalog = catalog
        self.defaults = defaults
        entitlements = defaults.data(forKey: Self.cacheKey)
            .flatMap { try? JSONDecoder().decode(Entitlements.self, from: $0) } ?? Entitlements()
        let updates = service.updates
        updatesTask = Task { [weak self] in
            for await _ in updates {
                await self?.refreshEntitlements()
            }
        }
    }

    var unlockedPacks: Set<String> { entitlements.unlockedPacks(in: catalog) }
    var ownsEverything: Bool { entitlements.ownsEverything(in: catalog) }

    var allProductIDs: [String] {
        catalog.packs.compactMap(\.productID) + [catalog.bundle.productID]
    }

    /// Saving of the bundle over buying every pack, once prices are known.
    var bundleSaving: Double? {
        guard let bundle = products[catalog.bundle.productID] else { return nil }
        let packs = catalog.packs.compactMap(\.productID).compactMap { products[$0]?.price }
        guard packs.count == catalog.packs.filter({ !$0.isFree }).count else { return nil }
        let saving = BundleOffer.saving(bundle: bundle.price, packs: packs)
        return saving > 0 ? saving : nil
    }

    func owns(pack: Pack) -> Bool { pack.isFree || unlockedPacks.contains(pack.id) }

    func load() async {
        do {
            let loaded = try await service.products(ids: allProductIDs)
            products = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
            if loaded.isEmpty { message = .unavailable }
        } catch {
            log.error("Products failed to load: \(error.localizedDescription)")
            message = .unavailable
        }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        let owned = Entitlements(productIDs: await service.currentEntitlements())
        guard owned != entitlements else { return }
        entitlements = owned
        if let data = try? JSONEncoder().encode(owned) {
            defaults.set(data, forKey: Self.cacheKey)
        }
    }

    func buy(_ productID: String) async {
        guard purchasing == nil else { return }
        purchasing = productID
        message = nil
        defer { purchasing = nil }
        do {
            switch try await service.purchase(id: productID) {
            case .purchased:
                await refreshEntitlements()
                purchaseCount += 1
            case .pending:
                message = .pending
            case .cancelled:
                break
            }
        } catch {
            log.error("Purchase failed: \(error.localizedDescription)")
            message = .failed
        }
    }

    func restore() async {
        isRestoring = true
        message = nil
        defer { isRestoring = false }
        do {
            try await service.restore()
            await refreshEntitlements()
            message = .restored
        } catch {
            log.error("Restore failed: \(error.localizedDescription)")
            message = .failed
        }
    }

    func clearMessage() { message = nil }
}
