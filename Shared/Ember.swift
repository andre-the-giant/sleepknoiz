import SwiftUI
import UIKit

/// Ember palette (PLAN §11, direction A). Shared by the app and the widget.
/// Every color has a dark value (the default look) and a light value for the
/// "System" appearance. Contrast is checked in `PaletteContrastTests`.
enum Ember {
    static let background = Color(light: 0xF6EFE7, dark: 0x0E0B09)
    static let backgroundTop = Color(light: 0xFBF6F0, dark: 0x1A1410)
    static let surface = Color(light: 0xFFFBF7, dark: 0x1F1813)
    static let border = Color(light: 0x5A3C1E, dark: 0xFFDCB4, lightAlpha: 0.12, darkAlpha: 0.08)
    static let accent = Color(light: 0x9A5212, dark: 0xE8A25C)
    static let glow = Color(light: 0xE8A25C, dark: 0xF2C38B)
    static let textPrimary = Color(light: 0x2B2018, dark: 0xF4ECE4)
    static let textSecondary = Color(light: 0x5E4D3F, dark: 0xB8A99A)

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
