import SwiftUI
import UIKit

/// Graphite palette: cool, blue-tinted neutrals. Shared by the app and the widget.
/// Every color has a dark value (the default look) and a light value for the
/// "System" appearance. The accent is white in dark mode and deep slate in light mode.
/// Contrast is checked in `PaletteContrastTests`.
enum Graphite {
    static let background = Color(light: 0xF2F4F7, dark: 0x0B0C0E)
    static let backgroundTop = Color(light: 0xF9FAFB, dark: 0x16181C)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1A1C20)
    static let border = Color(light: 0x1E293B, dark: 0xE2E8F0, lightAlpha: 0.12, darkAlpha: 0.08)
    static let accent = Color(light: 0x334155, dark: 0xFFFFFF)
    static let glow = Color(light: 0x475569, dark: 0xCBD5E1)
    static let textPrimary = Color(light: 0x111418, dark: 0xF2F4F7)
    static let textSecondary = Color(light: 0x4B5563, dark: 0xA1A8B3)

    static var backgroundGradient: LinearGradient {
        LinearGradient(colors: [backgroundTop, background], startPoint: .top, endPoint: .bottom)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }

    /// A color that follows the light / dark appearance.
    init(light: UInt32, dark: UInt32, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: dark, alpha: darkAlpha)
                : UIColor(hex: light, alpha: lightAlpha)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: alpha)
    }
}
