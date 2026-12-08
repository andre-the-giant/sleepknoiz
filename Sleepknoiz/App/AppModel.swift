import Foundation
import Observation
import SleepknoizCore
import WidgetKit
import os

/// Composition root: builds the services and the models, and wires them together by hand.
@MainActor
@Observable
final class AppModel {
    let catalog: SoundCatalog
    let player: PlayerModel
    let store: StoreModel
    let preview: PreviewPlayer
    /// The pack the store sheet opens at; non-nil shows the sheet.
    var storeFocus: StoreFocus?
    private(set) var library: MixLibrary
    @ObservationIgnored private var nowPlaying: NowPlayingController?
    @ObservationIgnored private let mixStore: MixStore
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    @ObservationIgnored private let log = Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "AppModel")
    @ObservationIgnored private let widgetDefaults: UserDefaults
    @ObservationIgnored private var cpuMeter: Task<Void, Never>?

    /// The one instance. Created at launch, also when the system starts the app in the
    /// background to run a widget or Siri intent.
    static let shared = AppModel()

    struct StoreFocus: Identifiable, Equatable {
        var packID: String?
        var id: String { packID ?? "all" }
    }

    /// Packs the user owns (from StoreKit, cached for offline launch).
    var unlockedPacks: Set<String> { store.unlockedPacks }

    init(bundle: Bundle = .main, mixStore: MixStore? = nil, purchases: PurchaseService? = nil,
         defaults: UserDefaults = AppGroup.defaults) {
        catalog = Self.loadCatalog(from: bundle)
        widgetDefaults = defaults
        let mixFile = mixStore ?? MixStore(fileURL: MixStore.defaultURL(appGroupContainer: AppGroup.containerURL))
        self.mixStore = mixFile
        do {
            library = try mixFile.load()
        } catch {
            Logger(subsystem: "com.yourwebsquad.sleepknoiz", category: "AppModel")
                .error("Mixes file is damaged, starting fresh: \(error.localizedDescription)")
            library = MixLibrary()
        }
        let session = AudioSessionController()
        let resolveFile: (String) -> URL? = { fileName in
            bundle.url(forResource: fileName, withExtension: nil)
                ?? bundle.url(forResource: fileName, withExtension: nil, subdirectory: "Sounds")
        }
        let engine = AVAudioEngineService(session: session, resolveFile: resolveFile)
        player = PlayerModel(engine: engine)
        store = StoreModel(service: purchases ?? StoreKitPurchaseService(), catalog: catalog, defaults: defaults)
        preview = PreviewPlayer(session: session, player: player, resolveFile: resolveFile)
        nowPlaying = NowPlayingController(
            onPlay: { [weak self] in self?.player.play() },
            onPause: { [weak self] in self?.player.pause() },
            onToggle: { [weak self] in self?.player.togglePlayback() }
        )
        observeNowPlaying()
        observeLastMix()
        observeEntitlements()
        observeWidgetSnapshot()
        #if DEBUG
        cpuMeter = CPUMeter.start { [weak self] in self?.player.mixer.count ?? 0 }
        #endif
    }

    /// Registers the intent handlers. Only the shared app instance does this.
    func registerIntentHandlers() {
        PlaybackRouter.play = { [weak self] id in await self?.playFromIntent(mixID: id) }
        PlaybackRouter.stop = { [weak self] in self?.player.stopAll() }
    }

    /// A mix by id, else the last mix, else Rainy Night.
    func playFromIntent(mixID: UUID?) async {
        let mix = mixID.flatMap(library.mix(id:)) ?? (mixID == nil ? library.lastMix : nil) ?? BuiltInMixes.rainyNight
        await play(mix)
    }

    // MARK: - Widget

    /// What the widget shows, with names and symbols resolved here.
    func widgetSnapshot() -> WidgetSnapshot {
        func summary(_ mix: Mix) -> WidgetSnapshot.MixSummary {
            .init(id: mix.id, name: mix.displayName,
                  symbols: mix.soundIDs.compactMap { catalog.sound(id: $0)?.symbol }, isFavorite: mix.isFavorite)
        }
        let all = library.all
        let ordered = all.filter(\.isFavorite) + all.filter { !$0.isFavorite }
        return WidgetSnapshot(lastMix: library.lastMix.map(summary), mixes: ordered.map(summary),
                              isPlaying: player.isPlaying, playingMixID: player.activeMix?.id)
    }

    private func observeWidgetSnapshot() {
        let snapshot = withObservationTracking {
            widgetSnapshot()
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeWidgetSnapshot() }
        }
        guard snapshot != WidgetSnapshot.load(from: widgetDefaults) else { return }
        snapshot.save(to: widgetDefaults)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetSnapshot.widgetKind)
    }

    func openStore(at packID: String? = nil) {
        storeFocus = StoreFocus(packID: packID)
    }

    /// After a refund or a revoked Family Sharing purchase, sounds that became locked stop.
    private func observeEntitlements() {
        let unlocked = withObservationTracking {
            store.unlockedPacks
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeEntitlements() }
        }
        for id in player.mixer.soundIDs where catalog.isLocked(id, unlockedPacks: unlocked) {
            player.remove(id)
        }
    }

    // MARK: - Mixes

    func isLocked(_ soundID: String) -> Bool {
        catalog.isLocked(soundID, unlockedPacks: unlockedPacks)
    }

    func play(_ mix: Mix) async {
        await player.play(mix) { [catalog, unlockedPacks] id in
            guard !catalog.isLocked(id, unlockedPacks: unlockedPacks) else { return nil }
            return catalog.sound(id: id)?.source
        }
    }

    @discardableResult
    func saveCurrentMix(named name: String) -> Mix? {
        let mix = library.save(name: name, from: player.mixer)
        if mix != nil { persist() }
        return mix
    }

    func rename(_ mix: Mix, to name: String) {
        if library.rename(mix.id, to: name) { persist() }
    }

    func delete(_ mix: Mix) {
        if library.delete(mix.id) { persist() }
    }

    func toggleFavorite(_ mix: Mix) {
        library.toggleFavorite(mix.id)
        persist()
    }

    /// Saves after a short pause, so dragging a slider does not write on every step.
    private func persist(after delay: Duration = .zero) {
        saveTask?.cancel()
        let snapshot = library
        saveTask = Task { [mixStore, log] in
            if delay > .zero {
                try? await Task.sleep(for: delay)
                guard !Task.isCancelled else { return }
            }
            do { try mixStore.save(snapshot) } catch {
                log.error("Could not save mixes: \(error.localizedDescription)")
            }
        }
    }

    /// Keeps `lastMix` (read by the widget) in step with what is playing.
    private func observeLastMix() {
        let current = withObservationTracking {
            (player.mixer, player.activeMix)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeLastMix() }
        }
        let (mixer, active) = current
        guard !mixer.isEmpty else { return }
        let last = Mix(id: active?.id ?? Self.lastMixID, name: active?.name ?? "", nameKey: active?.nameKey,
                       items: mixer.items, masterVolume: mixer.masterVolume, createdAt: .now)
        guard library.lastMix?.items != last.items || library.lastMix?.id != last.id
                || library.lastMix?.masterVolume != last.masterVolume else { return }
        library.lastMix = last
        persist(after: .seconds(1))
    }

    /// Identity of a free-form (unsaved) last mix.
    static let lastMixID = UUID(uuidString: "5EE9B0A1-0000-4000-8000-0000000000FF")!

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
        return .init(title: player.activeMix?.displayName ?? String(localized: "nowplaying.customMix"), soundNames: names,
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
