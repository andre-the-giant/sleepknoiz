import SwiftUI

@main
struct SleepknoizApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model.player)
                .preferredColorScheme(.dark)
        }
    }
}
