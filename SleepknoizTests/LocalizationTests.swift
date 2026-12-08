import Foundation
import Testing

/// PLAN §8: every key has an `en` and a `fr` value, and none is left in the `new` or `needs_review` state.
struct LocalizationTests {
    private static let repoRoot = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    private struct Catalog: Decodable {
        struct Entry: Decodable {
            var localizations: [String: Localization]?
            var shouldTranslate: Bool?
        }
        struct Localization: Decodable {
            var stringUnit: StringUnit?
            var variations: [String: [String: Localization]]?
        }
        struct StringUnit: Decodable {
            var state: String
            var value: String
        }
        var strings: [String: Entry]
    }

    @Test(arguments: ["Shared/Localizable.xcstrings", "Sleepknoiz/Resources/AppShortcuts.xcstrings"])
    func everyKeyIsTranslated(path: String) throws {
        let data = try Data(contentsOf: Self.repoRoot.appending(path: path))
        let catalog = try JSONDecoder().decode(Catalog.self, from: data)
        #expect(!catalog.strings.isEmpty)

        for (key, entry) in catalog.strings where entry.shouldTranslate != false {
            for language in ["en", "fr"] {
                let units = Self.units(entry.localizations?[language])
                #expect(!units.isEmpty, "\(key) has no \(language) value")
                for unit in units {
                    #expect(unit.state == "translated", "\(key) [\(language)] is \(unit.state)")
                    #expect(!unit.value.isEmpty, "\(key) [\(language)] is empty")
                }
            }
        }
    }

    private static func units(_ localization: Catalog.Localization?) -> [Catalog.StringUnit] {
        guard let localization else { return [] }
        var result = localization.stringUnit.map { [$0] } ?? []
        for cases in localization.variations?.values ?? [:].values {
            for nested in cases.values { result += units(nested) }
        }
        return result
    }
}
