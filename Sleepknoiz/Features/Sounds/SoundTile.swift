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
    @ScaledMetric(relativeTo: .title2) private var iconWell: CGFloat = 52
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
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
                    .font(.ui(.subheadline, weight: .medium))
                    .foregroundStyle(isOn ? Graphite.textPrimary : Graphite.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, Theme.Space.xs)
            .padding(.vertical, Theme.Space.md)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(background)
            .overlay(alignment: .topTrailing) { lockBadge }
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                    .strokeBorder(isOn ? Graphite.accent.opacity(0.55) : Theme.hairline, lineWidth: 1)
            )
            .contentShape(.rect(cornerRadius: Theme.Radius.tile))
            .opacity(isLocked ? 0.62 : 1)
        }
        .buttonStyle(.pressable)
        .keyframeAnimator(initialValue: 0.0, trigger: reduceMotion ? 0 : lockedTaps) { content, offset in
            content.offset(x: offset)
        } keyframes: { _ in
            KeyframeTrack {
                SpringKeyframe(-5, duration: 0.07)
                SpringKeyframe(4, duration: 0.07)
                SpringKeyframe(-2, duration: 0.07)
                SpringKeyframe(0, duration: 0.1)
            }
        }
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

    private var icon: some View {
        ZStack {
            Circle()
                .fill(isOn ? Graphite.accent.opacity(0.16) : Theme.surfaceRaised)
            Image(systemName: sound.symbol)
                .font(.system(size: iconSize, weight: .regular))
                .foregroundStyle(isOn ? Graphite.accent : Graphite.textSecondary)
                .symbolEffect(.variableColor.iterative.dimInactiveLayers, options: .speed(0.4),
                              isActive: isPlaying && !reduceMotion)
                .symbolRenderingMode(.hierarchical)
        }
        .frame(width: iconWell, height: iconWell)
    }

    private var background: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                .fill(LinearGradient(colors: [Theme.surfaceRaised.opacity(0.9), Graphite.surface],
                                     startPoint: .top, endPoint: .bottom))
            if isOn {
                RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous)
                    .fill(RadialGradient(colors: [Graphite.accent.opacity(reduceTransparency ? 0.12 : 0.22), .clear],
                                         center: .top, startRadius: 0, endRadius: 140))
                    .transition(.opacity)
            }
        }
        .shadow(color: isPlaying ? Graphite.accent.opacity(0.18) : .black.opacity(0.25),
                radius: isPlaying ? 14 : 6, y: isPlaying ? 0 : 3)
    }

    @ViewBuilder private var lockBadge: some View {
        if isLocked {
            Image(systemName: "lock.fill")
                .font(.ui(.caption2, weight: .semibold))
                .foregroundStyle(Graphite.textSecondary)
                .padding(Theme.Space.xs + 2)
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
