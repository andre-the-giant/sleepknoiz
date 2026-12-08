import SleepknoizCore
import SwiftUI

/// Temporary sound check until the sound grid lands (step 6): the three generated noises
/// and a play / pause button, enough to try the engine on a device.
struct RootView: View {
    @Environment(PlayerModel.self) private var player

    private let noises: [(id: String, name: LocalizedStringKey, color: NoiseColor)] = [
        ("white", "sound.white", .white),
        ("pink", "sound.pink", .pink),
        ("brown", "sound.brown", .brown),
    ]

    var body: some View {
        ZStack {
            Ember.backgroundGradient.ignoresSafeArea()
            VStack(spacing: 28) {
                VStack(spacing: 8) {
                    Text(AppInfo.displayName)
                        .font(.system(.largeTitle, design: .serif, weight: .semibold))
                        .foregroundStyle(Ember.textPrimary)
                    Text("root.placeholder.subtitle")
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(Ember.textSecondary)
                }
                .multilineTextAlignment(.center)

                VStack(spacing: 12) {
                    ForEach(noises, id: \.id) { noise in
                        noiseRow(noise.id, name: noise.name, color: noise.color)
                    }
                }

                Button {
                    player.togglePlayback()
                } label: {
                    Label(player.isPlaying ? "player.pause" : "player.play",
                          systemImage: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(.headline, design: .rounded))
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .tint(Ember.accent)
                .foregroundStyle(Ember.background)
                .disabled(player.volumes.isEmpty)
            }
            .padding(24)
        }
    }

    private func noiseRow(_ id: String, name: LocalizedStringKey, color: NoiseColor) -> some View {
        let active = player.isActive(id)
        return Button {
            Task { await player.toggle(id, source: .generated(color)) }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "waveform")
                    .font(.title3)
                    .foregroundStyle(active ? Ember.accent : Ember.textSecondary)
                    .symbolEffect(.variableColor.iterative, isActive: active && player.isPlaying)
                    .frame(width: 28)
                Text(name)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(Ember.textPrimary)
                Spacer()
                Image(systemName: active ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(active ? Ember.accent : Ember.textSecondary.opacity(0.5))
            }
            .padding(.horizontal, 18)
            .frame(minHeight: 56)
            .background(Ember.surface, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(active ? Ember.accent.opacity(0.5) : Ember.border))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: active)
    }
}

#Preview {
    RootView()
        .environment(AppModel().player)
        .preferredColorScheme(.dark)
}
