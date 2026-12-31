import Foundation

enum ReminderEngine {

    /// iOS keeps up to 64 pending notifications per app. These two together leave room
    /// for the one that announces the end of a break.
    static let maxBatchSize = 40
    /// Mornings that still get one reminder after the regular ones run out, because
    /// nothing can schedule more until someone responds or opens iCare.
    static let maxMornings = 22
    /// Reminders in a row that may go unanswered with "quiet when ignored" on.
    static let ignoredLimit = 2

    /// Computes the next valid reminder date after `referenceDate`, respecting
    /// active hours and weekday settings. Returns nil if reminders are disabled
    /// or no valid slot exists within 7 days.
    static func nextReminderDate(
        after referenceDate: Date = Date(),
        settings: ReminderSettings
    ) -> Date? {
        upcomingReminderDates(after: referenceDate, settings: settings, limit: 1).first
    }

    /// Computes up to `limit` upcoming reminder dates, for batch scheduling. Looks up to
    /// 7 days past `referenceDate`, or past `now` when that is later.
    static func upcomingReminderDates(
        after referenceDate: Date = Date(),
        now: Date = .distantPast,
        settings: ReminderSettings,
        limit: Int = maxBatchSize
    ) -> [Date] {
        guard settings.remindersEnabled, limit > 0 else { return [] }

        let calendar = Calendar.current
        let interval = TimeInterval(settings.reminderIntervalMinutes * 60)
        let searchLimit = calendar.date(byAdding: .day, value: 7, to: max(referenceDate, now))!

        var results: [Date] = []
        var candidate = referenceDate.addingTimeInterval(interval)

        while candidate < searchLimit, results.count < limit {
            if settings.weekdaysOnly {
                let weekday = calendar.component(.weekday, from: candidate)
                if weekday == 1 || weekday == 7 {
                    candidate = nextActiveStart(after: candidate, settings: settings, calendar: calendar)
                    continue
                }
            }

            if !settings.activeHoursEnabled {
                results.append(candidate)
                candidate = candidate.addingTimeInterval(interval)
                continue
            }

            let minuteOfDay = calendar.component(.hour, from: candidate) * 60
                + calendar.component(.minute, from: candidate)
            let startMinute = settings.activeStartHour * 60 + settings.activeStartMinute
            let endMinute = settings.activeEndHour * 60 + settings.activeEndMinute

            guard endMinute > startMinute else { return results }

            if minuteOfDay >= startMinute && minuteOfDay < endMinute {
                results.append(candidate)
                candidate = candidate.addingTimeInterval(interval)
                continue
            }

            if minuteOfDay < startMinute {
                var comps = calendar.dateComponents([.year, .month, .day], from: candidate)
                comps.hour = settings.activeStartHour
                comps.minute = settings.activeStartMinute
                comps.second = 0
                if let adjusted = calendar.date(from: comps) {
                    candidate = adjusted
                    continue
                }
            }

            candidate = nextActiveStart(after: candidate, settings: settings, calendar: calendar)
        }

        return results
    }

    /// The reminders still to deliver after `now`, in the series that starts at `first`.
    /// With "quiet when ignored" on, each run of reminders stops after `ignoredLimit`; a run
    /// ends at a gap such as the night, so the next active day starts again by itself.
    /// After the regular reminders, one each morning follows for `maxMornings` days.
    static func deliveredReminderDates(
        from first: Date,
        after now: Date = .distantPast,
        settings: ReminderSettings
    ) -> [Date] {
        // The whole range, since the ones before `now` are left out, and most in quiet mode.
        let all = [first] + upcomingReminderDates(after: first, now: now, settings: settings, limit: .max)
        let gap = TimeInterval(settings.reminderIntervalMinutes * 60) * 1.5
        var result: [Date] = []
        var previous: Date?
        var countInRun = 0
        for date in all {
            if let previous, date.timeIntervalSince(previous) > gap { countInRun = 0 }
            previous = date
            countInRun += 1
            if date > now, !settings.quietWhenIgnored || countInRun <= ignoredLimit { result.append(date) }
        }
        result = Array(result.prefix(maxBatchSize))

        // Without active hours there is no new day to start: quiet means until iCare is opened.
        guard let last = result.last, settings.activeHoursEnabled || !settings.quietWhenIgnored else { return result }
        return result + mornings(after: last, settings: settings)
    }

    /// Whether reminders have gone quiet at `date`, after the one due at `due` and the
    /// next were ignored, and the regular schedule would still be reminding.
    static func isQuiet(at date: Date, due: Date, settings: ReminderSettings) -> Bool {
        guard settings.quietWhenIgnored, due <= date else { return false }
        let delivered = deliveredReminderDates(from: due, settings: settings)
        guard delivered.filter({ $0 <= date }).count >= ignoredLimit else { return false }
        let regular = upcomingReminderDates(after: due, settings: settings, limit: .max)
        guard let next = regular.first(where: { $0 > date }) else { return true }
        return !delivered.contains(next)
    }

    /// Convenience: computes the snooze target (half the normal interval, clamped
    /// to 5-minute minimum).
    static func snoozeDate(settings: ReminderSettings) -> Date {
        let snoozeMinutes = max(5, settings.reminderIntervalMinutes / 2)
        return Date().addingTimeInterval(TimeInterval(snoozeMinutes * 60))
    }

    // MARK: - Private

    /// The start of each of the next `maxMornings` active days after `date`.
    private static func mornings(after date: Date, settings: ReminderSettings) -> [Date] {
        let calendar = Calendar.current
        var result: [Date] = []
        var morning = date
        while result.count < maxMornings {
            morning = nextActiveStart(after: morning, settings: settings, calendar: calendar)
            let weekday = calendar.component(.weekday, from: morning)
            if !settings.weekdaysOnly || (weekday != 1 && weekday != 7) { result.append(morning) }
        }
        return result
    }

    private static func nextActiveStart(
        after date: Date,
        settings: ReminderSettings,
        calendar: Calendar
    ) -> Date {
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) else {
            return date.addingTimeInterval(86400)
        }
        var comps = calendar.dateComponents([.year, .month, .day], from: nextDay)
        comps.hour = settings.activeStartHour
        comps.minute = settings.activeStartMinute
        comps.second = 0
        return calendar.date(from: comps) ?? date.addingTimeInterval(86400)
    }
}
