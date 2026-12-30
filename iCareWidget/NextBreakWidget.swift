import SwiftUI
import WidgetKit

@main
struct ICareWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextBreakWidget()
    }
}

struct NextBreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetSnapshot.widgetKind, provider: NextBreakProvider()) { entry in
            NextBreakWidgetView(entry: entry)
                .containerBackground(ICareColors.surface, for: .widget)
        }
        .configurationDisplayName("Next Break")
        .description("See the time until your next eye break, and start one.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryCircular, .accessoryRectangular, .accessoryInline,
        ])
    }
}

// MARK: - Timeline

struct NextBreakEntry: TimelineEntry {
    let date: Date
    let display: WidgetSnapshot.Display
}

struct NextBreakProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextBreakEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (NextBreakEntry) -> Void) {
        let now = Date()
        completion(context.isPreview
            ? .sample
            : NextBreakEntry(date: now, display: WidgetSnapshot.load().display(at: now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextBreakEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let entries = snapshot.changeDates(from: Date()).map {
            NextBreakEntry(date: $0, display: snapshot.display(at: $0))
        }
        // The app reloads the widget whenever its schedule changes.
        completion(Timeline(entries: entries, policy: .never))
    }
}

extension NextBreakEntry {
    /// Shown in the widget gallery.
    static var sample: NextBreakEntry {
        let now = Date()
        return NextBreakEntry(
            date: now,
            display: .countdown(from: now.addingTimeInterval(-8 * 60), to: now.addingTimeInterval(12 * 60))
        )
    }
}
