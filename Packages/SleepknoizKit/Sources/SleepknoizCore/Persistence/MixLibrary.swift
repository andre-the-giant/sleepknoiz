import Foundation

/// Everything about mixes that is saved: the user's mixes, which built-ins are favorites,
/// and the last mix played (for the widget). Pure: persistence is `MixStore`'s job.
public struct MixLibrary: Codable, Equatable, Sendable {
    public static let maxNameLength = 40

    public private(set) var userMixes: [Mix] = []
    public private(set) var favoriteBuiltInIDs: Set<UUID> = []
    public var lastMix: Mix?

    public init() {}

    /// Built-ins first, then the user's mixes, newest first. Favorites are flagged.
    public var all: [Mix] {
        let builtIns = BuiltInMixes.all.map { mix -> Mix in
            var copy = mix
            copy.isFavorite = favoriteBuiltInIDs.contains(mix.id)
            return copy
        }
        return builtIns + userMixes.sorted { $0.createdAt > $1.createdAt }
    }

    public var favorites: [Mix] { all.filter(\.isFavorite) }

    public func mix(id: UUID) -> Mix? { all.first { $0.id == id } }

    /// Trims and shortens a name. Returns `nil` when nothing is left.
    public static func cleanName(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maxNameLength))
    }

    /// Saves the current mixer as a new mix. Returns `nil` for an empty mixer or name.
    @discardableResult
    public mutating func save(name: String, from mixer: MixerState, now: Date = Date()) -> Mix? {
        guard !mixer.isEmpty, let name = Self.cleanName(name) else { return nil }
        let mix = Mix(name: name, items: mixer.items, masterVolume: mixer.masterVolume, createdAt: now)
        userMixes.append(mix)
        return mix
    }

    @discardableResult
    public mutating func rename(_ id: UUID, to raw: String) -> Bool {
        guard let name = Self.cleanName(raw), let index = userMixes.firstIndex(where: { $0.id == id }) else {
            return false
        }
        userMixes[index].name = name
        return true
    }

    /// Built-in mixes cannot be deleted.
    @discardableResult
    public mutating func delete(_ id: UUID) -> Bool {
        guard let index = userMixes.firstIndex(where: { $0.id == id }) else { return false }
        userMixes.remove(at: index)
        return true
    }

    public mutating func toggleFavorite(_ id: UUID) {
        if BuiltInMixes.all.contains(where: { $0.id == id }) {
            if favoriteBuiltInIDs.contains(id) { favoriteBuiltInIDs.remove(id) } else { favoriteBuiltInIDs.insert(id) }
        } else if let index = userMixes.firstIndex(where: { $0.id == id }) {
            userMixes[index].isFavorite.toggle()
        }
    }
}
