import Foundation

/// What the widget and the mix picker need, written by the app into the App Group.
/// Names and symbols are resolved by the app, so the widget never reads the catalog.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    struct MixSummary: Codable, Equatable, Sendable, Identifiable {
        var id: UUID
        var name: String
        var symbols: [String]
        var isFavorite: Bool
    }

    var lastMix: MixSummary?
    /// Every mix, favorites first.
    var mixes: [MixSummary]
    var isPlaying: Bool
    var playingMixID: UUID?

    static let empty = WidgetSnapshot(lastMix: nil, mixes: [], isPlaying: false, playingMixID: nil)
    static let defaultsKey = "widget.snapshot"
    static let widgetKind = "QuickMixWidget"

    var favorites: [MixSummary] { mixes.filter(\.isFavorite) }

    static func load(from defaults: UserDefaults = AppGroup.defaults) -> WidgetSnapshot {
        defaults.data(forKey: defaultsKey)
            .flatMap { try? JSONDecoder().decode(WidgetSnapshot.self, from: $0) } ?? .empty
    }

    func save(to defaults: UserDefaults = AppGroup.defaults) {
        if let data = try? JSONEncoder().encode(self) {
            defaults.set(data, forKey: Self.defaultsKey)
        }
    }
}
