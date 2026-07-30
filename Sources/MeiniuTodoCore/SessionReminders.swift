import Foundation

public enum ReminderAuthorizationStatus: Equatable, Sendable {
    case notDetermined
    case denied
    case authorized
}

public struct ReminderAuthorizationOptions: OptionSet, Equatable, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let alert = Self(rawValue: 1 << 0)
    public static let sound = Self(rawValue: 1 << 1)
}

public enum SessionReminderSound: Equatable, Sendable {
    case none
    case `default`
}

public enum SessionEndReminder: Equatable, Sendable {
    case completed
    case away
}

public protocol SessionReminderClient: Sendable {
    func authorizationStatus() async -> ReminderAuthorizationStatus
    func requestAuthorization() async -> ReminderAuthorizationStatus
    func requestAuthorization(
        options: ReminderAuthorizationOptions
    ) async -> ReminderAuthorizationStatus
    func deliver(_ reminder: SessionEndReminder) async
    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?
    ) async
    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?,
        sound: SessionReminderSound
    ) async
}

public extension SessionReminderClient {
    func requestAuthorization(
        options: ReminderAuthorizationOptions
    ) async -> ReminderAuthorizationStatus {
        await requestAuthorization()
    }

    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?
    ) async {
        await deliver(reminder)
    }

    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?,
        sound: SessionReminderSound
    ) async {
        await deliver(reminder, event: event)
    }
}

public actor SessionReminderCoordinator {
    private let client: any SessionReminderClient
    private var authorizationRequestAttempted = false
    private var deliveredEventIDs: Set<UUID> = []

    public init(client: any SessionReminderClient) {
        self.client = client
    }

    public func enable() async -> Bool {
        switch await client.authorizationStatus() {
        case .authorized:
            return await client.requestAuthorization(
                options: [.alert, .sound]
            ) == .authorized
        case .denied:
            return false
        case .notDetermined:
            guard !authorizationRequestAttempted else { return false }
            authorizationRequestAttempted = true
            return await client.requestAuthorization(
                options: [.alert, .sound]
            ) == .authorized
        }
    }

    public func handle(
        outcome: SessionOutcome,
        enabled: Bool,
        soundEnabled: Bool = true
    ) async {
        await deliver(
            reminder: Self.reminder(for: outcome),
            event: nil,
            sound: soundEnabled ? .default : .none,
            enabled: enabled
        )
    }

    public func handle(
        event: SessionEvent,
        enabled: Bool,
        soundEnabled: Bool = true
    ) async {
        guard event.outcome != .cancelled else { return }
        await deliver(
            reminder: Self.reminder(for: event.outcome),
            event: event,
            sound: soundEnabled ? .default : .none,
            enabled: enabled
        )
    }

    private func deliver(
        reminder: SessionEndReminder?,
        event: SessionEvent?,
        sound: SessionReminderSound,
        enabled: Bool
    ) async {
        guard let reminder,
              enabled,
              await client.authorizationStatus() == .authorized else {
            return
        }

        if let event {
            guard deliveredEventIDs.insert(event.id).inserted else {
                return
            }
        }

        await client.deliver(reminder, event: event, sound: sound)
    }

    private static func reminder(
        for outcome: SessionOutcome
    ) -> SessionEndReminder? {
        let reminder: SessionEndReminder
        switch outcome {
        case .completed:
            reminder = .completed
        case .away:
            reminder = .away
        case .cancelled:
            return nil
        }
        return reminder
    }
}
