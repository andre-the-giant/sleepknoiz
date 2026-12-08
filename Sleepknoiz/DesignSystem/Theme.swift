import SwiftUI

/// Design tokens for the Ember direction (PLAN §11, design-system/sleepknoiz/MASTER.md).
/// Colors come from `Ember` (Shared, also used by the widget). Views use these tokens,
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

    enum Radius {
        static let tile: CGFloat = 22
        static let card: CGFloat = 18
        static let bar: CGFloat = 26
    }

    /// Extra colors on top of `Ember`. Tertiary is ≥ 4.1:1: hints and counts only.
    static let textTertiary = Color(light: 0x7D6A5A, dark: 0x8A7B6E)
    static let surfaceRaised = Color(light: 0xEFE4D8, dark: 0x2A2019)
    static let hairline = Color(light: 0x5A3C1E, dark: 0xFFDCB4, lightAlpha: 0.14, darkAlpha: 0.10)
}

extension Font {
    /// New York, for display titles.
    static func display(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .semibold)
    }

    /// SF Pro Rounded, for everything else.
    static func ui(_ style: Font.TextStyle = .body, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

/// Motion tokens. UI moves in 150–300 ms with springs; exits are faster than entrances.
enum Motion {
    static let tap = Animation.spring(duration: 0.25, bounce: 0.25)
    static let state = Animation.spring(duration: 0.3, bounce: 0.15)
    static let exit = Animation.spring(duration: 0.2, bounce: 0)
    static let fade = Animation.easeInOut(duration: 0.2)

    /// A spring, or a plain crossfade when Reduce Motion is on.
    static func state(reduceMotion: Bool) -> Animation {
        reduceMotion ? fade : state
    }
}

/// Pressed feedback that scales without moving the layout.
struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.96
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
