import SwiftUI
import UIKit

struct FocusModeStep: View {
    var body: some View {
        OnboardingStepLayout(
            title: "Works with\nFocus modes",
            message: "Link iCare to Work, Study, or any Focus mode so reminders activate automatically."
        ) {
            VStack(spacing: ICareSpacing.sm) {
                instructionCard(
                    step: "1",
                    title: "Open Focus settings",
                    detail: "Settings → Focus → choose a mode"
                )
                instructionCard(
                    step: "2",
                    title: "Add a Focus Filter",
                    detail: "Scroll down and tap \"Add Filter\", then select iCare"
                )
                instructionCard(
                    step: "3",
                    title: "Configure reminders",
                    detail: "Choose whether to enable reminders and set a custom interval"
                )
            }
            .padding(.bottom, ICareSpacing.lg)

            openSettingsCard
        }
    }

    private func instructionCard(step: String, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .center, spacing: ICareSpacing.base) {
            Text(step)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(ICareColors.onBrand)
                .frame(width: 28, height: 28)
                .background(ICareColors.brand)
                .clipShape(Circle())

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

    private var openSettingsCard: some View {
        Button {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        } label: {
            HStack(spacing: ICareSpacing.sm) {
                Image(systemName: "gear")
                    .scaledFont(size: 18)
                    .foregroundStyle(ICareColors.brand)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Open Settings")
                        .scaledFont(size: 15, weight: .semibold)
                        .foregroundStyle(ICareColors.textPrimary)
                    Text("You can set this up now or anytime later")
                        .scaledFont(size: 13)
                        .foregroundStyle(ICareColors.textTertiary)
                }

                Spacer(minLength: 0)

                Image(systemName: "arrow.up.forward")
                    .scaledFont(size: 13, weight: .semibold)
                    .foregroundStyle(ICareColors.textTertiary)
            }
            .padding(ICareSpacing.base)
            .background(ICareColors.brand.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
            .overlay(
                RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md)
                    .stroke(ICareColors.brand.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
