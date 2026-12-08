import SleepknoizCore
import SwiftUI

/// The bar at the bottom while a mix is active: what is in it, play / pause, stop.
/// Step 7 makes it open the mixer.
struct MiniPlayer: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ScaledMetric(relativeTo: .body) private var chip: CGFloat = 30

    private var activeSounds: [Sound] {
        app.catalog.catalog.sounds.filter { player.volumes[$0.id] != nil }
    }

    var body: some View {
        HStack(spacing: Theme.Space.sm) {
            HStack(spacing: -Theme.Space.xs) {
                ForEach(activeSounds.prefix(5)) { sound in
                    Image(systemName: sound.symbol)
                        .font(.ui(.caption, weight: .semibold))
                        .foregroundStyle(Ember.accent)
                        .frame(width: chip, height: chip)
                        .background(Theme.surfaceRaised, in: .circle)
                        .overlay(Circle().strokeBorder(Ember.surface, lineWidth: 2))
                }
            }
            .accessibilityHidden(true)

            Text(names)
                .font(.ui(.subheadline, weight: .medium))
                .foregroundStyle(Ember.textPrimary)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                player.togglePlayback()
            } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.ui(.title3, weight: .semibold))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(Ember.background)
                    .frame(width: 44, height: 44)
                    .background(Ember.accent, in: .circle)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(player.isPlaying ? Text("player.pause") : Text("player.play"))
            .sensoryFeedback(.impact(weight: .light), trigger: player.isPlaying)

            Button {
                player.stopAll()
            } label: {
                Image(systemName: "xmark")
                    .font(.ui(.subheadline, weight: .semibold))
                    .foregroundStyle(Ember.textSecondary)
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
                .fill(reduceTransparency ? AnyShapeStyle(Ember.surface) : AnyShapeStyle(.ultraThinMaterial))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                        .fill(Ember.surface.opacity(reduceTransparency ? 0 : 0.7))
                )
                .shadow(color: .black.opacity(0.45), radius: 20, y: 8)
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        )
    }

    private var names: String {
        activeSounds
            .map { String(localized: String.LocalizationValue($0.nameKey)) }
            .formatted(.list(type: .and, width: .narrow))
    }
}
