import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import Sleepknoiz

/// The real StoreKit service against Products.storekit, in a local StoreKit test session.
///
/// From the command line (xcodebuild, Xcode 27.2) the session returns no products, so these
/// flows are not verified yet. The suite runs only when STOREKIT_FLOW_TESTS=1 is set
/// (TEST_RUNNER_STOREKIT_FLOW_TESTS=1 for xcodebuild, or the scheme's test environment in
/// Xcode). The StoreModel logic is covered with FakePurchaseService in StoreModelTests.
@MainActor
@Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["STOREKIT_FLOW_TESTS"] == "1"))
struct StoreKitFlowTests {
    private static let configuration = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Products.storekit")

    /// One session for the whole suite: StoreKit applies a configuration asynchronously,
    /// and recreating it per test raced with the product requests.
    private static let shared: SKTestSession? = {
        let session = try? SKTestSession(contentsOf: configuration)
        session?.disableDialogs = true
        return session
    }()

    private func makeSession() async throws -> SKTestSession {
        let session = try #require(Self.shared)
        session.askToBuyEnabled = false
        session.clearTransactions()
        // Wait until the configuration is live.
        for _ in 0..<60 {
            if try await !Product.products(for: ["com.yourwebsquad.sleepknoiz.pack.all"]).isEmpty { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        return session
    }

    @Test func productsMatchTheConfiguration() async throws {
        let session = try await makeSession()
        defer { session.clearTransactions() }
        let service = StoreKitPurchaseService()
        let ids = ["rainstorm", "forests", "water", "home", "all"].map { "com.yourwebsquad.sleepknoiz.pack.\($0)" }
        let products = try await service.products(ids: ids)
        #expect(Set(products.map(\.id)) == Set(ids))
        #expect(products.first { $0.id.hasSuffix(".water") }?.price == Decimal(string: "1.99"))
        #expect(products.first { $0.id.hasSuffix(".all") }?.price == Decimal(string: "5.99"))
    }

    @Test func purchaseThenRefund() async throws {
        let session = try await makeSession()
        defer { session.clearTransactions() }
        let service = StoreKitPurchaseService()
        let id = "com.yourwebsquad.sleepknoiz.pack.forests"
        #expect(try await service.purchase(id: id) == .purchased)
        #expect(await service.currentEntitlements().contains(id))

        let transaction = try #require(session.allTransactions().first { $0.productIdentifier == id })
        try session.refundTransaction(identifier: UInt(transaction.identifier))
        var stillOwned = true
        for _ in 0..<40 {
            stillOwned = await service.currentEntitlements().contains(id)
            if !stillOwned { break }
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(!stillOwned, "a refunded pack is no longer owned")
    }

    @Test func askToBuyIsPending() async throws {
        let session = try await makeSession()
        defer { session.clearTransactions(); session.askToBuyEnabled = false }
        session.askToBuyEnabled = true
        let service = StoreKitPurchaseService()
        #expect(try await service.purchase(id: "com.yourwebsquad.sleepknoiz.pack.home") == .pending)
        #expect(await service.currentEntitlements().isEmpty)
    }
}
