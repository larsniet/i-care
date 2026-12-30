import SwiftUI

var onboardingBackground: some View {
    ZStack(alignment: .top) {
        ICareColors.surface.ignoresSafeArea()

        LinearGradient(
            colors: [
                ICareColors.brandMuted,
                ICareColors.surface,
            ],
            startPoint: .top,
            endPoint: .init(x: 0.5, y: 0.35)
        )
        .ignoresSafeArea()
    }
}

/// A setup step: its title above the content, or beside it when there's room.
struct OnboardingStepLayout<Content: View>: View {
    @Environment(\.paneLayout) private var layout
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var gap: CGFloat = ICareSpacing.xxl
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            PaneStack(spacing: 0) {
                Text(title)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(ICareColors.textPrimary)
                    .padding(.bottom, ICareSpacing.sm)

                Text(message)
                    // Not .body: at some widths that lost the last word instead of taking an extra line.
                    .scaledFont(size: 17)
                    .foregroundStyle(ICareColors.textSecondary)
                    .padding(.bottom, layout.isWide ? 0 : gap)
            } trailing: {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, ICareSpacing.lg)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}
