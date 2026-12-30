import SwiftUI

struct NotificationStep: View {
    var body: some View {
        OnboardingStepLayout(
            title: "Stay on track",
            message: "Quiet notifications nudge you when it's time for a break. You can change this anytime."
        ) {
            VStack(spacing: ICareSpacing.sm) {
                benefitCard(
                    icon: "bell.badge",
                    title: "Gentle reminders",
                    detail: "Short, neutral nudges at the interval you choose"
                )
                benefitCard(
                    icon: "applewatch",
                    title: "Haptics on Apple Watch",
                    detail: "A subtle tap on your wrist — no sound needed"
                )
                benefitCard(
                    icon: "hand.raised.slash",
                    title: "Never annoying",
                    detail: "No guilt, no streaks, no noise — skip anytime"
                )
            }
        }
    }

    private func benefitCard(icon: String, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .center, spacing: ICareSpacing.base) {
            Image(systemName: icon)
                .scaledFont(size: 20)
                .foregroundStyle(ICareColors.brand)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .scaledFont(size: 16, weight: .semibold)
                    .foregroundStyle(ICareColors.textPrimary)
                Text(detail)
                    .scaledFont(size: 13, weight: .regular)
                    .foregroundStyle(ICareColors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(ICareSpacing.base)
        .background(ICareColors.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
    }
}
