import Foundation
import SleepknoizCore

extension Mix {
    /// Built-ins follow the app language; the user's mixes keep their name.
    /// A free-form last mix (no name) is "Custom mix".
    var displayName: String {
        if let nameKey { return String(localized: String.LocalizationValue(nameKey)) }
        return name.isEmpty ? String(localized: "nowplaying.customMix") : name
    }
}
