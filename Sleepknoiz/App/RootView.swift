import SwiftUI

/// Temporary root screen until the sound grid lands (step 6).
struct RootView: View {
    var body: some View {
        ZStack {
            Ember.backgroundGradient.ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(Ember.accent)
                Text(AppInfo.displayName)
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .foregroundStyle(Ember.textPrimary)
                Text("root.placeholder.subtitle")
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(Ember.textSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(32)
        }
    }
}

#Preview {
    RootView().preferredColorScheme(.dark)
}
