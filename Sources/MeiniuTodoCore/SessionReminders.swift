public enum ReminderAuthorizationStatus: Equatable, Sendable {
    case notDetermined
    case denied
    case authorized
}

public enum SessionEndReminder: Equatable, Sendable {
    case completed
    case away
}

public protocol SessionReminderClient: Sendable {
    func authorizationStatus() async -> ReminderAuthorizationStatus
    func requestAuthorization() async -> ReminderAuthorizationStatus
    func deliver(_ reminder: SessionEndReminder) async
}

public actor SessionReminderCoordinator {
    private let client: any SessionReminderClient
    private var authorizationRequestAttempted = false

    public init(client: any SessionReminderClient) {
        self.client = client
    }

    public func enable() async -> Bool {
        switch await client.authorizationStatus() {
        case .authorized:
            return true
        case .denied:
            return false
        case .notDetermined:
            guard !authorizationRequestAttempted else { return false }
            authorizationRequestAttempted = true
            return await client.requestAuthorization() == .authorized
        }
    }

    public func handle(outcome: SessionOutcome, enabled: Bool) async {
        let reminder: SessionEndReminder
        switch outcome {
        case .completed:
            reminder = .completed
        case .away:
            reminder = .away
        case .cancelled:
            return
        }

        guard enabled,
              await client.authorizationStatus() == .authorized else {
            return
        }

        await client.deliver(reminder)
    }
}
