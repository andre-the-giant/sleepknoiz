import SwiftUI

/// The screen background: one quiet graphite tone shift from top to bottom. Nothing moves.
struct AmbientBackground: View {
    var body: some View {
        Graphite.backgroundGradient
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
