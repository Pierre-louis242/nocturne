import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let keepActiveAction = "KEEP_ACTIVE"
    static let pauseAction = "PAUSE"
    private static let categoryID = "OVERRIDE_PROMPT"

    private let state: NocturneState
    private let isAvailable: Bool
    var onPauseRequested: (() -> Void)?

    init(state: NocturneState) {
        self.state = state
        // UNUserNotificationCenter requires a valid bundle identifier
        self.isAvailable = Bundle.main.bundleIdentifier != nil
        super.init()
        guard isAvailable else { return }
        setupCategories()
        UNUserNotificationCenter.current().delegate = self
    }

    private func setupCategories() {
        let keepActive = UNNotificationAction(
            identifier: Self.keepActiveAction,
            title: "Keep Active",
            options: []
        )
        let pause = UNNotificationAction(
            identifier: Self.pauseAction,
            title: "Pause",
            options: .destructive
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryID,
            actions: [keepActive, pause],
            intentIdentifiers: [],
            options: []
        )
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func requestPermission() {
        guard isAvailable else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func sendOverridePrompt(title: String, body: String) {
        guard isAvailable, !state.notifiedThisOverride else { return }
        state.notifiedThisOverride = true

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.categoryIdentifier = Self.categoryID
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - UNUserNotificationCenterDelegate

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        switch response.actionIdentifier {
        case Self.pauseAction:
            DispatchQueue.main.async {
                self.onPauseRequested?()
            }
        case Self.keepActiveAction, UNNotificationDefaultActionIdentifier:
            break // stay active
        default:
            break
        }
        completionHandler()
    }

    // Show notification even when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
