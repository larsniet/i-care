// Date-logic checks the simulator can't exercise (it can't change its clock or time zone).
// Run with Checks/run.sh, which compiles this against the real sources in several time zones.

import Foundation

var failures = 0

func check(_ condition: Bool, _ message: String) {
    if !condition {
        failures += 1
        print("FAIL [\(TimeZone.current.identifier)] \(message)")
    }
}

let calendar = Calendar.current

/// A local wall-clock time on a fixed date: Friday 2026-10-23 unless a day is given.
func at(_ hour: Int, _ minute: Int, day: Int = 23, month: Int = 10) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

func parts(_ date: Date) -> (day: Int, hour: Int, minute: Int) {
    let c = calendar.dateComponents([.day, .hour, .minute], from: date)
    return (c.day!, c.hour!, c.minute!)
}

var settings = ReminderSettings()
settings.remindersEnabled = true // 20 min interval, active 09:00–17:00 by default

// Inside active hours: one interval later.
check(parts(ReminderEngine.nextReminderDate(after: at(10, 0), settings: settings)!) == (23, 10, 20),
      "10:00 should remind at 10:20")

// Before the window opens: at the start of the window.
check(parts(ReminderEngine.nextReminderDate(after: at(7, 0), settings: settings)!) == (23, 9, 0),
      "07:00 should remind at 09:00 the same day")

// After the window closes: next day's start.
check(parts(ReminderEngine.nextReminderDate(after: at(16, 50), settings: settings)!) == (24, 9, 0),
      "16:50 on Friday should remind at 09:00 Saturday")

// Weekdays only: Friday evening skips to Monday.
var weekdays = settings
weekdays.weekdaysOnly = true
check(parts(ReminderEngine.nextReminderDate(after: at(16, 50), settings: weekdays)!) == (26, 9, 0),
      "Friday 16:50 with weekdays only should remind Monday 09:00")
check(parts(ReminderEngine.nextReminderDate(after: at(12, 0, day: 24), settings: weekdays)!) == (26, 9, 0),
      "Saturday noon with weekdays only should remind Monday 09:00")

// Active hours off: crosses midnight normally.
var anytime = settings
anytime.activeHoursEnabled = false
check(parts(ReminderEngine.nextReminderDate(after: at(23, 50), settings: anytime)!) == (24, 0, 10),
      "23:50 with active hours off should remind at 00:10")

// Reminders are always a whole interval apart in real time, even across a DST change
// (29 March 2026 in Europe, 8 March 2026 in the US).
for (day, month) in [(29, 3), (8, 3), (25, 10), (1, 11)] {
    let start = at(0, 30, day: day, month: month)
    let dates = ReminderEngine.upcomingReminderDates(after: start, settings: anytime, limit: 12)
    let gaps = zip(dates, dates.dropFirst()).map { $1.timeIntervalSince($0) }
    check(gaps.allSatisfy { $0 == 20 * 60 }, "reminders on \(day)/\(month) should stay 20 min apart")
}

// The batch respects the limit and never schedules outside active hours.
let batch = ReminderEngine.upcomingReminderDates(after: at(8, 0), settings: settings, limit: 50)
check(batch.count == 50, "should schedule a full batch of 50")
check(batch.allSatisfy { (9..<17).contains(calendar.component(.hour, from: $0)) },
      "every scheduled reminder should fall inside 09:00–17:00")

// Disabled reminders schedule nothing.
check(ReminderEngine.upcomingReminderDates(after: at(10, 0), settings: ReminderSettings()).isEmpty,
      "disabled reminders should schedule nothing")

