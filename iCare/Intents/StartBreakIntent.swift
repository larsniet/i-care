import AppIntents

/// The widget's "Take a break" button. It opens iCare, so iOS runs `perform()` in the
/// app; the widget extension only compiles this to build the button.
struct StartBreakIntent: AppIntent {
    static var title: LocalizedStringResource = "Take a Break"
    static var description = IntentDescription("Opens iCare and starts an eye break.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !WIDGET_EXTENSION
        if let appState = AppState.current {
            appState.startBreakFromWidget()
        } else {
            // Launched by the button: AppState picks this up when it is created.
            UserDefaults.standard.set(true, forKey: NotificationCoordinator.pendingStartActionKey)
        }
        #endif
        return .result()
    }
}
