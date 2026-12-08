/// One sound in a mix, at its volume (0...1).
public struct MixItem: Codable, Hashable, Sendable {
    public var soundID: String
    public var volume: Float

    public init(soundID: String, volume: Float) {
        self.soundID = soundID
        self.volume = volume
    }
}