// Widget: counts down, stays due while unanswered, and moves on after the day's last reminder.
let widgetTimes = ReminderEngine.upcomingReminderDates(after: at(16, 10), settings: settings, limit: 4)
let widget = WidgetSnapshot(status: .active, reminders: widgetTimes) // 16:30, 16:50, Sat 09:00, 09:20
check(widget.display(at: at(16, 15)) == .countdown(from: at(16, 10), to: at(16, 30)), "widget should count down to 16:30")
check(widget.display(at: at(16, 30)) == .breakDue, "widget should be due at 16:30")
check(widget.display(at: at(16, 55)) == .breakDue, "widget should still be due at 16:55")
check(widget.display(at: at(17, 10)) == .resumes(at: at(9, 0, day: 24)), "widget should show tomorrow once the day is over")
check(widget.display(at: at(8, 45, day: 24)) == .countdown(from: at(8, 40, day: 24), to: at(9, 0, day: 24)),
      "widget should count down again before the first reminder")
check(widget.changeDates(from: at(16, 15)) ==
      [at(16, 15), at(16, 30), at(17, 10), at(8, 30, day: 24), at(9, 0, day: 24)],
      "widget timeline should hold exactly the moments it changes")

let widgetBreak = WidgetSnapshot(status: .active, reminders: [at(10, 21)], breakEndsAt: at(10, 1))
check(widgetBreak.display(at: at(10, 0)) == .onBreak(until: at(10, 1)), "widget should show the running break")
check(widgetBreak.display(at: at(10, 1)) == .countdown(from: at(10, 1), to: at(10, 21)),
      "widget should count down again when the break ends")
check(WidgetSnapshot(status: .paused, reminders: widgetTimes).display(at: at(16, 15)) == .paused,
      "a paused widget should not count down")

// Quiet when ignored: two reminders per run, then silence until the next active day.
var quiet = settings
quiet.quietWhenIgnored = true
let quietDates = ReminderEngine.deliveredReminderDates(from: at(10, 0), settings: quiet)
check(Array(quietDates.prefix(4)) == [at(10, 0), at(10, 20), at(9, 0, day: 24), at(9, 20, day: 24)],
      "quiet mode should deliver two reminders, then two the next morning")
check(!ReminderEngine.isQuiet(at: at(10, 10), due: at(10, 0), settings: quiet), "one ignored reminder is not quiet yet")
check(ReminderEngine.isQuiet(at: at(10, 30), due: at(10, 0), settings: quiet), "two ignored reminders should go quiet")
check(!ReminderEngine.isQuiet(at: at(20, 0), due: at(16, 20), settings: quiet), "an ordinary evening is not quiet mode")
check(!ReminderEngine.isQuiet(at: at(10, 30), due: at(10, 0), settings: settings), "never quiet with the setting off")
var quietAnytime = quiet
quietAnytime.activeHoursEnabled = false
check(ReminderEngine.deliveredReminderDates(from: at(10, 0), settings: quietAnytime) == [at(10, 0), at(10, 20)],
      "without active hours, quiet mode should stop until iCare is opened")

// Ignored for days: after the regular reminders, one each morning keeps coming.
/// Whether each day from `first` to `last` (October) has a reminder, and its time is right.
func mornings(_ dates: [Date], _ first: Int, _ last: Int) -> Bool {
    (first...last).allSatisfy { dates.contains(at(9, 0, day: $0)) }
}
let ignored = ReminderEngine.deliveredReminderDates(from: at(16, 40, day: 2), settings: settings) // a Friday
check(mornings(ignored, 3, 22), "ignoring every reminder should still leave one each morning for weeks")
check(ignored.filter { calendar.isDate($0, inSameDayAs: at(0, 0, day: 3)) }.count == 24, "the next day should have all its reminders")
check(ignored.filter { calendar.isDate($0, inSameDayAs: at(0, 0, day: 12)) }.count == 1, "a later day should have only one")
check(ignored == Array(Set(ignored)).sorted(), "reminders should be in order, without doubles")
check(ignored.count <= 63, "iOS keeps 64 pending notifications, one of which announces the end of a break")
let ignoredWeekdays = ReminderEngine.deliveredReminderDates(from: at(16, 40, day: 2), settings: weekdays)
check(mornings(ignoredWeekdays, 5, 9) && mornings(ignoredWeekdays, 19, 23), "weekdays only should keep coming back on weekdays")
check(ignoredWeekdays.allSatisfy { !calendar.isDateInWeekend($0) }, "weekdays only should stay quiet in the weekend")
check(mornings(ReminderEngine.deliveredReminderDates(from: at(22, 0, day: 2), settings: anytime), 3, 20),
      "without active hours, reminders should come back each morning too")
