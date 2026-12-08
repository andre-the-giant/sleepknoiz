import Foundation

/// What the user owns: verified, non-revoked product IDs (family-shared ones included),
/// turned into the packs they unlock. The bundle unlocks every pack it includes.
public struct Entitlements: Codable, Equatable, Sendable {
    public var productIDs: Set<String>

    public init(productIDs: Set<String> = []) {
        self.productIDs = productIDs
    }

    public func unlockedPacks(in catalog: SoundCatalog) -> Set<String> {
        var packs = Set(catalog.packs.filter { pack in
            pack.productID.map(productIDs.contains) ?? false
        }.map(\.id))
        if productIDs.contains(catalog.bundle.productID) {
            packs.formUnion(catalog.bundle.includes)
        }
        return packs
    }

    /// True when every paid pack is unlocked: the bundle is no longer offered.
    public func ownsEverything(in catalog: SoundCatalog) -> Bool {
        let paid = Set(catalog.packs.filter { !$0.isFree }.map(\.id))
        return paid.isSubset(of: unlockedPacks(in: catalog))
    }
}

/// A product as the app shows it, without StoreKit types.
public struct StoreProduct: Equatable, Sendable, Identifiable {
    public var id: String
    public var displayName: String
    public var description: String
    public var displayPrice: String
    public var price: Decimal

    public init(id: String, displayName: String, description: String, displayPrice: String, price: Decimal) {
        self.id = id
        self.displayName = displayName
        self.description = description
        self.displayPrice = displayPrice
        self.price = price
    }
}

public enum PurchaseOutcome: Equatable, Sendable {
    case purchased
    /// Waiting for approval (Ask to Buy) or for the payment to clear.
    case pending
    case cancelled
}

/// In-app purchases as the app sees them. The real one wraps StoreKit 2; tests use a fake.
@MainActor
public protocol PurchaseService: AnyObject {
    func products(ids: [String]) async throws -> [StoreProduct]
    func purchase(id: String) async throws -> PurchaseOutcome
    /// Verified, non-revoked product IDs owned now (including through Family Sharing).
    func currentEntitlements() async -> Set<String>
    /// Re-syncs with the App Store (Restore purchases).
    func restore() async throws
    /// Emits whenever transactions change outside a purchase call (renewals, refunds, other devices).
    var updates: AsyncStream<Void> { get }
}

public enum BundleOffer {
    /// The share of the separate prices that the bundle saves, from 0 to 1 (0.28 = 28 %).
    public static func saving(bundle: Decimal, packs: [Decimal]) -> Double {
        let total = packs.reduce(0, +)
        guard total > 0, bundle < total else { return 0 }
        return NSDecimalNumber(decimal: (total - bundle) / total).doubleValue
    }
}
