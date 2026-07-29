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

        switch reminder {
        case .completed:
            content.title = "Session completed"
            content.body = "Your Session has ended."
        case .away:
            content.title = "Session ended because you were away"
            content.body = "The Away Grace Period elapsed before you returned."
        }

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }
}
