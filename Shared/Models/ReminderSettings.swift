import Foundation

struct ReminderSettings: Codable, Equatable, Sendable {
    var reminderIntervalMinutes: Int = 20
    var breakDurationSeconds: Int = 20
    var hapticsEnabled: Bool = true
    var soundEnabled: Bool = false
    var weekdaysOnly: Bool = false
    var activeHoursEnabled: Bool = true
    var activeStartHour: Int = 9
    var activeStartMinute: Int = 0
    var activeEndHour: Int = 17
    var activeEndMinute: Int = 0
    var remindersEnabled: Bool = false
    /// Go quiet after a few ignored reminders. iOS doesn't tell apps when the phone is
    /// locked or put down, so unanswered reminders are the sign that nobody is there.
    var quietWhenIgnored: Bool = false
}

extension ReminderSettings {
    /// Settings saved by an older version, or synced from one, lack the newer keys.
    /// Without this they would fail to decode and be reset to the defaults.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        reminderIntervalMinutes = try values.decode(Int.self, forKey: .reminderIntervalMinutes)
        breakDurationSeconds = try values.decode(Int.self, forKey: .breakDurationSeconds)
        hapticsEnabled = try values.decode(Bool.self, forKey: .hapticsEnabled)
        soundEnabled = try values.decode(Bool.self, forKey: .soundEnabled)
        weekdaysOnly = try values.decode(Bool.self, forKey: .weekdaysOnly)
        activeHoursEnabled = try values.decode(Bool.self, forKey: .activeHoursEnabled)
        activeStartHour = try values.decode(Int.self, forKey: .activeStartHour)
        activeStartMinute = try values.decode(Int.self, forKey: .activeStartMinute)
        activeEndHour = try values.decode(Int.self, forKey: .activeEndHour)
        activeEndMinute = try values.decode(Int.self, forKey: .activeEndMinute)
        remindersEnabled = try values.decode(Bool.self, forKey: .remindersEnabled)
        quietWhenIgnored = try values.decodeIfPresent(Bool.self, forKey: .quietWhenIgnored) ?? false
    }
}
