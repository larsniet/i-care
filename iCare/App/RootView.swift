import SwiftUI

struct RootView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if appState.hasCompletedOnboarding {
                HomeView()
            } else {
                OnboardingFlow()
            }
        }
        .animation(ICareAnimation.stateChange, value: appState.hasCompletedOnboarding)
        // Not on launch: iOS also launches iCare in the background, with nobody looking.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { appState.resumeIfQuiet() }
        }
        // Beyond this the countdown ring and button rows can't fit their text.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}
