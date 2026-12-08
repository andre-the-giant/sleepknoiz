import Foundation
import Observation

/// Composition root: builds the services and the models, and wires them together by hand.
@MainActor
@Observable
final class AppModel {
    let player: PlayerModel

    init() {
        let session = AudioSessionController()
        let engine = AVAudioEngineService(session: session) { fileName in
            Bundle.main.url(forResource: fileName, withExtension: nil)
                ?? Bundle.main.url(forResource: fileName, withExtension: nil, subdirectory: "Sounds")
        }
        player = PlayerModel(engine: engine)
    }
}
