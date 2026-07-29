import MeiniuTodoCore
import UserNotifications

struct UserNotificationReminderClient: SessionReminderClient, @unchecked Sendable {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorizationStatus() async -> ReminderAuthorizationStatus {
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .denied
        }
    }

    func requestAuthorization() async -> ReminderAuthorizationStatus {
        do {
            _ = try await center.requestAuthorization(options: [.alert])
        } catch {
            return .denied
        }

        return await authorizationStatus()
    }

    func deliver(_ reminder: SessionEndReminder) async {
        let content = UNMutableNotificationContent()
        let language = UserDefaultsAppLanguageStore().load()
        let localizedReminder = AppLocalization(language: language).reminder(reminder)
        content.title = localizedReminder.title
        content.body = localizedReminder.body

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }
}
