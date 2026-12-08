import AppIntents
import SwiftUI
import WidgetKit

/// Small: one mix and a play / stop button. Medium: the mix plus up to three favorites.
struct QuickMixWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetSnapshot.widgetKind, intent: SelectMixIntent.self,
                               provider: QuickMixProvider()) { entry in
            QuickMixWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    ZStack {
                        Graphite.backgroundGradient
                        RadialGradient(colors: [Graphite.accent.opacity(0.28), .clear],
                                       center: .topLeading, startRadius: 0, endRadius: 220)
                    }
                }
        }
        .configurationDisplayName("widget.quickmix.name")
        .description("widget.quickmix.description")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct QuickMixEntry: TimelineEntry {
    let date: Date
    let mix: WidgetSnapshot.MixSummary?
    let favorites: [WidgetSnapshot.MixSummary]
    let isPlaying: Bool
    let playingMixID: UUID?
}

struct QuickMixProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> QuickMixEntry {
        QuickMixEntry(date: .now, mix: .init(id: UUID(), name: String(localized: "mix.builtin.rainyNight"),
                                             symbols: ["cloud.rain", "mountain.2"], isFavorite: true),
                      favorites: [], isPlaying: false, playingMixID: nil)
    }

    func snapshot(for configuration: SelectMixIntent, in context: Context) async -> QuickMixEntry {
        entry(for: configuration)
    }

    func timeline(for configuration: SelectMixIntent, in context: Context) async -> Timeline<QuickMixEntry> {
        Timeline(entries: [entry(for: configuration)], policy: .never)
    }

    private func entry(for configuration: SelectMixIntent) -> QuickMixEntry {
        let snapshot = WidgetSnapshot.load()
        let chosen = configuration.mix.flatMap { entity in snapshot.mixes.first { $0.id == entity.id } }
        let mix = chosen ?? snapshot.lastMix ?? snapshot.mixes.first
        let favorites = snapshot.favorites.filter { $0.id != mix?.id }.prefix(3)
        return QuickMixEntry(date: .now, mix: mix, favorites: Array(favorites),
                             isPlaying: snapshot.isPlaying, playingMixID: snapshot.playingMixID)
    }
}

struct QuickMixWidgetView: View {
    let entry: QuickMixEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemMedium:
            HStack(spacing: 14) {
                main
                if !entry.favorites.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(entry.favorites) { favorite in
                            Button(intent: PlayMixIntent(mix: MixEntity(id: favorite.id, name: favorite.name))) {
                                HStack(spacing: 8) {
                                    Image(systemName: favorite.symbols.first ?? "moon.stars")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Graphite.accent)
                                        .frame(width: 26, height: 26)
                                        .background(Graphite.surface, in: .circle)
                                    Text(favorite.name)
                                        .font(.system(.footnote, design: .rounded, weight: .medium))
                                        .foregroundStyle(Graphite.textPrimary)
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        default:
            main
        }
    }

    private var isPlayingThis: Bool {
        entry.isPlaying && (entry.playingMixID == nil || entry.playingMixID == entry.mix?.id)
    }

    private var main: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                HStack(spacing: -5) {
                    ForEach(Array((entry.mix?.symbols ?? ["moon.stars"]).prefix(3).enumerated()), id: \.offset) { _, symbol in
                        Image(systemName: symbol)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Graphite.accent)
                            .frame(width: 24, height: 24)
                            .background(Graphite.surface, in: .circle)
                            .overlay(Circle().strokeBorder(Graphite.background, lineWidth: 1.5))
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "moon.zzz.fill")
                    .font(.caption)
                    .foregroundStyle(Graphite.textSecondary)
            }
            Spacer(minLength: 0)
            Text(entry.mix?.name ?? String(localized: "widget.quickmix.empty"))
                .font(.system(.headline, design: .serif, weight: .semibold))
                .foregroundStyle(Graphite.textPrimary)
                .lineLimit(2)
            Group {
                if entry.isPlaying {
                    Button(intent: StopPlaybackIntent()) {
                        Label("widget.stop", systemImage: "stop.fill")
                    }
                } else {
                    Button(intent: PlayMixIntent(mix: entry.mix.map { MixEntity(id: $0.id, name: $0.name) })) {
                        Label("player.play", systemImage: "play.fill")
                    }
                }
            }
            .font(.system(.caption, design: .rounded, weight: .semibold))
            .foregroundStyle(Graphite.background)
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Graphite.accent, in: .capsule)
            .accessibilityLabel(isPlayingThis ? Text("widget.stop") : Text("player.play"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
