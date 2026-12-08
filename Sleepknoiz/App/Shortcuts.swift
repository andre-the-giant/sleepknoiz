import AppIntents

/// "Play my last mix in Sleepknoiz" for Siri, Spotlight and the Shortcuts app.
struct SleepknoizShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PlayMixIntent(),
            phrases: [
                "Play my last mix in \(.applicationName)",
                "Start \(.applicationName)",
            ],
            shortTitle: "shortcut.playLast",
            systemImageName: "moon.zzz.fill"
        )
        AppShortcut(
            intent: StopPlaybackIntent(),
            phrases: ["Stop \(.applicationName)"],
            shortTitle: "intent.stop.title",
            systemImageName: "stop.fill"
        )
    }
}
