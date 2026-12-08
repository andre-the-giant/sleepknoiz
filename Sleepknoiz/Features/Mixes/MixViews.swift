import SleepknoizCore
import SwiftUI

extension Mix {
    /// Built-ins follow the app language; the user's mixes keep their name.
    var displayName: String {
        if let nameKey { String(localized: String.LocalizationValue(nameKey)) } else { name }
    }
}

/// Horizontal row of mixes on the home screen: favorites first, then built-ins, then yours.
struct MixesCarousel: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @State private var renaming: Mix?
    @State private var newName = ""

    private var mixes: [Mix] {
        let all = app.library.all
        return all.filter(\.isFavorite) + all.filter { !$0.isFavorite }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.sm) {
            Text("mixes.title")
                .font(.display(.title3))
                .foregroundStyle(Ember.textPrimary)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal) {
                LazyHStack(spacing: Theme.Space.sm) {
                    ForEach(mixes) { mix in
                        MixCard(mix: mix,
                                isActive: player.activeMix?.id == mix.id,
                                hasLockedSounds: mix.soundIDs.contains(where: app.isLocked)) {
                            Task { await app.play(mix) }
                        }
                        .contextMenu { menu(for: mix) }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
        }
        .alert("mixes.rename", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("mixes.save.placeholder", text: $newName)
            Button("common.save") {
                if let renaming { app.rename(renaming, to: newName) }
            }
            Button("common.cancel", role: .cancel) {}
        }
    }

    @ViewBuilder
    private func menu(for mix: Mix) -> some View {
        Button(mix.isFavorite ? "mixes.unfavorite" : "mixes.favorite",
               systemImage: mix.isFavorite ? "star.slash" : "star") {
            app.toggleFavorite(mix)
        }
        if !mix.isBuiltIn {
            Button("mixes.rename", systemImage: "pencil") {
                newName = mix.name
                renaming = mix
            }
            Button("mixes.delete", systemImage: "trash", role: .destructive) { app.delete(mix) }
        }
    }
}

struct MixCard: View {
    let mix: Mix
    let isActive: Bool
    let hasLockedSounds: Bool
    let action: () -> Void

    @Environment(AppModel.self) private var app
    @ScaledMetric(relativeTo: .headline) private var width: CGFloat = 160
    @ScaledMetric(relativeTo: .caption) private var chip: CGFloat = 26

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Theme.Space.sm) {
                HStack(spacing: -6) {
                    ForEach(mix.soundIDs.prefix(5), id: \.self) { id in
                        Image(systemName: app.catalog.sound(id: id)?.symbol ?? "questionmark")
                            .font(.ui(.caption2, weight: .semibold))
                            .foregroundStyle(Ember.accent)
                            .frame(width: chip, height: chip)
                            .background(Theme.surfaceRaised, in: .circle)
                            .overlay(Circle().strokeBorder(Ember.surface, lineWidth: 2))
                    }
                    Spacer(minLength: 0)
                    if mix.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.ui(.caption))
                            .foregroundStyle(Ember.glow)
                    }
                }
                Text(mix.displayName)
                    .font(.display(.headline))
                    .foregroundStyle(Ember.textPrimary)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                HStack(spacing: Theme.Space.xxs) {
                    if hasLockedSounds {
                        Image(systemName: "lock.fill")
                    }
                    Text("mixes.sounds \(mix.items.count)")
                }
                .font(.ui(.caption))
                .foregroundStyle(Theme.textTertiary)
            }
            .padding(Theme.Space.md)
            .frame(width: width, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.surfaceRaised, Ember.surface], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(isActive ? Ember.accent.opacity(0.6) : Theme.hairline, lineWidth: 1)
            )
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(.selection, trigger: isActive)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(mix.displayName))
        .accessibilityValue(Text("mixes.sounds \(mix.items.count)"))
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}

/// "Save mix" in the mixer sheet, with a name prompt.
struct SaveMixButton: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @State private var asking = false
    @State private var name = ""
    @State private var savedCount = 0

    var body: some View {
        Button {
            name = ""
            asking = true
        } label: {
            Label("mixes.save", systemImage: savedCount > 0 && player.activeMix != nil ? "checkmark" : "square.and.arrow.down")
                .font(.ui(.subheadline, weight: .semibold))
                .foregroundStyle(Ember.accent)
                .frame(minHeight: 44)
                .contentTransition(.symbolEffect(.replace))
        }
        .disabled(player.mixer.isEmpty)
        .sensoryFeedback(.success, trigger: savedCount)
        .alert("mixes.save.title", isPresented: $asking) {
            TextField("mixes.save.placeholder", text: $name)
            Button("common.save") {
                if let mix = app.saveCurrentMix(named: name) {
                    app.player.adopt(mix)
                    savedCount += 1
                }
            }
            Button("common.cancel", role: .cancel) {}
        }
    }
}
