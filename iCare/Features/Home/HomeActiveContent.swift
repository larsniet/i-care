import SwiftUI

struct HomeActiveRing: View {
    @EnvironmentObject private var appState: AppState
    let ringSize: CGFloat
    let ringWidth: CGFloat

    private var isOutsideActiveHours: Bool {
        guard let next = appState.runtimeState.nextReminderAt else { return false }
        let remaining = next.timeIntervalSinceNow
        let intervalSeconds = Double(appState.effectiveIntervalMinutes * 60)
        return remaining > intervalSeconds * 1.5
    }

    var body: some View {
        if isOutsideActiveHours {
            doneForTodayRing
        } else {
            countdownRing
        }
    }

    private var countdownRing: some View {
        TimelineView(.periodic(from: .distantPast, by: 1)) { context in
            let remaining = secondsRemaining(at: context.date)
            let progress = intervalProgress(at: context.date)

            ZStack {
                ProgressRing(
                    progress: progress,
                    size: ringSize,
                    trackWidth: ringWidth,
                    fillWidth: ringWidth,
                    trackColor: ICareColors.ringTrack,
                    fillColor: ICareColors.brand
                )

                VStack(spacing: ICareSpacing.sm) {
                    Text(statusLabel)
                        .scaledFont(size: 11, weight: .semibold)
                        .foregroundStyle(ICareColors.textTertiary)
                        .tracking(ICareTypography.letterSpacing(1.5))

                    Text(countdownString(seconds: remaining))
                        .font(.system(size: 52, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(ICareColors.textPrimary)

                    Text(nextBreakLabel(at: context.date))
                        .scaledFont(size: 15, weight: .regular)
                        .foregroundStyle(ICareColors.textSecondary)
                }
                .insideRing(ringSize)
            }
        }
    }

    private var doneForTodayRing: some View {
        ZStack {
            ProgressRing(
                progress: 1.0,
                size: ringSize,
                trackWidth: ringWidth,
                fillWidth: ringWidth,
                trackColor: ICareColors.ringTrack,
                fillColor: ICareColors.brand
            )

            VStack(spacing: ICareSpacing.sm) {
                Text("DONE FOR TODAY")
                    .scaledFont(size: 11, weight: .semibold)
                    .foregroundStyle(ICareColors.brand)
                    .tracking(ICareTypography.letterSpacing(1.5))

                Image(systemName: "checkmark")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(ICareColors.brand)

                Text(resumesLabel)
                    .scaledFont(size: 15, weight: .regular)
                    .foregroundStyle(ICareColors.textSecondary)
            }
            .insideRing(ringSize)
        }
    }

    // MARK: - Labels

    private var statusLabel: String {
        if appState.isAwaitingBreakStart {
            return String(localized: "BREAK DUE")
        }
        return appState.focusFilterState.overrideActive
            ? String(localized: "FOCUS MODE ACTIVE") : String(localized: "REMINDERS ACTIVE")
    }

    private var resumesLabel: String {
        guard let next = appState.runtimeState.nextReminderAt else { return "" }
        if Calendar.current.isDateInTomorrow(next) {
            let time = next.formatted(date: .omitted, time: .shortened)
            return String(localized: "Resumes tomorrow at \(time)", comment: "A time")
        }
        let day = next.formatted(.dateTime.weekday(.wide).hour().minute())
        return String(localized: "Resumes \(day)", comment: "A weekday and time")
    }

    // MARK: - Time Helpers

    private func countdownString(seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

    private func nextBreakLabel(at date: Date) -> String {
        guard let next = appState.runtimeState.nextReminderAt else { return String(localized: "Scheduling...") }
        if next.timeIntervalSince(date) <= 0 { return String(localized: "Waiting for your input") }
        let time = next.formatted(date: .omitted, time: .shortened)
        return String(localized: "Next break at \(time)", comment: "A time")
    }

    private func secondsRemaining(at date: Date) -> Int {
        guard let next = appState.runtimeState.nextReminderAt else { return 0 }
        return max(0, Int(next.timeIntervalSince(date)))
    }

    private func intervalProgress(at date: Date) -> Double {
        guard let next = appState.runtimeState.nextReminderAt else { return 0 }
        let totalInterval = Double(appState.effectiveIntervalMinutes * 60)
        guard totalInterval > 0 else { return 0 }
        let remaining = next.timeIntervalSince(date)
        if remaining <= 0 { return 1 }
        return 1.0 - (remaining / totalInterval)
    }
}

// MARK: - Active Buttons

struct HomeActiveButtons: View {
    @EnvironmentObject private var appState: AppState
    var onStartBreak: (() -> Void)?

    private var isOutsideActiveHours: Bool {
        guard let next = appState.runtimeState.nextReminderAt else { return false }
        let remaining = next.timeIntervalSinceNow
        let intervalSeconds = Double(appState.effectiveIntervalMinutes * 60)
        return remaining > intervalSeconds * 1.5
    }

    var body: some View {
        VStack(spacing: ICareSpacing.base) {
            if appState.isAwaitingBreakStart {
                Button(action: { onStartBreak?() }) {
                    HStack(spacing: ICareSpacing.sm) {
                        Image(systemName: "eye")
                            .scaledFont(size: 14, weight: .medium)
                        Text("Start Break").fitsOneLine()
                    }
                    .scaledFont(size: 16, weight: .semibold)
                    .foregroundStyle(ICareColors.onBrand)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(ICareColors.brand)
                    .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
                }
                .buttonStyle(.plain)
            } else if !isOutsideActiveHours {
                Button(action: { onStartBreak?() }) {
                    HStack(spacing: ICareSpacing.sm) {
                        Image(systemName: "eye")
                            .scaledFont(size: 14, weight: .medium)
                        Text("Start Break").fitsOneLine()
                    }
                    .scaledFont(size: 16, weight: .semibold)
                    .foregroundStyle(ICareColors.onBrand)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(ICareColors.brand)
                    .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack(spacing: ICareSpacing.sm) {
                if !isOutsideActiveHours {
                    Button(action: {
                        if appState.isAwaitingBreakStart {
                            appState.dismissReminder()
                        } else {
                            appState.resetTimer()
                        }
                    }) {
                        HStack(spacing: ICareSpacing.xs) {
                            Image(systemName: appState.isAwaitingBreakStart ? "xmark" : "arrow.counterclockwise")
                                .scaledFont(size: 13, weight: .medium)
                            Text(appState.isAwaitingBreakStart ? "Dismiss" : "Reset").fitsOneLine()
                        }
                        .scaledFont(size: 15, weight: .medium)
                        .foregroundStyle(ICareColors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(ICareColors.separator.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
                    }
                    .buttonStyle(.plain)
                    .transition(.move(edge: .leading).combined(with: .opacity))
                }

                Button(action: { appState.pause() }) {
                    HStack(spacing: ICareSpacing.xs) {
                        Image(systemName: "pause.fill")
                            .scaledFont(size: 11)
                        Text("Pause").fitsOneLine()
                    }
                    .scaledFont(size: 15, weight: .medium)
                    .foregroundStyle(ICareColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(ICareColors.separator.opacity(0.6))
                    .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
