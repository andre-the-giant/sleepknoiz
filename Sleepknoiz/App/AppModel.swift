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

    init(bundle: Bundle = .main) {
        catalog = Self.loadCatalog(from: bundle)
        let session = AudioSessionController()
        let engine = AVAudioEngineService(session: session) { fileName in
            bundle.url(forResource: fileName, withExtension: nil)
                ?? bundle.url(forResource: fileName, withExtension: nil, subdirectory: "Sounds")
        }
        player = PlayerModel(engine: engine)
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
