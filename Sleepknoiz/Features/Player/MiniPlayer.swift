import SleepknoizCore
import SwiftUI

/// The bar at the bottom while a mix is active: what is in it, play / pause, stop.
/// Tapping it or swiping it up opens the mixer.
struct MiniPlayer: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var chip: CGFloat = 36
    @ScaledMetric(relativeTo: .body) private var playSize: CGFloat = 52
    @ScaledMetric(relativeTo: .body) private var stopSize: CGFloat = 44
    @State private var lift: CGFloat = 0
    let openMixer: () -> Void

    /// Upward travel (points) or flick distance that opens the mixer.
    private static let openDistance: CGFloat = 36

    private var activeSounds: [Sound] {
        player.mixer.soundIDs.compactMap(app.catalog.sound(id:))
    }

    var body: some View {
        VStack(spacing: Theme.Space.xs) {
            Capsule()
                .fill(Theme.textTertiary.opacity(0.5))
                .frame(width: 36, height: 4)
                .accessibilityHidden(true)
            controls
        }
        .padding(.top, Theme.Space.xs)
        .padding([.horizontal, .bottom], Theme.Space.sm)
        .background {
            // A solid raised surface: depth from the surface step and the hairline, not glass.
            RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                .fill(Graphite.surface)
                .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        }
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.bar, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1)
        )
        .offset(y: lift)
        .gesture(swipeUp)
    }

    /// Follows the finger upward with resistance; opens the mixer past a short distance or on a flick.
    private var swipeUp: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                let up = min(value.translation.height, 0)
                lift = reduceMotion ? 0 : -sqrt(-up) * 3
            }
            .onEnded { value in
                let opens = value.translation.height < -Self.openDistance
                    || value.predictedEndTranslation.height < -Self.openDistance * 3
                withAnimation(Motion.state(reduceMotion: reduceMotion)) { lift = 0 }
                if opens { openMixer() }
            }
    }

    private var controls: some View {
        HStack(spacing: Theme.Space.sm) {
            Button(action: openMixer) {
                HStack(spacing: Theme.Space.sm) {
                    chips
                    VStack(alignment: .leading, spacing: 2) {
                        Text(names)
                            .font(.ui(.body, weight: .medium))
                            .foregroundStyle(Graphite.textPrimary)
                            .lineLimit(1)
                        Group {
                            if player.timer != nil {
                                Label { TimerValue().monospacedDigit() } icon: { Image(systemName: "moon.zzz") }
                                    .foregroundStyle(Graphite.textSecondary)
                            } else {
                                Label("miniplayer.open", systemImage: "chevron.up")
                                    .foregroundStyle(Theme.textTertiary)
                            }
                        }
                        .labelStyle(.titleAndIcon)
                        .font(.ui(.footnote))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: playSize)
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
                    .font(.ui(.title2, weight: .medium))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(Graphite.background)
                    .frame(width: playSize, height: playSize)
                    .background(Graphite.accent, in: .circle)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(player.isPlaying ? Text("player.pause") : Text("player.play"))
            .sensoryFeedback(.impact(weight: .light), trigger: player.isPlaying)

            Button {
                player.stopAll()
            } label: {
                Image(systemName: "xmark")
                    .font(.ui(.body, weight: .medium))
                    .foregroundStyle(Graphite.textSecondary)
                    .frame(width: stopSize, height: stopSize)
                    .background(Theme.surfaceRaised, in: .circle)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("player.stopAll"))
        }
    }

    private var chips: some View {
        HStack(spacing: -Theme.Space.xs) {
            ForEach(activeSounds.prefix(5)) { sound in
                Image(systemName: sound.symbol)
                    .font(.ui(.subheadline, weight: .medium))
                    .foregroundStyle(Graphite.textSecondary)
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
