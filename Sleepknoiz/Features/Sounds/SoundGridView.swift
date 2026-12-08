import SleepknoizCore
import SwiftUI

/// Home screen: every sound, in sections by pack, with the mini player below.
struct SoundGridView: View {
    @Environment(AppModel.self) private var app
    @Environment(PlayerModel.self) private var player
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var tileMinWidth: CGFloat = 100
    @State private var showMixer = false
    @State private var showLimit = false
    @State private var showSettings = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                header
                MixesCarousel()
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
            VStack(spacing: Theme.Space.xs) {
                if showLimit {
                    LimitBanner()
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                if !player.mixer.isEmpty {
                    MiniPlayer { showMixer = true }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, Theme.Space.sm)
            .padding(.bottom, Theme.Space.xs)
        }
        .animation(Motion.state(reduceMotion: reduceMotion), value: player.mixer.isEmpty)
        .animation(Motion.state(reduceMotion: reduceMotion), value: showLimit)
        .sheet(isPresented: $showMixer) { MixerSheet() }
        .sheet(isPresented: $showSettings) { SettingsSheet() }
        .sheet(item: Bindable(app).storeFocus) { focus in StoreSheet(focusPackID: focus.packID) }
        .sensoryFeedback(.warning, trigger: player.limitReachedCount)
        .task(id: player.limitReachedCount) {
            guard player.limitReachedCount > 0 else { return }
            showLimit = true
            AccessibilityNotification.Announcement(String(localized: "mixer.limit")).post()
            try? await Task.sleep(for: .seconds(2.5))
            showLimit = false
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            greeting
            Spacer()
            HStack(spacing: Theme.Space.xs) {
                headerButton("bag", label: "store.title") { app.openStore() }
                headerButton("gearshape", label: "settings.title") { showSettings = true }
            }
        }
    }

    private func headerButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.ui(.body, weight: .semibold))
                .foregroundStyle(Graphite.textSecondary)
                .frame(width: 44, height: 44)
                .background(Graphite.surface, in: .circle)
                .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: 1))
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(Text(label))
    }

    private var greeting: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            TimelineView(.everyMinute) { context in
                Text(Greeting(date: context.date).key)
                    .font(.display())
                    .foregroundStyle(Graphite.textPrimary)
            }
            Text("home.subtitle")
                .font(.ui(.subheadline))
                .foregroundStyle(Graphite.textSecondary)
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
                    .foregroundStyle(Graphite.accent)
                    .accessibilityHidden(true)
                Text(LocalizedStringKey(pack.nameKey))
                    .font(.display(.title3))
                    .foregroundStyle(Graphite.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if locked {
                    Button {
                        app.openStore(at: pack.id)
                    } label: {
                        Label("pack.header.unlock", systemImage: "lock.open.fill")
                            .font(.ui(.footnote, weight: .semibold))
                            .foregroundStyle(Graphite.accent)
                            .padding(.horizontal, Theme.Space.sm)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.pressable)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: tileMinWidth), spacing: Theme.Space.sm)],
                      spacing: Theme.Space.sm) {
                ForEach(app.catalog.sounds(in: pack.id)) { sound in
                    SoundTile(
                        sound: sound,
                        state: tileState(sound, pack: pack, locked: locked),
                        onAdjust: locked ? nil : { delta in
                            guard let volume = player.mixer.volume(for: sound.id) else { return }
                            player.setVolume(volume + delta, for: sound.id)
                        }
                    ) {
                        guard !locked else {
                            app.openStore(at: pack.id)
                            return
                        }
                        Task { await player.toggle(sound.id, source: sound.source) }
                    }
                    .contextMenu {
                        if !locked { tileMenu(for: sound) }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tileMenu(for sound: Sound) -> some View {
        if player.isActive(sound.id) {
            Picker(selection: Binding(
                get: { Self.volumeStep(player.mixer.volume(for: sound.id) ?? 0) },
                set: { player.setVolume($0, for: sound.id) }
            )) {
                ForEach(Self.volumeSteps, id: \.self) { step in
                    Text(step, format: .percent.precision(.fractionLength(0))).tag(step)
                }
            } label: {
                Label("tile.menu.volume", systemImage: "speaker.wave.2")
            }
            .pickerStyle(.menu)
            Button("tile.menu.mixer", systemImage: "slider.horizontal.3") { showMixer = true }
            Button("tile.menu.stop", systemImage: "stop.fill", role: .destructive) { player.remove(sound.id) }
        } else {
            Button("tile.menu.play", systemImage: "play.fill") {
                Task { await player.add(sound.id, source: sound.source) }
            }
        }
    }

    static let volumeSteps: [Float] = [0.25, 0.5, 0.7, 1]

    /// The menu step closest to the current volume, so a checkmark always shows.
    static func volumeStep(_ volume: Float) -> Float {
        volumeSteps.min { abs($0 - volume) < abs($1 - volume) } ?? 0.7
    }

    private func tileState(_ sound: Sound, pack: Pack, locked: Bool) -> SoundTile.State {
        if locked { return .locked(packName: String(localized: String.LocalizationValue(pack.nameKey))) }
        guard let volume = player.volumes[sound.id] else { return .off }
        return player.isPlaying ? .playing(volume: volume) : .paused(volume: volume)
    }
}

/// Shown for a moment when a sixth sound is refused.
private struct LimitBanner: View {
    var body: some View {
        Label("mixer.limit", systemImage: "hand.raised.fill")
            .font(.ui(.subheadline, weight: .medium))
            .foregroundStyle(Graphite.textPrimary)
            .padding(.horizontal, Theme.Space.md)
            .padding(.vertical, Theme.Space.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surfaceRaised, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(Graphite.accent.opacity(0.4), lineWidth: 1))
            .accessibilityHidden(true) // announced instead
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