check(mornings(ReminderEngine.deliveredReminderDates(from: at(16, 40, day: 2), settings: quiet), 3, 22),
      "quiet mode should come back each morning for weeks")

// Opening iCare after days away plans ahead from now, not from the break that was missed.
for (days, mode) in [(3, settings), (12, settings), (12, anytime), (12, weekdays)] {
    let now = at(10, 5, day: 2 + days)
    guard !(mode.weekdaysOnly && calendar.isDateInWeekend(now)) else { continue }
    let dates = ReminderEngine.deliveredReminderDates(from: at(16, 40, day: 2), after: now, settings: mode)
    check(dates.first.map { $0 > now && $0 <= now.addingTimeInterval(20 * 60) } ?? false,
          "after \(days) days away, the next reminder should be within 20 minutes")
    check(dates.filter { $0 < now.addingTimeInterval(4 * 3600) }.count == 12, "after \(days) days away, all reminders should be back")
}

// Settings saved before a key existed must survive the update.
var saved = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(quiet)) as! [String: Any]
saved["quietWhenIgnored"] = nil
saved["reminderIntervalMinutes"] = 45
let migrated = try? JSONDecoder().decode(ReminderSettings.self, from: JSONSerialization.data(withJSONObject: saved))
check(migrated?.reminderIntervalMinutes == 45 && migrated?.quietWhenIgnored == false, "older saved settings should be kept")
check((try? JSONDecoder().decode(ReminderSettings.self, from: JSONEncoder().encode(quiet))) == quiet,
      "settings should survive saving and loading")

// New day: yesterday's summary and records stop counting.
let yesterday = calendar.date(byAdding: .day, value: -1, to: Date())!
check(!DailySummary(date: calendar.startOfDay(for: yesterday)).isToday, "yesterday's summary should not be today")
check(DailySummary().isToday, "a fresh summary should be today")

let domain = ProcessInfo.processInfo.processName
UserDefaults.standard.removePersistentDomain(forName: domain)
let summary = CompletionTracker.mergeTodayRecords([
    BreakRecord(id: "old", startedAt: yesterday, completedAt: yesterday),
    BreakRecord(id: "new", startedAt: Date(), completedAt: Date()),
])
check(summary.completedBreakCount == 1, "only today's break should count, got \(summary.completedBreakCount)")
check(CompletionTracker.loadTodayRecords().map(\.id) == ["new"], "today's records should exclude yesterday")
UserDefaults.standard.removePersistentDomain(forName: domain)

// Rating: only after enough finished breaks, right after one, and once per version.
var rated = DailySummary()
func take(_ count: Int, _ type: BreakCompletionType = .completed, from start: Int = 0) {
    for i in start..<(start + count) {
        CompletionTracker.recordBreak(id: "rating-\(i)", startedAt: Date(), type: type, device: .iphone, into: &rated)
    }
}
take(CompletionTracker.breaksBeforeRating - 1)
check(!CompletionTracker.shouldAskForRating(version: "1"), "one break too few should not ask for a rating")
take(1, .skipped, from: 100)
check(!CompletionTracker.shouldAskForRating(version: "1"), "skipped breaks should not count towards a rating")
take(1, from: 200)
check(CompletionTracker.shouldAskForRating(version: "1"), "enough finished breaks should ask for a rating")
take(1, .skipped, from: 300)
check(!CompletionTracker.shouldAskForRating(version: "1"), "a skipped break should not ask for a rating")
take(1, from: 400)
CompletionTracker.markAskedForRating(version: "1")
check(!CompletionTracker.shouldAskForRating(version: "1"), "should ask only once per version")
check(CompletionTracker.shouldAskForRating(version: "2"), "a new version may ask again")
UserDefaults.standard.removePersistentDomain(forName: domain)

if failures == 0 {
    print("ok [\(TimeZone.current.identifier)]")
} else {
    exit(1)
}
