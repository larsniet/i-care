import AudioToolbox
import SwiftUI
import UIKit

struct CountdownView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss

    @State private var isComplete = false
    @State private var didStart = false
    @State private var breakStart: Date?
    @State private var endDate: Date?
    @State private var duration: Int = 20
    @State private var layout = PaneLayout()

    private let notificationHaptic = UINotificationFeedbackGenerator()
    private let impactHaptic = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        ZStack {
            ICareColors.surface.ignoresSafeArea()

            if isComplete {
                completedContent
            } else if let endDate {
                TimelineView(.periodic(from: .distantPast, by: 1)) { context in
                    let remaining = max(0, Int(endDate.timeIntervalSince(context.date)))
                    let progress = 1.0 - (Double(remaining) / Double(max(1, duration)))

                    countdownContent(remaining: remaining, progress: progress)
                        .onChange(of: remaining) { _, newValue in
                            if newValue <= 0 && !isComplete {
                                finishBreak(type: .completed)
                            }
                        }
                }
            }
        }
        .readsPaneLayout($layout)
        .onAppear {
            guard !didStart else { return }
            didStart = true
            appState.notificationCoordinator.isShowingCountdown = true
            duration = max(1, appState.settings.breakDurationSeconds)
            // Without a real break, endBreak() records nothing (v1.0.0 notification-tap bug).
            if appState.breakStartedAt == nil {
                appState.startBreak()
            }
            follow(appState.breakStartedAt ?? Date())
            if appState.settings.hapticsEnabled {
                notificationHaptic.prepare()
                impactHaptic.prepare()
                impactHaptic.impactOccurred()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [impactHaptic] in
                    impactHaptic.impactOccurred()
                }
            }
        }
        // Finishing only on the number reaching 0 missed the end whenever the screen
        // wasn't redrawing (wrist down, always-on, app in the background), so the
        // countdown sat at 0 until Dismiss while the next interval was already running.
        .task(id: endDate) {
            guard let endDate else { return }
            try? await Task.sleep(for: .seconds(max(0, endDate.timeIntervalSinceNow)))
            if !Task.isCancelled { finishBreak(type: .completed) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, let endDate, endDate.timeIntervalSinceNow <= 0 {
                finishBreak(type: .completed)
            }
        }
        .onDisappear {
            appState.notificationCoordinator.isShowingCountdown = false
            if !isComplete && appState.breakStartedAt != nil {
                appState.endBreak(type: .skipped, device: .iphone)
            }
        }
        .onChange(of: appState.breakStartedAt) { _, newValue in
            if let newValue {
                if newValue != breakStart { follow(newValue) }
            } else if !isComplete {
                dismiss()
            }
        }
    }

    /// Counts down the break that started at `start`. The widget can start a new one
    /// while this screen is still showing the last.
    private func follow(_ start: Date) {
        breakStart = start
        endDate = start.addingTimeInterval(Double(duration))
        isComplete = false
    }

    @ViewBuilder
    private func countdownContent(remaining: Int, progress: Double) -> some View {
        if layout.isHalfOpen && layout.isWide {
            // Held like a book: a page each side of the fold.
            HStack(spacing: 0) {
                countdownRing(remaining: remaining, progress: progress)
                    .frame(width: layout.leadingWidth)

                instruction
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .bottom) { dismissButton }
            }
        } else if layout.isHalfOpen {
            // Standing like a laptop: everything to look at is on the upper half.
            VStack(spacing: 0) {
                VStack(spacing: ICareSpacing.lg) {
                    countdownRing(remaining: remaining, progress: progress)
                    instruction
                }
                .frame(height: layout.topHeight)

                Spacer()
                dismissButton
            }
        } else {
            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: ICareSpacing.lg) {
                    countdownRing(remaining: remaining, progress: progress)
                    instruction
                }

                Spacer()
                dismissButton
            }
        }
    }

    private func countdownRing(remaining: Int, progress: Double) -> some View {
        ZStack {
            ProgressRing(
                progress: progress,
                size: 200,
                trackWidth: 2,
                fillWidth: 3,
                trackColor: ICareColors.ringTrack,
                fillColor: ICareColors.brand
            )

            Text("\(remaining)")
                .font(ICareTypography.displayLarge)
                .monospacedDigit()
                .foregroundStyle(ICareColors.textPrimary)
        }
    }

    private var instruction: some View {
        Text("Look at something in the distance")
            .font(ICareTypography.body)
            .foregroundStyle(ICareColors.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, ICareSpacing.xl)
    }

    private var dismissButton: some View {
        SecondaryButton(title: "Dismiss") {
            finishBreak(type: .skipped)
        }
        .padding(.bottom, ICareSpacing.xl)
    }

    /// Half open, the checkmark takes the ring's place beside or above the fold.
    @ViewBuilder
    private var completedContent: some View {
        if layout.isHalfOpen {
            completedMessage
                .frame(
                    width: layout.isWide ? layout.leadingWidth : nil,
                    height: layout.isWide ? nil : layout.topHeight
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: layout.isWide ? .leading : .top)
        } else {
            completedMessage
        }
    }

    private var completedMessage: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: ICareSpacing.lg) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(ICareColors.brand)

                Text("Break complete")
                    .font(ICareTypography.title)
                    .foregroundStyle(ICareColors.textPrimary)
            }

            Spacer()
        }
    }

    private func finishBreak(type requested: BreakCompletionType) {
        if let current = appState.breakStartedAt, current != breakStart {
            follow(current)
            return
        }
        // Dismissing once the time is already up still means the break was taken.
        let isPastEnd = endDate.map { $0.timeIntervalSinceNow <= 1.5 } ?? false
        let type: BreakCompletionType = requested == .skipped && isPastEnd ? .completed : requested
        guard !isComplete else { return }

        if type == .completed, let endDate {
            let wallClockRemaining = endDate.timeIntervalSince(Date())
            if wallClockRemaining > 1.5 { return }
        }

        isComplete = true

        if type == .completed {
            if appState.settings.hapticsEnabled {
                notificationHaptic.notificationOccurred(.success)
            }
            if appState.settings.soundEnabled {
                AudioServicesPlaySystemSound(1025)
            }
        }

        appState.endBreak(type: type, device: .iphone)

        DispatchQueue.main.asyncAfter(deadline: .now() + (type == .completed ? 1.5 : 0)) {
            if isComplete { dismiss() }
        }
    }
}
