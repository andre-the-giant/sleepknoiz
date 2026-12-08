import SwiftUI

/// The app's mark: a white moon and stars on a graphite gradient.
/// The same drawing is the app icon (`scripts/make-app-icon.sh` renders it at 1024 px),
/// the About screen's logo and the lock-screen artwork, so the three always match.
/// Its colors are fixed: an icon looks the same in light and dark mode.
struct AppMark: View {
    /// Corner rounding; 0 for the icon itself (iOS applies its own mask).
    var cornerRadius: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                LinearGradient(colors: [Color(hex: 0x2E333B), Color(hex: 0x0B0C0E)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [.white.opacity(0.14), .clear], center: .center,
                               startRadius: 0, endRadius: side * 0.42)
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: side * 0.50, weight: .light))
                    .foregroundStyle(.white)
            }
            .frame(width: side, height: side)
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
