import Foundation

/// A saved combination of sounds and volumes.
public struct Mix: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    /// The user's name. Built-in mixes use `nameKey` instead, so they follow the language.
    public var name: String
    public var nameKey: String?
    public var items: [MixItem]
    public var masterVolume: Float
    public var isFavorite: Bool
    public var isBuiltIn: Bool
    public var createdAt: Date

    public init(id: UUID = UUID(), name: String, nameKey: String? = nil, items: [MixItem],
                masterVolume: Float = MixerState.defaultMasterVolume, isFavorite: Bool = false,
                isBuiltIn: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.nameKey = nameKey
        self.items = items
        self.masterVolume = masterVolume
        self.isFavorite = isFavorite
        self.isBuiltIn = isBuiltIn
        self.createdAt = createdAt
    }

    public var soundIDs: [String] { items.map(\.soundID) }

    /// The mixer state this mix starts (the five-sound limit and clamping apply).
    public var mixerState: MixerState { MixerState(items: items, masterVolume: masterVolume) }
}

/// The three mixes everyone has. Free sounds only; they cannot be deleted.
public enum BuiltInMixes {
    public static let rainyNight = Mix(
        id: UUID(uuidString: "5EE9B0A1-0000-4000-8000-000000000001")!, name: "Rainy Night",
        nameKey: "mix.builtin.rainyNight",
        items: [MixItem(soundID: "rain", volume: 0.8), MixItem(soundID: "brown", volume: 0.25)],
        isBuiltIn: true, createdAt: Date(timeIntervalSince1970: 0))
    public static let softStatic = Mix(
        id: UUID(uuidString: "5EE9B0A1-0000-4000-8000-000000000002")!, name: "Soft Static",
        nameKey: "mix.builtin.softStatic",
        items: [MixItem(soundID: "pink", volume: 0.6), MixItem(soundID: "white", volume: 0.15)],
        isBuiltIn: true, createdAt: Date(timeIntervalSince1970: 0))
    public static let deepRumble = Mix(
        id: UUID(uuidString: "5EE9B0A1-0000-4000-8000-000000000003")!, name: "Deep Rumble",
        nameKey: "mix.builtin.deepRumble",
        items: [MixItem(soundID: "brown", volume: 0.7), MixItem(soundID: "rain", volume: 0.3)],
        isBuiltIn: true, createdAt: Date(timeIntervalSince1970: 0))

    public static let all = [rainyNight, softStatic, deepRumble]
}
