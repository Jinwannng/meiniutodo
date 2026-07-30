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
        await requestAuthorization(options: [.alert, .sound])
    }

    func requestAuthorization(
        options: ReminderAuthorizationOptions
    ) async -> ReminderAuthorizationStatus {
        var notificationOptions: UNAuthorizationOptions = []
        if options.contains(.alert) {
            notificationOptions.insert(.alert)
        }
        if options.contains(.sound) {
            notificationOptions.insert(.sound)
        }

        do {
            _ = try await center.requestAuthorization(options: notificationOptions)
        } catch {
            return .denied
        }

        return await authorizationStatus()
    }

    func deliver(_ reminder: SessionEndReminder) async {
        await deliver(reminder, event: nil)
    }

    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?
    ) async {
        await deliver(reminder, event: event, sound: .default)
    }

    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?,
        sound: SessionReminderSound
    ) async {
        let content = UNMutableNotificationContent()
        let language = UserDefaultsAppLanguageStore().load()
        let localizedReminder = AppLocalization(language: language).reminder(
            reminder,
            actualDuration: event?.actualDuration
        )
        content.title = localizedReminder.title
        content.body = localizedReminder.body
        if sound == .default {
            content.sound = .default
        }

        let request = UNNotificationRequest(
            identifier: event?.id.uuidString ?? UUID().uuidString,
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }
}
