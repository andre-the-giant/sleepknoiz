import SwiftUI

/// Ember palette (PLAN §11, direction A). Shared by the app and the widget.
/// The full design system (typography, spacing, motion) lives in the app's DesignSystem folder.
enum Ember {
    static let background = Color(hex: 0x0E0B09)
    static let backgroundTop = Color(hex: 0x1A1410)
    static let surface = Color(hex: 0x1F1813)
    static let border = Color(red: 1, green: 220 / 255, blue: 180 / 255).opacity(0.08)
    static let accent = Color(hex: 0xE8A25C)
    static let glow = Color(hex: 0xF2C38B)
    static let textPrimary = Color(hex: 0xF4ECE4)
    static let textSecondary = Color(hex: 0xB8A99A)

    static var backgroundGradient: LinearGradient {
        LinearGradient(colors: [backgroundTop, background], startPoint: .top, endPoint: .bottom)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
