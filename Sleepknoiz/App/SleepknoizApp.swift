import SwiftUI

@main
struct SleepknoizApp: App {
    @State private var model: AppModel
    @AppStorage(Appearance.storageKey) private var appearance: Appearance = .dark

    init() {
        let model = AppModel.shared
        model.registerIntentHandlers()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        WindowGroup {
            SoundGridView()
                .environment(model)
                .environment(model.player)
                .preferredColorScheme(appearance.colorScheme)
                .tint(Graphite.accent)
                .task { await model.store.load() }
        }
    }
}
