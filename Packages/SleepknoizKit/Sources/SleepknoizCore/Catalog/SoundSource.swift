/// Where a sound's audio comes from.
///
/// In `Catalog.json` it is written as `{ "generated": "white" }` or `{ "file": "rain.m4a" }`.
public enum SoundSource: Hashable, Sendable {
    case generated(NoiseColor)
    case file(String)
}

extension SoundSource: Codable {
    private enum CodingKeys: String, CodingKey { case generated, file }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let color = try container.decodeIfPresent(NoiseColor.self, forKey: .generated) {
            self = .generated(color)
        } else if let name = try container.decodeIfPresent(String.self, forKey: .file), !name.isEmpty {
            self = .file(name)
        } else {
            throw DecodingError.dataCorrupted(.init(
                codingPath: decoder.codingPath,
                debugDescription: "A sound source needs either \"generated\" or a non-empty \"file\"."
            ))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .generated(let color): try container.encode(color, forKey: .generated)
        case .file(let name): try container.encode(name, forKey: .file)
        }
    }
}
