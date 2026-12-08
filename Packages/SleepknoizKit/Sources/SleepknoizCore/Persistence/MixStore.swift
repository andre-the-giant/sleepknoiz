import Foundation

/// Reads and writes the `MixLibrary` as JSON (in the App Group container, shared with the widget).
public struct MixStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// In the App Group container when it exists, otherwise in Application Support.
    public static func defaultURL(appGroupContainer: URL?) -> URL {
        let base = appGroupContainer
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appending(path: "mixes.json")
    }

    /// A missing file is an empty library. A damaged file throws, so the caller can decide.
    public func load() throws -> MixLibrary {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return MixLibrary() }
        let data = try Data(contentsOf: fileURL)
        return try Self.decoder.decode(MixLibrary.self, from: data)
    }

    public func save(_ library: MixLibrary) throws {
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try Self.encoder.encode(library).write(to: fileURL, options: [.atomic])
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
