import SwiftUI

@main
struct SleepknoizApp: App {
    @State private var model = AppModel()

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
