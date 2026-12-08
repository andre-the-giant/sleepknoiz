import SleepknoizCore
import SwiftUI

/// The bar at the bottom while a mix is active: what is in it, play / pause, stop.
/// Tapping it opens the mixer.
struct MiniPlayer: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .body) private var chip: CGFloat = 30
    let openMixer: () -> Void

    private var activeSounds: [Sound] {
        player.mixer.soundIDs.compactMap(app.catalog.sound(id:))
    }

    var body: some View {
        HStack(spacing: Theme.Space.sm) {
            Button(action: openMixer) {
                HStack(spacing: Theme.Space.sm) {
                    chips
                    VStack(alignment: .leading, spacing: 2) {
                        Text(names)
                            .font(.ui(.subheadline, weight: .medium))
                            .foregroundStyle(Graphite.textPrimary)
                            .lineLimit(1)
                        Group {
                            if player.timer != nil {
                                Label { TimerValue().monospacedDigit() } icon: { Image(systemName: "moon.zzz.fill") }
                                    .foregroundStyle(Graphite.accent)
                            } else {
                                Label("miniplayer.open", systemImage: "chevron.up")
                                    .foregroundStyle(Theme.textTertiary)
                            }
                        }
                        .labelStyle(.titleAndIcon)
                        .font(.ui(.caption))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(names))
            .accessibilityHint(Text("miniplayer.open"))

            Button {
                player.togglePlayback()
            } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.ui(.title3, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(Graphite.background)
                    .frame(width: 44, height: 44)
                    .background(Graphite.accent, in: .circle)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(player.isPlaying ? Text("player.pause") : Text("player.play"))
            .sensoryFeedback(.impact(weight: .light), trigger: player.isPlaying)

            Button {
                player.stopAll()
            } label: {
                Image(systemName: "xmark")
                    .font(.ui(.subheadline, weight: .semibold))
                    .foregroundStyle(Graphite.textSecondary)
                    .frame(width: 44, height: 44)
                    .background(Theme.surfaceRaised, in: .circle)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("player.stopAll"))
        }
        .padding(Theme.Space.xs)
        .padding(.leading, Theme.Space.xxs)
        .background {
            RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                .fill(reduceTransparency ? AnyShapeStyle(Graphite.surface) : AnyShapeStyle(.ultraThinMaterial))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                        .fill(Graphite.surface.opacity(reduceTransparency ? 0 : 0.7))
                )
                .shadow(color: .black.opacity(0.45), radius: 20, y: 8)
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        )
    }

    private var chips: some View {
        HStack(spacing: -Theme.Space.xs) {
            ForEach(activeSounds.prefix(5)) { sound in
                Image(systemName: sound.symbol)
                    .font(.ui(.caption, weight: .semibold))
                    .foregroundStyle(Graphite.accent)
                    .frame(width: chip, height: chip)
                    .background(Theme.surfaceRaised, in: .circle)
                    .overlay(Circle().strokeBorder(Graphite.surface, lineWidth: 2))
            }
        }
        .accessibilityHidden(true)
    }

    private var names: String {
        activeSounds
            .map { String(localized: String.LocalizationValue($0.nameKey)) }
            .formatted(.list(type: .and, width: .narrow))
    }
}
