import StoreKit
import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.requestReview) private var requestReview
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab = 0
    @State private var showCountdown = false
    @State private var bottomStackHeight: CGFloat = 180
    @State private var layout = PaneLayout()

    var body: some View {
        TabView(selection: $selectedTab) {
            focusTab
                .tabItem {
                    Image(systemName: "eye")
                    Text("Focus")
                }
                .tag(0)

            HistoryView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("History")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
                .tag(2)
        }
        .tint(ICareColors.brand)
        .fullScreenCover(isPresented: $showCountdown, onDismiss: askForRating) {
            CountdownView()
                .environmentObject(appState)
        }
        .onReceive(appState.$pendingAction) { action in
            guard let action else { return }
            appState.pendingAction = nil
            switch action {
            case .startBreak:
                showCountdown = true
            case .snooze, .dismiss:
                break
            }
        }
    }

    /// Right after a finished break is the one moment that doesn't interrupt anything.
    /// iOS decides whether the request really appears, at most three times a year.
    private func askForRating() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        // A break can also run out with nobody looking.
        guard scenePhase == .active, CompletionTracker.shouldAskForRating(version: version) else { return }
        CompletionTracker.markAskedForRating(version: version)
        requestReview()
    }

    // MARK: - Focus Tab

    private let ringSize: CGFloat = 260
    private let ringWidth: CGFloat = 8

    private var focusTab: some View {
        ZStack(alignment: .top) {
            homeBackground

            if layout.isWide {
                wideDashboard
                paddedHeader
            } else {
                VStack(spacing: 0) {
                    paddedHeader
                    focusDashboard
                }
                .readableWidth()
            }
        }
        .readsPaneLayout($layout)
    }

    private var paddedHeader: some View {
        homeHeader
            .clearOfWindowControls()
            .padding(.horizontal, ICareSpacing.lg)
            .padding(.top, ICareSpacing.base)
    }

    /// The ring on one side of the middle, the card and buttons on the other.
    private var wideDashboard: some View {
        GeometryReader { geo in
            // On short screens it shrinks enough to stay clear of the logo.
            let ringScale = min(1, max(0.3, (min(geo.size.height, layout.leadingWidth) - 2 * ICareSpacing.xxl) / ringSize))

            HStack(spacing: 0) {
                ringView
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .frame(width: ringSize, height: ringSize)
                    .scaleEffect(ringScale)
                    .frame(width: layout.leadingWidth, height: geo.size.height)

                controls
                    .frame(maxWidth: 460)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .animation(.easeInOut(duration: 0.35), value: appState.currentStatus)
        }
    }

    private var controls: some View {
        VStack(spacing: ICareSpacing.base) {
            if appState.currentStatus == .active || appState.currentStatus == .paused {
                breaksCard
                    .padding(.horizontal, ICareSpacing.lg)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            bottomButtons
                .padding(.horizontal, ICareSpacing.lg)
        }
    }

    private var focusDashboard: some View {
        GeometryReader { geo in
            // Center the ring in the space above the card and buttons, and shrink it
            // when that space is short (small iPad windows, landscape).
            // Half open, it stays above the fold.
            let spaceAboveFold = layout.isHalfOpen ? layout.center.y - geo.frame(in: .global).minY : .infinity
            let ringArea = max(0, min(geo.size.height - bottomStackHeight, spaceAboveFold))
            let ringScale = min(1, max(0.3, (ringArea - ICareSpacing.lg) / ringSize))

            ZStack(alignment: .top) {
                ringView
                    // The ring is a fixed size, so its labels can only grow so far.
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .frame(width: geo.size.width, height: ringSize)
                    .scaleEffect(ringScale)
                    .position(x: geo.size.width / 2, y: ringArea / 2)

                controls
                    .padding(.bottom, ICareSpacing.base)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bottomStackHeight = $0 }
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .animation(.easeInOut(duration: 0.35), value: appState.currentStatus)
        }
    }

    @ViewBuilder
    private var ringView: some View {
        switch appState.currentStatus {
        case .active:
            HomeActiveRing(ringSize: ringSize, ringWidth: ringWidth)
        case .paused:
            HomePausedRing(ringSize: ringSize, ringWidth: ringWidth)
        case .blocked:
            HomeBlockedRing(ringSize: ringSize, ringWidth: ringWidth)
        case .inactive:
            HomeInactiveRing(ringSize: ringSize, ringWidth: ringWidth)
        }
    }

    @ViewBuilder
    private var bottomButtons: some View {
        switch appState.currentStatus {
        case .active:
            HomeActiveButtons(onStartBreak: {
                appState.startBreak()
                showCountdown = true
            })
        case .paused:
            HomePausedButtons()
        case .blocked:
            HomeBlockedButtons()
        case .inactive:
            HomeInactiveButtons()
        }
    }

    private var breaksCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(appState.todaySummary.completedBreakCount) breaks")
                    .scaledFont(size: 18, weight: .semibold)
                    .foregroundStyle(ICareColors.textPrimary)
                Text("COMPLETED TODAY")
                    .scaledFont(size: 11, weight: .semibold)
                    .foregroundStyle(ICareColors.textTertiary)
                    .tracking(ICareTypography.letterSpacing(1))
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 32))
                .foregroundStyle(ICareColors.brandMuted, ICareColors.brand.opacity(0.15))
                .symbolRenderingMode(.palette)
        }
        .padding(ICareSpacing.base)
        .background(ICareColors.surfaceRaised)
        .clipShape(RoundedRectangle(cornerRadius: ICareSpacing.CornerRadius.lg))
    }

    // MARK: - Header

    private var homeHeader: some View {
        HStack {
            HStack(spacing: 8) {
                Image("AppLogo")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 32, height: 32)
                Text("iCare")
                    .scaledFont(size: 18, weight: .semibold)
                    .foregroundStyle(ICareColors.brand)
            }

            Spacer()
        }
    }

    // MARK: - Background

    private var homeBackground: some View {
        ZStack(alignment: .top) {
            ICareColors.surface.ignoresSafeArea()

            LinearGradient(
                colors: [
                    ICareColors.brandMuted,
                    ICareColors.surface,
                ],
                startPoint: .top,
                endPoint: .init(x: 0.5, y: 0.45)
            )
            .ignoresSafeArea()
        }
    }
}

