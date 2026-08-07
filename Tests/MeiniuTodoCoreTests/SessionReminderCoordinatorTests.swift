import XCTest
@testable import MeiniuTodoCore

final class SessionReminderCoordinatorTests: XCTestCase {
    func testExplicitEnableRequestsAuthorizationOnlyOnceAfterDenial() async {
        let client = FakeSessionReminderClient(
            authorizationStatus: .notDetermined,
            requestResult: .denied
        )
        let coordinator = SessionReminderCoordinator(client: client)

        let firstResult = await coordinator.enable()
        let secondResult = await coordinator.enable()
        let authorizationRequestCount = await client.authorizationRequestCount

        XCTAssertFalse(firstResult)
        XCTAssertFalse(secondResult)
        XCTAssertEqual(authorizationRequestCount, 1)
    }

    func testExplicitEnableRequestsAlertAndSoundAuthorization() async {
        let client = FakeSessionReminderClient(
            authorizationStatus: .notDetermined,
            requestResult: .authorized
        )
        let coordinator = SessionReminderCoordinator(client: client)

        let enabled = await coordinator.enable()
        XCTAssertTrue(enabled)
        let authorizationOptions = await client.lastAuthorizationOptions
        XCTAssertEqual(
            authorizationOptions,
            [.alert, .sound]
        )
    }

    func testExplicitEnableRefreshesSoundAuthorizationWhenAlertsAreAlreadyAllowed() async {
        let client = FakeSessionReminderClient(
            authorizationStatus: .authorized,
            requestResult: .authorized
        )
        let coordinator = SessionReminderCoordinator(client: client)

        let enabled = await coordinator.enable()
        let authorizationOptions = await client.lastAuthorizationOptions

        XCTAssertTrue(enabled)
        XCTAssertEqual(authorizationOptions, [.alert, .sound])
    }

    func testCompletedOutcomeDeliversOneReminderWithoutRequestingPermission() async {
        let client = FakeSessionReminderClient(
            authorizationStatus: .authorized,
            requestResult: .authorized
        )
        let coordinator = SessionReminderCoordinator(client: client)

        await coordinator.handle(outcome: .completed, enabled: true)

        let reminders = await client.deliveredReminders
        let authorizationRequestCount = await client.authorizationRequestCount
        XCTAssertEqual(reminders, [.completed])
        XCTAssertEqual(authorizationRequestCount, 0)
    }

    func testAwayOutcomeDeliversDistinctReminder() async {
        let client = FakeSessionReminderClient(
            authorizationStatus: .authorized,
            requestResult: .authorized
        )
        let coordinator = SessionReminderCoordinator(client: client)

        await coordinator.handle(outcome: .away, enabled: true)

        let reminders = await client.deliveredReminders
        XCTAssertEqual(reminders, [.away])
    }

    func testCancelledDisabledAndDeniedPathsStaySilent() async {
        let deniedClient = FakeSessionReminderClient(
            authorizationStatus: .denied,
            requestResult: .denied
        )
        let deniedCoordinator = SessionReminderCoordinator(client: deniedClient)

        await deniedCoordinator.handle(outcome: .cancelled, enabled: true)
        await deniedCoordinator.handle(outcome: .completed, enabled: false)
        await deniedCoordinator.handle(outcome: .away, enabled: true)

        let reminders = await deniedClient.deliveredReminders
        let sounds = await deniedClient.deliveredSounds
        let authorizationRequestCount = await deniedClient.authorizationRequestCount
        XCTAssertTrue(reminders.isEmpty)
        XCTAssertTrue(sounds.isEmpty)
        XCTAssertEqual(authorizationRequestCount, 0)
    }

    func testEndEventDeliversItsDurationOnlyOnce() async {
        let client = FakeSessionReminderClient(
            authorizationStatus: .authorized,
            requestResult: .authorized
        )
        let coordinator = SessionReminderCoordinator(client: client)
        let start = Date(timeIntervalSince1970: 100)
        let event = SessionEvent(
            id: UUID(),
            outcome: .completed,
            startedAt: start,
            endedAt: start.addingTimeInterval(2_400),
            actualDuration: 2_400,
            startMode: .automatic,
            continuity: .uninterrupted
        )

        await coordinator.handle(event: event, enabled: true)
        await coordinator.handle(event: event, enabled: true)

        let deliveredReminders = await client.deliveredReminders
        let deliveredEvents = await client.deliveredEvents
        let deliveredSounds = await client.deliveredSounds
        XCTAssertEqual(deliveredReminders, [.completed])
        XCTAssertEqual(deliveredEvents, [event])
        XCTAssertEqual(deliveredSounds, [.default])
    }
}

private actor FakeSessionReminderClient: SessionReminderClient {
    private var status: ReminderAuthorizationStatus
    private let requestResult: ReminderAuthorizationStatus

    private(set) var authorizationRequestCount = 0
    private(set) var deliveredReminders: [SessionEndReminder] = []
    private(set) var deliveredEvents: [SessionEvent] = []
    private(set) var deliveredSounds: [SessionReminderSound] = []
    private(set) var lastAuthorizationOptions: ReminderAuthorizationOptions?

    init(
        authorizationStatus: ReminderAuthorizationStatus,
        requestResult: ReminderAuthorizationStatus
    ) {
        self.status = authorizationStatus
        self.requestResult = requestResult
    }

    func authorizationStatus() async -> ReminderAuthorizationStatus {
        status
    }

    func requestAuthorization() async -> ReminderAuthorizationStatus {
        authorizationRequestCount += 1
        status = requestResult
        return requestResult
    }

    func requestAuthorization(
        options: ReminderAuthorizationOptions
    ) async -> ReminderAuthorizationStatus {
        lastAuthorizationOptions = options
        return await requestAuthorization()
    }

    func deliver(_ reminder: SessionEndReminder) async {
        deliveredReminders.append(reminder)
    }

    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?
    ) async {
        deliveredReminders.append(reminder)
        if let event {
            deliveredEvents.append(event)
        }
    }

    func deliver(
        _ reminder: SessionEndReminder,
        event: SessionEvent?,
        sound: SessionReminderSound
    ) async {
        deliveredReminders.append(reminder)
        deliveredSounds.append(sound)
        if let event {
            deliveredEvents.append(event)
        }
    }
}
