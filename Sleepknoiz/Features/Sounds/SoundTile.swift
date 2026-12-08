import SleepknoizCore
import SwiftUI

/// One sound in the grid. Tap plays or stops it. A locked tile shows a lock and its pack.
struct SoundTile: View {
    enum State: Equatable {
        case off
        case playing(volume: Float)
        case paused(volume: Float)
        case locked(packName: String)
    }

    let sound: Sound
    let state: State
    /// VoiceOver swipe up / down on an active tile changes its volume by this step.
    var onAdjust: ((Float) -> Void)?
    let action: () -> Void

    @ScaledMetric(relativeTo: .subheadline) private var minHeight: CGFloat = 112
    @ScaledMetric(relativeTo: .title2) private var iconSize: CGFloat = 26
    @ScaledMetric(relativeTo: .title2) private var iconBox: CGFloat = 36
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @SwiftUI.State private var lockedTaps = 0

    private var isOn: Bool {
        switch state {
        case .playing, .paused: true
        default: false
        }
    }

    private var isPlaying: Bool {
        if case .playing = state { true } else { false }
    }

    private var isLocked: Bool {
        if case .locked = state { true } else { false }
    }

    var body: some View {
        Button {
            if isLocked { lockedTaps += 1 }
            action()
        } label: {
            VStack(spacing: Theme.Space.sm) {
                icon
                Text(LocalizedStringKey(sound.nameKey))
                    .font(.ui(.subheadline, weight: isOn ? .medium : .regular))
                    .foregroundStyle(isOn ? Graphite.textPrimary : Graphite.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.85)
                VolumeLine(level: activeVolume, isLive: isPlaying)
            }
            .padding(.horizontal, Theme.Space.sm)
            .padding(.top, Theme.Space.md)
            .padding(.bottom, Theme.Space.sm)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(background)
            .overlay(alignment: .topTrailing) { lockBadge }
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                    .strokeBorder(isOn ? Graphite.accent.opacity(0.5) : Theme.hairline, lineWidth: 1)
            )
            .contentShape(.rect(cornerRadius: Theme.Radius.tile))
            .opacity(isLocked ? 0.62 : 1)
        }
        .buttonStyle(.pressable)
        .animation(Motion.state(reduceMotion: reduceMotion), value: state)
        .sensoryFeedback(.selection, trigger: isOn)
        .sensoryFeedback(.impact(weight: .light), trigger: lockedTaps)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(sound.nameKey)))
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(isLocked ? Text("tile.a11y.hint.locked") : Text(""))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityAdjustableAction { direction in
            guard isOn, let onAdjust else { return }
            switch direction {
            case .increment: onAdjust(0.1)
            case .decrement: onAdjust(-0.1)
            @unknown default: break
            }
        }
    }

    private var activeVolume: Float? {
        switch state {
        case .playing(let volume), .paused(let volume): volume
        default: nil
        }
    }

    private var icon: some View {
        Image(systemName: sound.symbol)
            .font(.system(size: iconSize, weight: .light))
            .foregroundStyle(isOn ? Graphite.textPrimary : Graphite.textSecondary)
            .frame(height: iconBox)
    }

    /// Off: the base surface. On: one surface step up, with the accent hairline from the overlay.
    private var background: some View {
        RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
            .fill(isOn ? Theme.surfaceRaised : Graphite.surface)
    }

    @ViewBuilder private var lockBadge: some View {
        if isLocked {
            Image(systemName: "lock.fill")
                .font(.ui(.caption2, weight: .medium))
                .foregroundStyle(Graphite.textSecondary)
                .padding(Theme.Space.sm)
                .accessibilityHidden(true)
        }
    }

    private var accessibilityValue: Text {
        switch state {
        case .off: Text("tile.a11y.off")
        case .playing(let volume): Text("tile.a11y.playing \(Int((volume * 100).rounded()))")
        case .paused: Text("tile.a11y.paused")
        case .locked(let packName): Text("tile.a11y.locked \(packName)")
        }
    }
}

/// The signature detail: a thin line showing a sound's volume, like the dial position on a
/// bedside sound machine. Space is reserved when off,
/// so a tile never changes height.
struct VolumeLine: View {
    let level: Float?
    var isLive = true

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.hairline)
                Capsule()
                    .fill(isLive ? Graphite.accent : Theme.textTertiary)
                    .frame(width: proxy.size.width * CGFloat(min(max(level ?? 0, 0), 1)))
            }
        }
        .frame(height: 2)
        .padding(.horizontal, Theme.Space.xs)
        .opacity(level == nil ? 0 : 1)
        .accessibilityHidden(true)
    }
}
