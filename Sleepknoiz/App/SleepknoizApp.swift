import SwiftUI

@main
struct SleepknoizApp: App {
    @State private var model: AppModel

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
                .preferredColorScheme(.dark)
                .tint(Ember.accent)
                .task { await model.store.load() }
        }
    }
}
