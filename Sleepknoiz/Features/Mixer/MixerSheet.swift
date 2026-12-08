import SleepknoizCore
import SwiftUI

/// The mix in detail: one slider per sound, the master volume, play / pause and stop.
struct MixerSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var iconWell: CGFloat = 40

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.lg) {
            header
            ScrollView {
                VStack(spacing: Theme.Space.sm) {
                    if player.mixer.isEmpty {
                        Text("mixer.empty")
                            .font(.ui(.body))
                            .foregroundStyle(Graphite.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 120)
                            .multilineTextAlignment(.center)
                    }
                    ForEach(player.mixer.items, id: \.soundID) { item in
                        if let sound = app.catalog.sound(id: item.soundID) {
                            row(sound, volume: item.volume)
                                .transition(.opacity.combined(with: .scale(scale: 0.97)))
                        }
                    }
                }
                .animation(Motion.state(reduceMotion: reduceMotion), value: player.mixer.soundIDs)
            }
            .scrollBounceBehavior(.basedOnSize)
            TimerMenu()
            master
            controls
        }
        .padding(.horizontal, Theme.Space.lg)
        .padding(.top, Theme.Space.xl)
        .padding(.bottom, Theme.Space.md)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.bar + 6)
        .presentationBackground(Graphite.background)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Group {
                    if let mix = player.activeMix { Text(verbatim: mix.displayName) } else { Text("mixer.title") }
                }
                    .font(.display(.title2))
                    .foregroundStyle(Graphite.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("mixer.count \(player.mixer.count) \(MixerState.maxSounds)")
                    .font(.ui(.footnote))
                    .foregroundStyle(Theme.textTertiary)
                    .contentTransition(.numericText())
            }
            Spacer()
            SaveMixButton()
            Button("common.done") { dismiss() }
                .font(.ui(.body, weight: .semibold))
                .foregroundStyle(Graphite.accent)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    private func row(_ sound: Sound, volume: Float) -> some View {
        HStack(spacing: Theme.Space.sm) {
            Image(systemName: sound.symbol)
                .font(.ui(.body, weight: .medium))
                .foregroundStyle(Graphite.accent)
                .symbolRenderingMode(.hierarchical)
                .frame(width: iconWell, height: iconWell)
                .background(Graphite.accent.opacity(0.14), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text(LocalizedStringKey(sound.nameKey))
                    .font(.ui(.subheadline, weight: .medium))
                    .foregroundStyle(Graphite.textPrimary)
                Slider(value: volumeBinding(for: sound.id), in: 0...1)
                    .accessibilityLabel(Text(LocalizedStringKey(sound.nameKey)))
            }
            Button {
                player.remove(sound.id)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.ui(.title3))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Graphite.textSecondary)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(Text("mixer.remove \(String(localized: String.LocalizationValue(sound.nameKey)))"))
        }
        .padding(.vertical, Theme.Space.xs)
        .padding(.horizontal, Theme.Space.sm)
        .background(Graphite.surface, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
            .strokeBorder(Theme.hairline, lineWidth: 1))
    }

    private var master: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text("mixer.master")
                .font(.ui(.footnote, weight: .medium))
                .foregroundStyle(Graphite.textSecondary)
            HStack(spacing: Theme.Space.sm) {
                Image(systemName: "speaker.fill").accessibilityHidden(true)
                Slider(value: Binding(
                    get: { Double(player.mixer.masterVolume) },
                    set: { player.setMasterVolume(Float($0)) }
                ), in: 0...1)
                .accessibilityLabel(Text("mixer.master"))
                Image(systemName: "speaker.wave.3.fill").accessibilityHidden(true)
            }
            .font(.ui(.footnote))
            .foregroundStyle(Theme.textTertiary)
        }
    }

    private var controls: some View {
        HStack(spacing: Theme.Space.sm) {
            Button {
                player.togglePlayback()
            } label: {
                Label(player.isPlaying ? "player.pause" : "player.play",
                      systemImage: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.ui(.headline))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(Graphite.background)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Graphite.accent, in: .capsule)
            }
            .buttonStyle(.pressable)
            .disabled(player.mixer.isEmpty)
            .opacity(player.mixer.isEmpty ? 0.4 : 1)
            .sensoryFeedback(.impact(weight: .light), trigger: player.isPlaying)

            Button {
                player.stopAll()
            } label: {
                Text("player.stopAll")
                    .font(.ui(.headline))
                    .foregroundStyle(Graphite.textPrimary)
                    .padding(.horizontal, Theme.Space.lg)
                    .frame(minHeight: 52)
                    .background(Theme.surfaceRaised, in: .capsule)
            }
            .buttonStyle(.pressable)
            .disabled(player.mixer.isEmpty)
            .opacity(player.mixer.isEmpty ? 0.4 : 1)
        }
    }

    private func volumeBinding(for soundID: String) -> Binding<Double> {
        Binding(
            get: { Double(player.mixer.volume(for: soundID) ?? 0) },
            set: { player.setVolume(Float($0), for: soundID) }
        )
    }
}
