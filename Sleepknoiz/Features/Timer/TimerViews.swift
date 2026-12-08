import SleepknoizCore
import SwiftUI

enum TimerFormat {
    /// "15 min", "1 h 30 min": for menus.
    static func preset(_ duration: Duration) -> String {
        duration.formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    /// "28:41" or "1:05:00": for the live countdown.
    static func countdown(_ duration: Duration) -> String {
        let rounded = Duration.seconds((duration / .seconds(1)).rounded(.up))
        return rounded >= .seconds(3600)
            ? rounded.formatted(.time(pattern: .hourMinuteSecond))
            : rounded.formatted(.time(pattern: .minuteSecond))
    }

    /// "28 minutes, 41 seconds": for VoiceOver.
    static func spoken(_ duration: Duration) -> String {
        Duration.seconds((duration / .seconds(1)).rounded(.up))
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide))
    }
}

/// The sleep timer row in the mixer: a menu with the presets, a custom duration and
/// "Until I stop".
struct TimerMenu: View {
    @Environment(PlayerModel.self) private var player
    @State private var showCustom = false

    var body: some View {
        Menu {
            Button("timer.untilStop", systemImage: "infinity") { player.setTimer(nil) }
            Divider()
            ForEach(SleepTimer.presets, id: \.self) { preset in
                Button(TimerFormat.preset(preset)) { player.setTimer(preset) }
            }
            Divider()
            Button("timer.custom", systemImage: "slider.horizontal.below.rectangle") { showCustom = true }
        } label: {
            HStack(spacing: Theme.Space.sm) {
                Image(systemName: "moon.zzz")
                    .font(.ui(.body))
                    .foregroundStyle(Graphite.textSecondary)
                    .frame(width: 24)
                Text("timer.title")
                    .font(.ui(.subheadline, weight: .medium))
                    .foregroundStyle(Graphite.textPrimary)
                Spacer()
                // A running timer reads like a bedside clock: large tabular figures.
                TimerValue()
                    .font(player.timer == nil ? .ui(.subheadline) : .ui(.title2).monospacedDigit())
                    .foregroundStyle(player.timer == nil ? Graphite.textSecondary : Graphite.textPrimary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.ui(.caption, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
            .padding(.vertical, Theme.Space.xs)
            .padding(.horizontal, Theme.Space.md)
            .frame(minHeight: 56)
            .background(Graphite.surface, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .strokeBorder(Theme.hairline, lineWidth: 1))
            .contentShape(.rect)
        }
        .disabled(player.mixer.isEmpty)
        .opacity(player.mixer.isEmpty ? 0.5 : 1)
        .sheet(isPresented: $showCustom) { CustomTimerSheet() }
        .sensoryFeedback(.selection, trigger: player.timer?.duration)
    }
}

/// "Until I stop", or the live countdown.
struct TimerValue: View {
    @Environment(PlayerModel.self) private var player

    var body: some View {
        if player.timer != nil {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                let left = player.timerRemaining(at: .now) ?? .zero
                Text(TimerFormat.countdown(left))
                    .contentTransition(.numericText(countsDown: true))
                    .accessibilityLabel(Text("timer.a11y.remaining \(TimerFormat.spoken(left))"))
            }
        } else {
            Text("timer.untilStop")
        }
    }
}

/// Hours and minutes wheels for a custom timer (5 min – 12 h).
struct CustomTimerSheet: View {
    @Environment(PlayerModel.self) private var player
    @Environment(\.dismiss) private var dismiss
    @State private var hours = 1
    @State private var minutes = 0

    private var duration: Duration {
        SleepTimer.clampedCustom(.seconds(hours * 3600 + minutes * 60))
    }

    var body: some View {
        VStack(spacing: Theme.Space.lg) {
            Text("timer.custom.title")
                .font(.display(.title3))
                .foregroundStyle(Graphite.textPrimary)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: 0) {
                Picker("timer.custom.hours", selection: $hours) {
                    ForEach(0...12, id: \.self) { Text("timer.custom.h \($0)").tag($0) }
                }
                Picker("timer.custom.minutes", selection: $minutes) {
                    ForEach(Array(stride(from: 0, through: 55, by: 5)), id: \.self) { Text("timer.custom.min \($0)").tag($0) }
                }
            }
            .pickerStyle(.wheel)
            .frame(maxHeight: 180)
            Button {
                player.setTimer(duration)
                dismiss()
            } label: {
                Text("timer.custom.start \(TimerFormat.preset(duration))")
                    .font(.ui(.body, weight: .medium))
                    .foregroundStyle(Graphite.background)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Graphite.accent, in: .rect(cornerRadius: Theme.Radius.control, style: .continuous))
            }
            .buttonStyle(.pressable)
        }
        .padding(Theme.Space.lg)
        .presentationDetents([.height(380)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Graphite.background)
        .presentationCornerRadius(Theme.Radius.bar)
        .onChange(of: hours) { _, new in if new == 12 { minutes = 0 } }
    }
}
