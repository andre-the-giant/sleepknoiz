import Foundation

/// Values that come from the build configuration (Config/Base.xcconfig).
enum AppInfo {
    /// `APP_DISPLAY_NAME`, read from the bundle so the name lives in one place.
    static var displayName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Sleepknoiz"
    }

    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
}
