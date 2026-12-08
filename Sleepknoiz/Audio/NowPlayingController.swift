import MediaPlayer
import SleepknoizCore
import SwiftUI

/// Lock screen and Control Center: what is playing, the timer as progress, and
/// play / pause / toggle. Every other remote command is disabled.
@MainActor
final class NowPlayingController {
    struct Snapshot: Equatable {
        var title: String
        var soundNames: [String]
        var isPlaying: Bool
        /// Total and remaining time of the sleep timer, if one is set.
        var timer: (duration: Duration, remaining: Duration)?

        static func == (lhs: Snapshot, rhs: Snapshot) -> Bool {
            lhs.title == rhs.title && lhs.soundNames == rhs.soundNames && lhs.isPlaying == rhs.isPlaying
                && lhs.timer?.duration == rhs.timer?.duration && lhs.timer?.remaining == rhs.timer?.remaining
        }
    }

    private let center = MPNowPlayingInfoCenter.default()
    private lazy var artwork: MPMediaItemArtwork = Self.makeArtwork()

    init(onPlay: @escaping @MainActor () -> Void,
         onPause: @escaping @MainActor () -> Void,
         onToggle: @escaping @MainActor () -> Void) {
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.addTarget { @Sendable _ in
            Task { @MainActor in onPlay() }
            return .success
        }
        commands.pauseCommand.addTarget { @Sendable _ in
            Task { @MainActor in onPause() }
            return .success
        }
        commands.togglePlayPauseCommand.addTarget { @Sendable _ in
            Task { @MainActor in onToggle() }
            return .success
        }
        for command in [commands.nextTrackCommand, commands.previousTrackCommand, commands.stopCommand,
                        commands.skipForwardCommand, commands.skipBackwardCommand, commands.seekForwardCommand,
                        commands.seekBackwardCommand, commands.changePlaybackPositionCommand,
                        commands.changePlaybackRateCommand, commands.changeRepeatModeCommand,
                        commands.changeShuffleModeCommand, commands.ratingCommand, commands.likeCommand,
                        commands.dislikeCommand, commands.bookmarkCommand] {
            command.isEnabled = false
        }
    }

    /// `nil` clears the lock screen (nothing in the mix).
    func update(_ snapshot: Snapshot?) {
        guard let snapshot else {
            center.nowPlayingInfo = nil
            return
        }
        var info = Self.info(for: snapshot, album: AppInfo.displayName)
        info[MPMediaItemPropertyArtwork] = artwork
        center.nowPlayingInfo = info
    }

    /// The dictionary without artwork, separate so it can be tested.
    static func info(for snapshot: Snapshot, album: String) -> [String: Any] {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: snapshot.title,
            MPMediaItemPropertyArtist: snapshot.soundNames.joined(separator: " · "),
            MPMediaItemPropertyAlbumTitle: album,
            MPNowPlayingInfoPropertyPlaybackRate: snapshot.isPlaying ? 1.0 : 0.0,
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
        ]
        if let timer = snapshot.timer {
            let total = timer.duration / .seconds(1)
            info[MPMediaItemPropertyPlaybackDuration] = total
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = max(0, total - timer.remaining / .seconds(1))
        }
        return info
    }

    /// Ember artwork drawn once: the warm gradient and a moon.
    private static func makeArtwork() -> MPMediaItemArtwork {
        let art = ZStack {
            RadialGradient(colors: [Ember.accent.opacity(0.55), Ember.background],
                           center: .init(x: 0.3, y: 0.25), startRadius: 10, endRadius: 520)
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 220, weight: .light))
                .foregroundStyle(Ember.glow)
        }
        .frame(width: 600, height: 600)
        let renderer = ImageRenderer(content: art)
        renderer.scale = 1
        let image = renderer.uiImage ?? UIImage()
        return MPMediaItemArtwork(boundsSize: image.size) { @Sendable _ in image }
    }
}
