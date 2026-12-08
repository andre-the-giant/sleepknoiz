/// The rules of the mixer, with no audio attached: at most five sounds, volumes in 0...1,
/// a master volume above them. `PlayerModel` applies the results to the engine.
public struct MixerState: Equatable, Sendable {
    public static let maxSounds = 5
    public static let defaultVolume: Float = 0.7
    public static let defaultMasterVolume: Float = 1

    public enum AddResult: Equatable, Sendable {
        case added
        case alreadyActive
        case limitReached
    }

    /// Active sounds, in the order they were added.
    public private(set) var items: [MixItem] = []
    public private(set) var masterVolume: Float = MixerState.defaultMasterVolume

    public init() {}

    public init(items: [MixItem], masterVolume: Float = MixerState.defaultMasterVolume) {
        var state = MixerState()
        for item in items { _ = state.add(item.soundID, volume: item.volume) }
        state.setMasterVolume(masterVolume)
        self = state
    }

    public var isEmpty: Bool { items.isEmpty }
    public var count: Int { items.count }
    public var isFull: Bool { items.count >= Self.maxSounds }
    public var soundIDs: [String] { items.map(\.soundID) }

    public func contains(_ soundID: String) -> Bool {
        items.contains { $0.soundID == soundID }
    }

    public func volume(for soundID: String) -> Float? {
        items.first { $0.soundID == soundID }?.volume
    }

    public mutating func add(_ soundID: String, volume: Float = MixerState.defaultVolume) -> AddResult {
        if contains(soundID) { return .alreadyActive }
        if isFull { return .limitReached }
        items.append(MixItem(soundID: soundID, volume: Self.clamp(volume)))
        return .added
    }

    @discardableResult
    public mutating func remove(_ soundID: String) -> Bool {
        guard let index = items.firstIndex(where: { $0.soundID == soundID }) else { return false }
        items.remove(at: index)
        return true
    }

    public mutating func removeAll() {
        items.removeAll()
    }

    /// Returns the clamped volume that was applied, or `nil` if the sound is not active.
    @discardableResult
    public mutating func setVolume(_ volume: Float, for soundID: String) -> Float? {
        guard let index = items.firstIndex(where: { $0.soundID == soundID }) else { return nil }
        items[index].volume = Self.clamp(volume)
        return items[index].volume
    }

    @discardableResult
    public mutating func setMasterVolume(_ volume: Float) -> Float {
        masterVolume = Self.clamp(volume)
        return masterVolume
    }

    static func clamp(_ value: Float) -> Float {
        guard value.isFinite else { return 0 }
        return min(max(value, 0), 1)
    }
}
