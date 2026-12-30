import SwiftUI

struct WelcomeStep: View {
    @Environment(\.paneLayout) private var layout
    @State private var appeared = false

    var body: some View {
        OnboardingStepLayout(
            title: "Take care\nof your eyes",
            message: "The 20-20-20 rule gives your eyes regular breaks from close-up screen focus.",
            gap: ICareSpacing.xl
        ) {
            heroVisual
                .frame(maxWidth: .infinity)
                .padding(.bottom, ICareSpacing.xl)

            ruleVisual
        }
        .onAppear { withAnimation(.easeOut(duration: 0.8)) { appeared = true } }
    }

    // MARK: - Hero

    /// Smaller on short screens, so the three cards below it fit.
    private var heroScale: CGFloat { layout.isShort ? 0.5 : 1 }

    private var heroVisual: some View {
        ZStack {
            ForEach(0..<3) { i in
                Circle()
                    .stroke(
                        ICareColors.brand.opacity(appeared ? [0.08, 0.05, 0.03][i] : 0),
                        lineWidth: 1.5
                    )
                    .frame(
                        width: [140, 190, 240][i],
                        height: [140, 190, 240][i]
                    )
                    .scaleEffect(appeared ? 1 : 0.8)
            }

            Circle()
                .fill(ICareColors.brandMuted)
                .frame(width: 88, height: 88)

            Image(systemName: "eye")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(ICareColors.brand)
                .symbolEffect(.pulse.byLayer, options: .repeating, value: appeared)
        }
        .scaleEffect(heroScale)
        .frame(height: 240 * heroScale)
    }

    // MARK: - Rule Cards

    private var ruleVisual: some View {
        HStack(spacing: ICareSpacing.md) {
            ruleCard(value: "rule.20", unit: "mins", label: "Every", icon: "timer")
            ruleCard(value: "rule.distance.value", unit: "ft", label: "Look", icon: "eye.trianglebadge.exclamationmark")
            ruleCard(value: "rule.20", unit: "sec", label: "For", icon: "hourglass")
        }
    }

    private func ruleCard(value: LocalizedStringKey, unit: LocalizedStringKey, label: LocalizedStringKey, icon: String) -> some View {
        VStack(spacing: ICareSpacing.sm) {
            Image(systemName: icon)
                .scaledFont(size: 16)
                .foregroundStyle(ICareColors.brand.opacity(0.5))

            Text(label)
                .scaledFont(size: 10, weight: .semibold)
                .foregroundStyle(ICareColors.textTertiary)
                .tracking(ICareTypography.letterSpacing(1))
                .textCase(.uppercase)

            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(ICareColors.brand)
                Text(unit)
                    .scaledFont(size: 12, weight: .medium)
                    .foregroundStyle(ICareColors.textTertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ICareSpacing.base)
        .background(ICareColors.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.lg))
    }
}
