import SwiftUI

struct WatchNotificationView: View {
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
                } else {
                    VStack(spacing: ICareSpacing.sm) {
                        Text("Time for a break")
                            .font(ICareTypography.headline)
                            .foregroundStyle(ICareColors.textPrimary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("Look away for 20 seconds")
                            .font(ICareTypography.body)
                            .foregroundStyle(ICareColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)

                        Button {
                            appState.startBreak()
                            showCountdown = true
                        } label: {
                            Text("Start")
                                .font(ICareTypography.headline)
                                .foregroundStyle(ICareColors.onBrand)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, ICareSpacing.sm)
                                .background(ICareColors.brand)
                                .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.md))
                        }
                        .buttonStyle(.plain)

                    }
                    .padding(.horizontal, ICareSpacing.md)
                    .padding(.vertical, ICareSpacing.sm)
                }
            }
            .animation(.easeInOut(duration: 0.35), value: showCountdown)
        }
    }
}
