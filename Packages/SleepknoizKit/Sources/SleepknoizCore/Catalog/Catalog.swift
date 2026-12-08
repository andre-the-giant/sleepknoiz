import Foundation

/// The decoded `Catalog.json`: packs, the bundle and every sound.
public struct Catalog: Codable, Sendable, Equatable {
    public var version: Int
    public var packs: [Pack]
    public var bundle: PackBundle
    public var sounds: [Sound]

    public init(version: Int, packs: [Pack], bundle: PackBundle, sounds: [Sound]) {
        self.version = version
        self.packs = packs
        self.bundle = bundle
        self.sounds = sounds
    }
}

public struct Pack: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    /// Key in `Localizable.xcstrings`.
    public var nameKey: String
    public var symbol: String
    /// `nil` means the pack is free. This is the only place that decides it.
    public var productID: String?

    public var isFree: Bool { productID == nil }

    public init(id: String, nameKey: String, symbol: String, productID: String?) {
        self.id = id
        self.nameKey = nameKey
        self.symbol = symbol
        self.productID = productID
    }
}

/// The "all packs" purchase.
public struct PackBundle: Codable, Sendable, Hashable {
    public var productID: String
    public var nameKey: String
    public var includes: [String]

    public init(productID: String, nameKey: String, includes: [String]) {
        self.productID = productID
        self.nameKey = nameKey
        self.includes = includes
    }
}

public struct Sound: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var nameKey: String
    public var symbol: String
    public var source: SoundSource
    public var pack: String

    public init(id: String, nameKey: String, symbol: String, source: SoundSource, pack: String) {
        self.id = id
        self.nameKey = nameKey
        self.symbol = symbol
        self.source = source
        self.pack = pack
    }
}
