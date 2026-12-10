import Foundation
import Testing
@testable import SleepknoizCore

struct LicenseTableTests {
    static let sample = """
    # Sound licenses

    Some text | with a pipe.

    | App name | File | Source site | Original URL | Author | License |
    |---|---|---|---|---|---|
    | Rain | rain.m4a | Freesound | https://freesound.org/s/1/ | someone | CC0 |
    | Fan | fan.m4a | Generated | - | Sleepknoiz | Placeholder |
    | Ocean | ocean.m4a | Pixabay | https://pixabay.com/x/ | other | Pixabay Content License |

    Trailing text.
    """

    @Test func parsesTheTable() {
        let table = LicenseTable(markdown: Self.sample)
        #expect(table.entries.count == 3)
        #expect(table.entry(forFile: "rain.m4a")?.author == "someone")
        #expect(table.entry(forFile: "fan.m4a")?.isPlaceholder == true)
        #expect(table.entry(forFile: "ocean.m4a")?.license == "Pixabay Content License")
    }

    @Test func debugAllowsPlaceholdersReleaseDoesNot() {
        let table = LicenseTable(markdown: Self.sample)
        let files = ["rain.m4a", "fan.m4a", "ocean.m4a"]
        #expect(table.issues(files: files, isRelease: false) == [])
        #expect(table.issues(files: files, isRelease: true) == ["fan.m4a is still a placeholder: Release builds cannot ship it"])
    }

    @Test func missingRowsBadLicensesAndEmptyFieldsAreReported() {
        let markdown = """
        | App name | File | Source site | Original URL | Author | License |
        |---|---|---|---|---|---|
        | Wind | wind.m4a | Somewhere |  | | CC-BY |
        """
        let issues = LicenseTable(markdown: markdown).issues(files: ["wind.m4a", "thunder.m4a"], isRelease: false)
        #expect(issues.contains("thunder.m4a has no row in SOUND_LICENSES.md"))
        #expect(issues.contains("wind.m4a has a license that is not allowed: CC-BY"))
        #expect(issues.contains("wind.m4a has no URL"))
        #expect(issues.contains("wind.m4a has no author"))
    }

    @Test func attributionLicensesAreAllowedAndLinkedNonCommercialIsNot() {
        let markdown = """
        | App name | File | Source site | Original URL | Author | License |
        |---|---|---|---|---|---|
        | Rain | rain.m4a | Commons | https://commons.wikimedia.org/x | someone | CC BY 3.0 |
        | Storm | storm.m4a | NPS | https://nps.gov/x | National Park Service | Public domain |
        | Sea | sea.m4a | Freesound | https://freesound.org/x | other | CC BY-NC 4.0 |
        """
        let table = LicenseTable(markdown: markdown)
        #expect(table.issues(files: ["rain.m4a", "storm.m4a", "sea.m4a"], isRelease: true)
            == ["sea.m4a has a license that is not allowed: CC BY-NC 4.0"])
        #expect(table.entry(forFile: "rain.m4a")?.licenseURL?.absoluteString == "https://creativecommons.org/licenses/by/3.0/")
        #expect(table.entry(forFile: "storm.m4a")?.licenseURL == nil)
    }

    @Test func shippedTableCoversEveryCatalogFile() throws {
        let root = SoundCatalogTests.repoRoot
        let markdown = try String(contentsOf: root.appending(path: "docs/SOUND_LICENSES.md"), encoding: .utf8)
        let catalog = try SoundCatalogTests.shippedCatalog()
        #expect(LicenseTable(markdown: markdown).issues(files: catalog.fileNames, isRelease: false) == [])
    }
}
