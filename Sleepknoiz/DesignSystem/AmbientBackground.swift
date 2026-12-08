import SwiftUI

/// A slow, cool glow behind the content: moonlight drifting in a dark room.
///
/// It redraws at most 20 times a second, and stops completely when the app is not active
/// or when Reduce Motion is on (it then shows a still frame).
struct AmbientBackground: View {
    var intensity: Double = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion || scenePhase != .active)) { context in
            let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                    Gradient(colors: [Graphite.backgroundTop, Graphite.background]),
                    startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
                let glows: [(x: Double, y: Double, r: Double, speed: Double, color: Color, alpha: Double)] = [
                    (0.15, 0.05, 0.75, 0.031, Graphite.glow, 0.10),
                    (0.95, 0.35, 0.60, 0.023, Graphite.glow, 0.05),
                    (0.40, 1.00, 0.85, 0.017, Graphite.glow, 0.06),
                ]
                for glow in glows {
                    let dx = sin(t * glow.speed * 2 * .pi) * 0.06
                    let dy = cos(t * glow.speed * 1.3 * .pi) * 0.04
                    let center = CGPoint(x: (glow.x + dx) * size.width, y: (glow.y + dy) * size.height)
                    let radius = glow.r * max(size.width, size.height) * 0.6
                    canvas.fill(
                        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                               width: radius * 2, height: radius * 2)),
                        with: .radialGradient(
                            Gradient(colors: [glow.color.opacity(glow.alpha * intensity), .clear]),
                            center: center, startRadius: 0, endRadius: radius))
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
