import SwiftUI

struct WatchHomeView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showCountdown = false

    var body: some View {
        NavigationStack {
            ZStack {
                ICareColors.surface.ignoresSafeArea()

                if showCountdown {
                    WatchCountdownView(isPresented: $showCountdown)
                        .environmentObject(appState)
                        .transition(.opacity)
                        .zIndex(1)
                } else if appState.shouldShowSetupPrompt {
                    setupNeededContent
                } else if appState.currentStatus == .blocked {
                    blockedContent
                } else if appState.currentStatus == .inactive {
                    inactiveContent
                } else {
                    mainDashboard
                }
            }
            .animation(.easeInOut(duration: 0.35), value: showCountdown)
            .onReceive(appState.$pendingAction) { action in
                guard let action else { return }
                appState.pendingAction = nil
                if action == .startBreak {
                    showCountdown = true
                }
            }
        }
    }

    // MARK: - Setup Needed

    private var setupNeededContent: some View {
        VStack(spacing: ICareSpacing.md) {
            Spacer(minLength: 0)

            Image(systemName: "iphone.and.arrow.forward")
                .font(.system(size: 28))
                .foregroundStyle(ICareColors.brand)

            Text("Open iCare on\nyour iPhone to\nget started.")
                .minimumScaleFactor(0.7)
                .font(ICareTypography.body)
                .foregroundStyle(ICareColors.textSecondary)
                .multilineTextAlignment(.center)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, ICareSpacing.base)
        .onReceive(
            Timer.publish(every: 3, on: .main, in: .common).autoconnect()
        ) { _ in
            WatchSyncManager.shared.requestSync()
        }
    }

    // MARK: - Active

    private var isOutsideActiveHours: Bool {
        guard let next = appState.runtimeState.nextReminderAt else { return false }
        let remaining = next.timeIntervalSinceNow
        let intervalSeconds = Double(appState.effectiveIntervalMinutes * 60)
        return remaining > intervalSeconds * 1.5
    }

    private var hasBottomButtons: Bool {
        switch appState.currentStatus {
        case .active:
            return !isOutsideActiveHours
        case .paused:
            return true
        default:
            return false
        }
    }

    private var mainDashboard: some View {
        VStack(spacing: ICareSpacing.md) {
            Spacer(minLength: 0)

            ringContent
                .frame(height: 120)

            Spacer(minLength: 0)

            Color.clear
                .frame(height: 17)
        }
        .padding(.horizontal, ICareSpacing.base)
        .padding(.bottom, ICareSpacing.sm)
        .overlay(alignment: .bottom) {
            if hasBottomButtons {
                bottomButtons
                    .padding(.horizontal, ICareSpacing.xs)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .containerRelativeFrame([.horizontal, .vertical])
        .animation(.easeInOut(duration: 0.4), value: hasBottomButtons)
        .animation(.easeInOut(duration: 0.35), value: appState.currentStatus)
    }

    private var bottomButtons: some View {
        Group {
            switch appState.currentStatus {
            case .active:
                activeButtons
            case .paused:
                pausedButtons
            default:
                EmptyView()
            }
        }
    }

    private var activeButtons: some View {
        Group {
            if appState.isAwaitingBreakStart {
                dueButtons
            } else {
                HStack(spacing: ICareSpacing.sm) {
                    Button {
                        appState.resetTimer()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(ICareColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(ICareColors.separator.opacity(0.6))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Reset timer")

                    Button {
                        appState.startBreak()
                        showCountdown = true
                    } label: {
                        Text("Start").fitsOneLine()
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ICareColors.onBrand)
                            .frame(minWidth: 50)
                            .padding(.horizontal, ICareSpacing.sm)
                            .padding(.vertical, 6)
                            .background(ICareColors.brand)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.pause()
                    } label: {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(ICareColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(ICareColors.separator.opacity(0.6))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Pause reminders")
                }
            }
        }
    }

    private var dueButtons: some View {
        HStack(spacing: ICareSpacing.sm) {
            Button {
                appState.dismissReminder()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ICareColors.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(ICareColors.separator.opacity(0.6))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss break")

            Button {
                appState.startBreak()
                showCountdown = true
            } label: {
                Text("Start").fitsOneLine()
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ICareColors.onBrand)
                    .frame(minWidth: 50)
                    .padding(.horizontal, ICareSpacing.sm)
                    .padding(.vertical, 6)
                    .background(ICareColors.brand)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private var pausedButtons: some View {
        HStack(spacing: ICareSpacing.sm) {
            Button {
                appState.startBreak()
                showCountdown = true
            } label: {
                Image(systemName: "eye")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ICareColors.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(ICareColors.separator.opacity(0.6))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Start break")

            Button {
                appState.resume()
            } label: {
                Text("Resume").fitsOneLine()
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ICareColors.onBrand)
                    .frame(minWidth: 50)
                    .padding(.horizontal, ICareSpacing.sm)
                    .padding(.vertical, 6)
                    .background(ICareColors.brand)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var ringContent: some View {
        switch appState.currentStatus {
        case .active:
            if isOutsideActiveHours {
                doneForTodayRing
            } else {
                countdownRing
            }
        case .paused:
            pausedRing
        default:
            EmptyView()
        }
    }

    private var countdownRing: some View {
        TimelineView(.periodic(from: .distantPast, by: 1)) { context in
            let remaining = secondsRemaining(at: context.date)
            let progress = intervalProgress(at: context.date)

            ZStack {
                ProgressRing(
                    progress: progress,
                    size: 120
                )

                Text(countdownString(seconds: remaining))
                    .font(.system(size: 34, weight: .light, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(ICareColors.textPrimary)
            }
        }
    }

    private var doneForTodayRing: some View {
        ZStack {
            ProgressRing(
                progress: 1.0,
                size: 120,
                trackWidth: 4,
                fillWidth: 4,
                trackColor: ICareColors.ringTrack,
                fillColor: ICareColors.brand
            )

            VStack(spacing: 2) {
                Image(systemName: "checkmark")
                    .font(.system(size: 24, weight: .light))
                    .foregroundStyle(ICareColors.brand)

                Text("Done")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ICareColors.brand)

                Text(resumesLabel)
                    .font(.system(size: 9))
                    .foregroundStyle(ICareColors.textTertiary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Paused

    private var pausedRing: some View {
        ZStack {
            ProgressRing(
                progress: 0,
                size: 120,
                trackWidth: 4,
                fillWidth: 4,
                trackColor: ICareColors.ringTrack,
                fillColor: ICareColors.statusPaused
            )
            .opacity(0.4)

            VStack(spacing: 6) {
                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(ICareColors.statusPaused)

                Text("PAUSED")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ICareColors.statusPaused)
                    .tracking(ICareTypography.letterSpacing(1.2))
            }
        }
    }

    // MARK: - Blocked

    private var blockedContent: some View {
        VStack(spacing: ICareSpacing.md) {
            Spacer(minLength: 0)

            Image(systemName: "bell.slash")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(ICareColors.statusBlocked.opacity(0.6))

            Text("Enable notifications\non your iPhone")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ICareColors.textSecondary)
                .multilineTextAlignment(.center)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, ICareSpacing.base)
    }

    // MARK: - Inactive

    private var inactiveContent: some View {
        VStack(spacing: ICareSpacing.md) {
            Spacer(minLength: 0)

            Image(systemName: "moon.zzz")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(ICareColors.textTertiary)

            Text(appState.isTurnedOffByFocus ? "Turned off\nby your Focus" : "Reminders are\nturned off")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ICareColors.textSecondary)
                .multilineTextAlignment(.center)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, ICareSpacing.base)
    }

    // MARK: - Breaks Row

    private var breaksRow: some View {
        HStack {
            Text(breakCountText)
                .fitsOneLine()
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ICareColors.textPrimary)

            Spacer()

            Text("today")
                .font(.system(size: 11))
                .foregroundStyle(ICareColors.textTertiary)
        }
        .padding(.horizontal, ICareSpacing.sm)
        .padding(.vertical, ICareSpacing.xs)
        .background(ICareColors.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.sm))
    }

    private var breakCountText: String {
        String(localized: "\(appState.todaySummary.completedBreakCount) breaks")
    }

    // MARK: - Time Helpers

    private func countdownString(seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

    private func nextBreakTimeLabel(at date: Date) -> String {
        guard let next = appState.runtimeState.nextReminderAt else { return "" }
        if next.timeIntervalSince(date) <= 0 { return String(localized: "Break due") }
        let time = next.formatted(date: .omitted, time: .shortened)
        return String(localized: "at \(time)", comment: "When the next break is: a time")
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

    private var resumesLabel: String {
        guard let next = appState.runtimeState.nextReminderAt else { return "" }
        if Calendar.current.isDateInTomorrow(next) {
            let time = next.formatted(date: .omitted, time: .shortened)
            return String(localized: "Tomorrow \(time)", comment: "A time")
        }
        return next.formatted(.dateTime.weekday(.abbreviated).hour().minute())
    }
}
