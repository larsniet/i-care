import AppIntents
import SwiftUI
import WidgetKit

struct NextBreakWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: NextBreakEntry

    private var display: WidgetSnapshot.Display { entry.display }

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        case .systemMedium: medium
        default: small
        }
    }

    // MARK: - Home Screen

    private var small: some View {
        VStack(alignment: .leading, spacing: ICareSpacing.sm) {
            status
            Spacer(minLength: 0)
            if display.canStartBreak { startButton }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var medium: some View {
        HStack(spacing: ICareSpacing.base) {
            status
                .frame(maxWidth: .infinity, alignment: .leading)
            if display.canStartBreak {
                startButton
                    .frame(maxWidth: 140)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var status: some View {
        VStack(alignment: .leading, spacing: ICareSpacing.xs) {
            Label(display.caption, systemImage: display.symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(ICareColors.brand)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            headline
                .font(.system(size: display.isTimer ? 34 : 20, weight: display.isTimer ? .light : .semibold, design: .rounded))
                .foregroundStyle(ICareColors.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.6)

            if case .countdown(let from, let to) = display {
                ProgressView(timerInterval: from...to, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(ICareColors.brand)
                .accessibilityHidden(true)
            }
        }
    }

    private var startButton: some View {
        Button(intent: StartBreakIntent()) {
            Text("Take a break")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(ICareColors.onBrand)
                .padding(.horizontal, ICareSpacing.xs)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(ICareColors.brand, in: RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Lock Screen

    @ViewBuilder
    private var circular: some View {
        if case .countdown(let from, let to) = display {
            ZStack {
                ProgressView(timerInterval: from...to, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.circular)
                .accessibilityHidden(true)

                // A live timer ignores minimumScaleFactor, so size it to fit "00:00".
                Text(timerInterval: entry.date...max(entry.date, to), countsDown: true)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, ICareSpacing.xs)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(display.caption)
        } else {
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: display.symbol)
                    .font(.title2)
            }
            .accessibilityLabel(display.message)
        }
    }

    private var rectangular: some View {
        HStack(spacing: ICareSpacing.sm) {
            VStack(alignment: .leading, spacing: 0) {
                Text(display.caption)
                    .font(.caption.weight(.semibold))
                    .widgetAccentable()
                headline
                    .font(display.isTimer ? .title2 : .headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if display.canStartBreak {
                Button(intent: StartBreakIntent()) {
                    Image(systemName: "eye")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                        .background(.quaternary, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Take a break")
            }
        }
    }

    @ViewBuilder
    private var inline: some View {
        // Inline widgets get one short line, so a clock time reads better than a timer.
        switch display {
        case .countdown(_, let to):
            Label("Break at \(to.formatted(date: .omitted, time: .shortened))", systemImage: display.symbol)
        default:
            Label(display.message, systemImage: display.symbol)
        }
    }

    // MARK: - Shared

    @ViewBuilder
    private var headline: some View {
        switch display {
        case .countdown(_, let end), .onBreak(let end):
            Text(timerInterval: entry.date...max(entry.date, end), countsDown: true)
                .monospacedDigit()
        default:
            Text(display.message)
        }
    }
}

// MARK: - Wording

private extension WidgetSnapshot.Display {
    var isTimer: Bool {
        switch self {
        case .countdown, .onBreak: true
        default: false
        }
    }

    /// Only while reminders are running, matching the app's own Start Break button.
    var canStartBreak: Bool {
        switch self {
        case .countdown, .breakDue: true
        default: false
        }
    }

    var symbol: String {
        switch self {
        case .paused: "pause.fill"
        case .blocked: "bell.slash"
        case .inactive, .needsSetup: "eye.slash"
        case .resumes: "checkmark"
        case .countdown, .onBreak, .breakDue: "eye"
        }
    }

    var caption: String {
        switch self {
        case .countdown: String(localized: "Next break")
        case .onBreak: String(localized: "On a break")
        case .breakDue: String(localized: "Break due")
        case .resumes: String(localized: "Next break")
        case .paused, .blocked, .inactive, .needsSetup: "iCare"
        }
    }

    var message: String {
        switch self {
        case .countdown, .onBreak: caption
        case .breakDue: String(localized: "Time for a break")
        case .resumes(let date):
            date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
        case .paused: String(localized: "Reminders paused")
        case .blocked: String(localized: "Notifications are off")
        case .inactive: String(localized: "Reminders are off")
        case .needsSetup: String(localized: "Open iCare to set up")
        }
    }
}
