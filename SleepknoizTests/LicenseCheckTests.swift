import Foundation
import SleepknoizCore
import Testing

/// The same rules as scripts/check-sound-licenses.sh, against the built bundle.
struct LicenseCheckTests {
    private func bundledSoundFiles() -> [String] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "m4a", subdirectory: nil) ?? []
        return urls.map(\.lastPathComponent)
    }

    private func table() throws -> LicenseTable {
        let url = try #require(Bundle.main.url(forResource: "SOUND_LICENSES", withExtension: "md"))
        return LicenseTable(markdown: try String(contentsOf: url, encoding: .utf8))
    }

    @Test func everyBundledSoundHasAValidRow() throws {
        let files = bundledSoundFiles()
        #expect(!files.isEmpty)
        #expect(try table().issues(files: files, isRelease: false) == [])
    }

    @Test func bundleAndCatalogAgree() throws {
        let catalogURL = try #require(Bundle.main.url(forResource: "Catalog", withExtension: "json"))
        let catalog = try SoundCatalog(data: Data(contentsOf: catalogURL))
        #expect(Set(bundledSoundFiles()) == Set(catalog.fileNames), "no stray or missing sound files")
    }

    @Test func releaseRuleCatchesPlaceholders() throws {
        let table = try table()
        let placeholders = table.entries.filter(\.isPlaceholder).count
        let releaseIssues = table.issues(files: bundledSoundFiles(), isRelease: true)
        #expect(releaseIssues.count == placeholders)
    }
}
