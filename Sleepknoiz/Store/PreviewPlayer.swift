import AVFoundation
import Observation
import os

/// Plays a locked sound alone for 10 seconds (1 s fade in and out), pausing the current
/// mix and resuming it afterwards. Previews do not count toward the five-sound limit.
@MainActor
@Observable
final class PreviewPlayer {
    static let length: Duration = .seconds(10)
    static let fade: TimeInterval = 1

    private(set) var soundID: String?

    @ObservationIgnored private let session: AudioSessionController
    @ObservationIgnored private let player: PlayerModel
    @ObservationIgnored private let resolveFile: (String) -> URL?
    @ObservationIgnored private var audio: AVAudioPlayer?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var resumeMixAfter = false
    @ObservationIgnored private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "Preview")

    init(session: AudioSessionController, player: PlayerModel, resolveFile: @escaping (String) -> URL?) {
        self.session = session
        self.player = player
        self.resolveFile = resolveFile
    }

    func toggle(soundID: String, fileName: String) {
        if self.soundID == soundID { stop() } else { start(soundID: soundID, fileName: fileName) }
    }

    func start(soundID: String, fileName: String) {
        stop(fadeOut: false)
        guard let url = resolveFile(fileName) else { return }
        do {
            if !session.isActive { try session.activate() }
            let audio = try AVAudioPlayer(contentsOf: url)
            audio.numberOfLoops = -1
            audio.volume = 0
            resumeMixAfter = player.isPlaying
            player.pause()
            audio.play()
            audio.setVolume(0.8, fadeDuration: Self.fade)
            self.audio = audio
            self.soundID = soundID
            task = Task { [weak self] in
                try? await Task.sleep(for: Self.length - .seconds(Self.fade))
                guard !Task.isCancelled else { return }
                self?.stop()
            }
        } catch {
            log.error("Preview failed: \(error.localizedDescription)")
        }
    }

    /// Stops the preview (with a short fade) and resumes the mix if it was playing.
    func stop(fadeOut: Bool = true) {
        task?.cancel()
        task = nil
        guard let audio else { return }
        self.audio = nil
        soundID = nil
        if fadeOut {
            audio.setVolume(0, fadeDuration: Self.fade)
            Task {
                try? await Task.sleep(for: .seconds(Self.fade))
                audio.stop()
            }
        } else {
            audio.stop()
        }
        if resumeMixAfter {
            resumeMixAfter = false
            player.play()
        }
    }
}
