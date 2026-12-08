import SwiftUI

/// Design tokens for the Graphite direction (PLAN §11, design-system/sleepknoiz/MASTER.md).
/// Colors come from `Graphite` (Shared, also used by the widget). Views use these tokens,
/// never raw numbers.
enum Theme {
    /// 4-point rhythm.
    enum Space {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 28
        static let xxl: CGFloat = 40
    }

    /// Controls 10, tiles and cards 16, the floating bar 20. Inner = outer − padding.
    enum Radius {
        static let control: CGFloat = 10
        static let tile: CGFloat = 16
        static let card: CGFloat = 16
        static let bar: CGFloat = 20
    }

    /// Extra colors on top of `Graphite`. Tertiary is ≥ 4.1:1: hints and counts only.
    static let textTertiary = Color(light: 0x6B7280, dark: 0x7E8590)
    static let surfaceRaised = Color(light: 0xE8EBF0, dark: 0x24272C)
    static let hairline = Color(light: 0x1E293B, dark: 0xE2E8F0, lightAlpha: 0.14, darkAlpha: 0.10)
}

extension Font {
    /// New York, regular, for the few screen and section titles.
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .regular)
    }

    /// SF Pro, for everything else. Weights 400 and 500 only: hierarchy comes from size and color.
    static func ui(_ style: Font.TextStyle = .body, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .default, weight: weight)
    }
}

/// Motion tokens: one ease-out curve, no bounce. Short for feedback, longer for things that enter.
enum Motion {
    private static func curve(_ duration: Double) -> Animation {
        .timingCurve(0.22, 1, 0.36, 1, duration: duration)
    }

    static let tap = curve(0.15)
    static let state = curve(0.3)
    static let exit = curve(0.2)
    static let fade = Animation.easeOut(duration: 0.2)

    /// The ease-out curve, or a plain crossfade when Reduce Motion is on.
    static func state(reduceMotion: Bool) -> Animation {
        reduceMotion ? fade : state
    }
}

/// Pressed feedback that scales without moving the layout.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? Motion.fade : Motion.tap, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}
