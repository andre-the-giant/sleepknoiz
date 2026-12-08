import Foundation
import SleepknoizCore

/// Storage shared between the app and the widget through the App Group container.
enum AppGroup {
    static var defaults: UserDefaults {
        UserDefaults(suiteName: SleepknoizCore.appGroupID) ?? .standard
    }

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SleepknoizCore.appGroupID)
    }
}
