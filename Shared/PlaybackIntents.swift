import AppIntents
import Foundation

/// The app registers its handlers here at launch. `AudioPlaybackIntent`s run in the app's
/// process (the system starts it in the background), so the handlers are always set there.
/// In the widget process they stay `nil`.
@MainActor
enum PlaybackRouter {
    static var play: ((UUID?) async -> Void)?
    static var stop: (() -> Void)?
}

/// A saved mix, for the widget configuration and Shortcuts.
struct MixEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent.mix.type")
    static let defaultQuery = MixQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct MixQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [MixEntity] {
        WidgetSnapshot.load().mixes.filter { identifiers.contains($0.id) }.map { MixEntity(id: $0.id, name: $0.name) }
    }

    func suggestedEntities() async throws -> [MixEntity] {
        WidgetSnapshot.load().mixes.map { MixEntity(id: $0.id, name: $0.name) }
    }
}

/// Plays a mix, or the last mix when none is given. Runs in the app, with no UI.
struct PlayMixIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "intent.playMix.title"
    static let description = IntentDescription("intent.playMix.description")

    @Parameter(title: "intent.mix.type")
    var mix: MixEntity?

    init() {}

    init(mix: MixEntity?) {
        self.mix = mix
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        await PlaybackRouter.play?(mix?.id)
        return .result()
    }
}

struct StopPlaybackIntent: AudioPlaybackIntent {
    static let title: LocalizedStringResource = "intent.stop.title"

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        PlaybackRouter.stop?()
        return .result()
    }
}

/// Widget configuration: "Last mix" (no mix chosen) or a specific mix.
struct SelectMixIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "widget.quickmix.name"
    static let description = IntentDescription("widget.quickmix.description")

    @Parameter(title: "intent.mix.type")
    var mix: MixEntity?

    init() {}
}
