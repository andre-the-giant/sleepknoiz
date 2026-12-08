import SleepknoizCore
import StoreKit

enum StoreError: Error {
    case productNotFound(String)
    case unverified
}

/// StoreKit 2 behind `PurchaseService`. Only verified, non-revoked transactions count;
/// family-shared ones count too.
@MainActor
final class StoreKitPurchaseService: PurchaseService {
    let updates: AsyncStream<Void>
    private let continuation: AsyncStream<Void>.Continuation
    private var listener: Task<Void, Never>?
    private var cache: [String: Product] = [:]

    init() {
        (updates, continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
        listener = Task { [continuation] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                }
                continuation.yield()
            }
        }
    }

    func products(ids: [String]) async throws -> [StoreProduct] {
        let products = try await Product.products(for: ids)
        for product in products { cache[product.id] = product }
        return products.map {
            StoreProduct(id: $0.id, displayName: $0.displayName, description: $0.description,
                         displayPrice: $0.displayPrice, price: $0.price)
        }
    }

    func purchase(id: String) async throws -> PurchaseOutcome {
        let product: Product
        if let cached = cache[id] {
            product = cached
        } else if let fetched = try await Product.products(for: [id]).first {
            product = fetched
        } else {
            throw StoreError.productNotFound(id)
        }
        switch try await product.purchase() {
        case .success(let verification):
            guard case .verified(let transaction) = verification else { throw StoreError.unverified }
            await transaction.finish()
            return .purchased
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    func currentEntitlements() async -> Set<String> {
        var owned: Set<String> = []
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            owned.insert(transaction.productID)
        }
        return owned
    }

    func restore() async throws {
        try await AppStore.sync()
    }
}
