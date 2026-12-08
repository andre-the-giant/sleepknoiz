import Foundation

/// Read-only queries over the catalog: sounds by pack, lookups and lock state.
public struct SoundCatalog: Sendable {
    public let catalog: Catalog
    private let soundsByID: [String: Sound]
    private let packsByID: [String: Pack]

    public init(_ catalog: Catalog) {
        self.catalog = catalog
        soundsByID = Dictionary(catalog.sounds.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        packsByID = Dictionary(catalog.packs.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public init(data: Data) throws {
        self.init(try JSONDecoder().decode(Catalog.self, from: data))
    }

    public static let empty = SoundCatalog(Catalog(
        version: 1, packs: [], bundle: PackBundle(productID: "", nameKey: "", includes: []), sounds: []
    ))

    /// Packs in catalog order (free first).
    public var packs: [Pack] { catalog.packs }
    public var bundle: PackBundle { catalog.bundle }

    public func sounds(in packID: String) -> [Sound] {
        catalog.sounds.filter { $0.pack == packID }
    }

    public func sound(id: String) -> Sound? { soundsByID[id] }
    public func pack(id: String) -> Pack? { packsByID[id] }
    public func pack(ofSound soundID: String) -> Pack? { soundsByID[soundID].flatMap { packsByID[$0.pack] } }

    /// A sound is locked when its pack is paid and not unlocked. Unknown sounds count as locked.
    public func isLocked(_ soundID: String, unlockedPacks: Set<String>) -> Bool {
        guard let pack = pack(ofSound: soundID) else { return true }
        return !pack.isFree && !unlockedPacks.contains(pack.id)
    }

    /// The rules from PLAN §6. An empty list means the catalog is valid.
    public func validationIssues() -> [String] {
        var issues: [String] = []
        let allSounds = catalog.sounds, packs = catalog.packs

        for (kind, ids) in [("sound", allSounds.map(\.id)), ("pack", packs.map(\.id))] {
            let duplicates = Dictionary(grouping: ids, by: { $0 }).filter { $1.count > 1 }.keys.sorted()
            if !duplicates.isEmpty { issues.append("Duplicate \(kind) ids: \(duplicates.joined(separator: ", "))") }
        }
        for sound in allSounds where packsByID[sound.pack] == nil {
            issues.append("Sound \(sound.id) points to unknown pack \(sound.pack)")
        }
        for pack in packs where sounds(in: pack.id).isEmpty {
            issues.append("Pack \(pack.id) has no sounds")
        }
        let paid = Set(packs.filter { !$0.isFree }.map(\.id))
        let missing = paid.subtracting(catalog.bundle.includes).sorted()
        if !missing.isEmpty { issues.append("Bundle does not include: \(missing.joined(separator: ", "))") }
        let extra = Set(catalog.bundle.includes).subtracting(paid).sorted()
        if !extra.isEmpty { issues.append("Bundle includes unknown or free packs: \(extra.joined(separator: ", "))") }

        let freePacks = packs.filter(\.isFree)
        if freePacks.count != 1 { issues.append("Expected exactly one free pack, found \(freePacks.count)") }
        if let free = freePacks.first, sounds(in: free.id).count != 4 {
            issues.append("The free pack must have exactly 4 sounds, it has \(sounds(in: free.id).count)")
        }
        let productIDs = packs.compactMap(\.productID) + [catalog.bundle.productID]
        if Set(productIDs).count != productIDs.count { issues.append("Duplicate product ids") }
        for sound in allSounds where sound.nameKey.isEmpty || sound.symbol.isEmpty {
            issues.append("Sound \(sound.id) needs a nameKey and a symbol")
        }
        return issues
    }

    /// Every file name the catalog expects in the bundle.
    public var fileNames: [String] {
        catalog.sounds.compactMap { if case .file(let name) = $0.source { name } else { nil } }
    }
}
