import Foundation
import Observation
import SleepknoizCore
import os

/// Composition root: builds the services and the models, and wires them together by hand.
@MainActor
@Observable
final class AppModel {
    let catalog: SoundCatalog
    let player: PlayerModel
    /// Packs the user owns. Step 12 fills this from StoreKit.
    private(set) var unlockedPacks: Set<String> = []
    @ObservationIgnored private var nowPlaying: NowPlayingController?

    init(bundle: Bundle = .main) {
        catalog = Self.loadCatalog(from: bundle)
        let session = AudioSessionController()
        let engine = AVAudioEngineService(session: session) { fileName in
            bundle.url(forResource: fileName, withExtension: nil)
                ?? bundle.url(forResource: fileName, withExtension: nil, subdirectory: "Sounds")
        }
        player = PlayerModel(engine: engine)
        nowPlaying = NowPlayingController(
            onPlay: { [weak self] in self?.player.play() },
            onPause: { [weak self] in self?.player.pause() },
            onToggle: { [weak self] in self?.player.togglePlayback() }
        )
        observeNowPlaying()
    }

    /// Keeps the lock screen in step with the player. Observation re-arms after each change.
    private func observeNowPlaying() {
        let snapshot = withObservationTracking {
            nowPlayingSnapshot()
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeNowPlaying() }
        }
        nowPlaying?.update(snapshot)
    }

    private func nowPlayingSnapshot() -> NowPlayingController.Snapshot? {
        guard !player.mixer.isEmpty else { return nil }
        let names = player.mixer.soundIDs.compactMap { id in
            catalog.sound(id: id).map { String(localized: String.LocalizationValue($0.nameKey)) }
        }
        let timer = player.timer.map { ($0.duration, $0.remaining(at: .now)) }
        return .init(title: String(localized: "nowplaying.customMix"), soundNames: names,
                     isPlaying: player.isPlaying, timer: timer)
    }

    private static func loadCatalog(from bundle: Bundle) -> SoundCatalog {
        let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "Catalog")
        do {
            guard let url = bundle.url(forResource: "Catalog", withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            let catalog = try SoundCatalog(data: Data(contentsOf: url))
            let issues = catalog.validationIssues()
            assert(issues.isEmpty, "Catalog.json is invalid: \(issues)")
            return catalog
        } catch {
            log.fault("Catalog.json could not be loaded: \(error.localizedDescription)")
            assertionFailure("Catalog.json could not be loaded: \(error)")
            return .empty
        }
    }
}
