import SleepknoizCore
import SwiftUI

/// Home screen: every sound, in sections by pack, with the mini player below.
struct SoundGridView: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @ScaledMetric(relativeTo: .subheadline) private var tileMinWidth: CGFloat = 100

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                header
                ForEach(app.catalog.packs) { pack in
                    section(for: pack)
                }
            }
            .padding(.horizontal, Theme.Space.lg)
            .padding(.top, Theme.Space.md)
            .padding(.bottom, Theme.Space.xxl)
        }
        .scrollIndicators(.hidden)
        .background { AmbientBackground(intensity: player.isPlaying ? 1 : 0.7) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !player.volumes.isEmpty {
                MiniPlayer()
                    .padding(.horizontal, Theme.Space.sm)
                    .padding(.bottom, Theme.Space.xs)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Motion.state, value: player.volumes.isEmpty)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            TimelineView(.everyMinute) { context in
                Text(Greeting(date: context.date).key)
                    .font(.display())
                    .foregroundStyle(Ember.textPrimary)
            }
            Text("home.subtitle")
                .font(.ui(.subheadline))
                .foregroundStyle(Ember.textSecondary)
        }
        .padding(.top, Theme.Space.sm)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func section(for pack: Pack) -> some View {
        let locked = !pack.isFree && !app.unlockedPacks.contains(pack.id)
        return VStack(alignment: .leading, spacing: Theme.Space.sm) {
            HStack(spacing: Theme.Space.xs) {
                Image(systemName: pack.symbol)
                    .font(.ui(.subheadline, weight: .semibold))
                    .foregroundStyle(Ember.accent)
                    .accessibilityHidden(true)
                Text(LocalizedStringKey(pack.nameKey))
                    .font(.display(.title3))
                    .foregroundStyle(Ember.textPrimary)
                Spacer()
                if locked {
                    Label("pack.header.locked", systemImage: "lock.fill")
                        .font(.ui(.caption, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: tileMinWidth), spacing: Theme.Space.sm)],
                      spacing: Theme.Space.sm) {
                ForEach(app.catalog.sounds(in: pack.id)) { sound in
                    SoundTile(sound: sound, state: tileState(sound, pack: pack, locked: locked)) {
                        guard !locked else { return }
                        Task { await player.toggle(sound.id, source: sound.source) }
                    }
                }
            }
        }
    }

    private func tileState(_ sound: Sound, pack: Pack, locked: Bool) -> SoundTile.State {
        if locked { return .locked(packName: String(localized: String.LocalizationValue(pack.nameKey))) }
        guard let volume = player.volumes[sound.id] else { return .off }
        return player.isPlaying ? .playing(volume: volume) : .paused(volume: volume)
    }
}

/// Greeting that follows the time of day.
struct Greeting {
    let key: LocalizedStringKey

    init(date: Date, calendar: Calendar = .current) {
        switch calendar.component(.hour, from: date) {
        case 5..<12: key = "home.greeting.morning"
        case 12..<18: key = "home.greeting.afternoon"
        case 18..<22: key = "home.greeting.evening"
        default: key = "home.greeting.night"
        }
    }
}
