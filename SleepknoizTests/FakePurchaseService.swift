import Foundation
import SleepknoizCore
@testable import Sleepknoiz

@MainActor
final class FakePurchaseService: PurchaseService {
    let updates: AsyncStream<Void>
    private let continuation: AsyncStream<Void>.Continuation
    var owned: Set<String> = []
    var outcome: PurchaseOutcome = .purchased
    var failPurchase = false
    var catalogProducts: [StoreProduct] = []
    private(set) var restoreCount = 0

    init() {
        (updates, continuation) = AsyncStream.makeStream()
    }

    /// Simulates a transaction change from outside (refund, another device).
    func pushUpdate() { continuation.yield() }

    func products(ids: [String]) async throws -> [StoreProduct] {
        catalogProducts.filter { ids.contains($0.id) }
    }

    func purchase(id: String) async throws -> PurchaseOutcome {
        if failPurchase { throw StoreError.unverified }
        if outcome == .purchased { owned.insert(id) }
        return outcome
    }

    func currentEntitlements() async -> Set<String> { owned }

    func restore() async throws { restoreCount += 1 }
}
