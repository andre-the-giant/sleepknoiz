import SleepknoizCore
import SwiftUI
import Testing
import UIKit
@testable import Sleepknoiz

/// WCAG contrast of the Graphite palette, in the dark and the light appearance.
@MainActor
struct PaletteContrastTests {
    private func luminance(_ color: Color, _ style: UIUserInterfaceStyle) -> Double {
        let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        resolved.getRed(&r, green: &g, blue: &b, alpha: &a)
        func channel(_ c: CGFloat) -> Double {
            let c = Double(c)
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
    }

    private func contrast(_ a: Color, _ b: Color, _ style: UIUserInterfaceStyle) -> Double {
        let la = luminance(a, style), lb = luminance(b, style)
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    @Test(arguments: [UIUserInterfaceStyle.dark, .light])
    func textIsReadable(style: UIUserInterfaceStyle) {
        for surface in [Graphite.background, Graphite.surface, Theme.surfaceRaised] {
            #expect(contrast(Graphite.textPrimary, surface, style) >= 4.5)
            #expect(contrast(Graphite.textSecondary, surface, style) >= 4.5)
            #expect(contrast(Graphite.accent, surface, style) >= 4.5)
            #expect(contrast(Theme.textTertiary, surface, style) >= 3)
        }
        #expect(contrast(Graphite.background, Graphite.accent, style) >= 4.5, "button text on the accent")
    }

    @Test func appearanceMapsToAColorScheme() {
        #expect(Appearance.dark.colorScheme == .dark)
        #expect(Appearance.system.colorScheme == nil)
    }

    @Test func creditsAreBundled() throws {
        let url = try #require(Bundle.main.url(forResource: "SOUND_LICENSES", withExtension: "md"))
        let table = LicenseTable(markdown: try String(contentsOf: url, encoding: .utf8))
        #expect(table.entries.count == 30)
    }
}
