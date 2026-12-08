import Foundation
import SleepknoizCore
import Testing
import SwiftUI
import UIKit
@testable import Sleepknoiz

/// Checks the bundled catalog against the app: strings, symbols and validity.
@MainActor
struct CatalogBundleTests {
    private static let repoRoot = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

    private func bundledCatalog() throws -> SoundCatalog {
        let url = try #require(Bundle.main.url(forResource: "Catalog", withExtension: "json"))
        return try SoundCatalog(data: Data(contentsOf: url))
    }

    @Test func catalogIsBundledAndValid() throws {
        #expect(try bundledCatalog().validationIssues() == [])
    }

    @Test func everyNameKeyIsInTheStringCatalog() throws {
        let catalog = try bundledCatalog()
        let data = try Data(contentsOf: Self.repoRoot.appending(path: "Shared/Localizable.xcstrings"))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(json["strings"] as? [String: Any])
        let keys = catalog.packs.map(\.nameKey) + [catalog.bundle.nameKey] + catalog.catalog.sounds.map(\.nameKey)
        for key in keys {
            #expect(strings[key] != nil, "\(key) is missing from Localizable.xcstrings")
        }
    }

    @Test func everySymbolExists() throws {
        let catalog = try bundledCatalog()
        let symbols = catalog.packs.map(\.symbol) + catalog.catalog.sounds.map(\.symbol)
        for symbol in symbols {
            #expect(UIImage(systemName: symbol) != nil, "SF Symbol \(symbol) does not exist")
        }
    }

    @Test func everySoundFileShipsInTheBundle() throws {
        let catalog = try bundledCatalog()
        #expect(catalog.fileNames.count == 20)
        for name in catalog.fileNames {
            let url = Bundle.main.url(forResource: name, withExtension: nil)
                ?? Bundle.main.url(forResource: name, withExtension: nil, subdirectory: "Sounds")
            #expect(url != nil, "\(name) is not in the app bundle")
        }
    }

    @Test func greetingFollowsTheClock() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        func greeting(_ hour: Int) -> LocalizedStringKey {
            Greeting(date: calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: hour))!,
                     calendar: calendar).key
        }
        #expect(greeting(7) == "home.greeting.morning")
        #expect(greeting(14) == "home.greeting.afternoon")
        #expect(greeting(20) == "home.greeting.evening")
        #expect(greeting(2) == "home.greeting.night")
    }
}
