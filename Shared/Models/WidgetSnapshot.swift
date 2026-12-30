import Foundation

/// What the iPhone widget needs to draw itself. The app writes it to the App Group
/// whenever its state changes; the widget only reads it.
struct WidgetSnapshot: Codable, Equatable, Sendable {

    enum Status: String, Codable, Sendable {
        case needsSetup
        case active
        case paused
        case blocked
        case inactive
    }

    /// What the widget shows at one moment.
    enum Display: Equatable, Sendable {
        case needsSetup
        case paused
        case blocked
        case inactive
        case onBreak(until: Date)
        case breakDue
        /// Counting down to a reminder in the current run of reminders.
        case countdown(from: Date, to: Date)
        /// The next reminder is after a gap, such as tomorrow morning.
        case resumes(at: Date)
    }

    var status: Status
    /// Reminder times in order. The first can be in the past when that break is still due.
    var reminders: [Date] = []
    var breakEndsAt: Date?
    var intervalMinutes: Int = 20

    private var interval: TimeInterval { TimeInterval(intervalMinutes * 60) }

    func display(at date: Date) -> Display {
        switch status {
        case .needsSetup: return .needsSetup
        case .paused: return .paused
        case .blocked: return .blocked
        case .inactive: return .inactive
        case .active: break
        }

        if let breakEndsAt, date < breakEndsAt { return .onBreak(until: breakEndsAt) }

        let next = reminders.first { $0 > date }
        if let last = reminders.last(where: { $0 <= date }) {
            // An unanswered break stays due, as in the app, but not through the night:
            // once the day's reminders are over, show when they start again.
            guard let next, next.timeIntervalSince(last) > interval * 1.5,
                  date >= last.addingTimeInterval(interval)
            else { return .breakDue }
        }
        guard let next else { return .inactive }
        // Same cut-off the Home screen uses for "Done for today".
        if next.timeIntervalSince(date) > interval * 1.5 { return .resumes(at: next) }
        return .countdown(from: next.addingTimeInterval(-interval), to: next)
    }

    /// The moments, starting at `date`, when `display(at:)` changes.
    func changeDates(from date: Date) -> [Date] {
        var candidates = reminders.flatMap {
            [$0.addingTimeInterval(-interval * 1.5), $0, $0.addingTimeInterval(interval)]
        }
        if let breakEndsAt { candidates.append(breakEndsAt) }

        var result = [date]
        var current = display(at: date)
        for candidate in candidates.sorted() where candidate > date {
            let next = display(at: candidate)
            if next != current {
                result.append(candidate)
                current = next
            }
        }
        return result
    }
}

// MARK: - Storage

extension WidgetSnapshot {
    static let widgetKind = "iCareNextBreak"

    private static let key = "icare.widget_snapshot"
    private static var defaults: UserDefaults? { UserDefaults(suiteName: "group.com.icare.shared") }

    static func load() -> WidgetSnapshot {
        guard let data = defaults?.data(forKey: key),
              let value = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
        else { return WidgetSnapshot(status: .needsSetup) }
        return value
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        Self.defaults?.set(data, forKey: Self.key)
    }
}
