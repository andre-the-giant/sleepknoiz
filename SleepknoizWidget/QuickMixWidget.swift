import SwiftUI
import WidgetKit

/// Placeholder widget. Step 13 turns it into the interactive quick-mix widget.
struct QuickMixWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "QuickMixWidget", provider: QuickMixProvider()) { _ in
            QuickMixWidgetView()
                .containerBackground(Ember.backgroundGradient, for: .widget)
        }
        .configurationDisplayName("widget.quickmix.name")
        .description("widget.quickmix.description")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct QuickMixEntry: TimelineEntry {
    let date: Date
}

struct QuickMixProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuickMixEntry { QuickMixEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (QuickMixEntry) -> Void) {
        completion(QuickMixEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuickMixEntry>) -> Void) {
        completion(Timeline(entries: [QuickMixEntry(date: .now)], policy: .never))
    }
}

struct QuickMixWidgetView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "moon.stars.fill")
                .font(.title2)
                .foregroundStyle(Ember.accent)
            Spacer(minLength: 0)
            Text("widget.quickmix.name")
                .font(.system(.headline, design: .serif))
                .foregroundStyle(Ember.textPrimary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
