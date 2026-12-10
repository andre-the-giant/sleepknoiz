import Foundation

/// `docs/SOUND_LICENSES.md` parsed: one entry per bundled sound file.
/// Drives the license checks and the Settings credits screen.
public struct LicenseTable: Equatable, Sendable {
    public struct Entry: Equatable, Sendable, Identifiable {
        public var appName: String
        public var file: String
        public var sourceSite: String
        public var url: String
        public var author: String
        public var license: String

        public var id: String { file }
        public var isPlaceholder: Bool { license == LicenseTable.placeholder }

        /// The license deed for Creative Commons Attribution licenses, which must be linked in the credits.
        public var licenseURL: URL? {
            switch license {
            case "CC BY 3.0": URL(string: "https://creativecommons.org/licenses/by/3.0/")
            case "CC BY 4.0": URL(string: "https://creativecommons.org/licenses/by/4.0/")
            default: nil
            }
        }
    }

    public static let allowedLicenses: Set<String> = [
        "CC0", "Public domain", "CC BY 3.0", "CC BY 4.0", "Pixabay Content License", "Sonniss GDC (royalty-free)",
    ]
    public static let placeholder = "Placeholder"

    public let entries: [Entry]

    /// Reads the first Markdown table whose header has "File" and "License" columns.
    public init(markdown: String) {
        var entries: [Entry] = []
        var columns: [String: Int]?
        for line in markdown.split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("|") else {
                if columns != nil, !entries.isEmpty { break }
                continue
            }
            let cells = trimmed.split(separator: "|", omittingEmptySubsequences: false)
                .dropFirst().dropLast()
                .map { $0.trimmingCharacters(in: .whitespaces) }
            if columns == nil {
                let lower = cells.map { $0.lowercased() }
                if lower.contains("file"), lower.contains("license") {
                    columns = Dictionary(lower.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
                }
                continue
            }
            if cells.allSatisfy({ $0.allSatisfy { $0 == "-" || $0 == ":" } }) { continue }
            guard let columns else { continue }
            func cell(_ name: String) -> String {
                guard let index = columns[name], index < cells.count else { return "" }
                return cells[index]
            }
            entries.append(Entry(appName: cell("app name"), file: cell("file"), sourceSite: cell("source site"),
                                 url: cell("original url"), author: cell("author"), license: cell("license")))
        }
        self.entries = entries
    }

    public func entry(forFile file: String) -> Entry? { entries.first { $0.file == file } }

    /// Problems that must block the build. `files` are the sound files that ship.
    public func issues(files: [String], isRelease: Bool) -> [String] {
        var issues: [String] = []
        let listed = Set(entries.map(\.file))
        for file in files.sorted() where !listed.contains(file) {
            issues.append("\(file) has no row in SOUND_LICENSES.md")
        }
        let duplicates = Dictionary(grouping: entries.map(\.file), by: { $0 }).filter { $1.count > 1 }.keys.sorted()
        for file in duplicates { issues.append("\(file) has more than one row") }
        for entry in entries {
            if entry.isPlaceholder {
                if isRelease { issues.append("\(entry.file) is still a placeholder: Release builds cannot ship it") }
            } else if !Self.allowedLicenses.contains(entry.license) {
                issues.append("\(entry.file) has a license that is not allowed: \(entry.license)")
            }
            if entry.url.isEmpty { issues.append("\(entry.file) has no URL") }
            if entry.author.isEmpty { issues.append("\(entry.file) has no author") }
        }
        return issues
    }
}
