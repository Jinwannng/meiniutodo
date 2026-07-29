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
        let authorizationRequestCount = await deniedClient.authorizationRequestCount
        XCTAssertTrue(reminders.isEmpty)
        XCTAssertEqual(authorizationRequestCount, 0)
    }
}

private actor FakeSessionReminderClient: SessionReminderClient {
    private var status: ReminderAuthorizationStatus
    private let requestResult: ReminderAuthorizationStatus

    private(set) var authorizationRequestCount = 0
    private(set) var deliveredReminders: [SessionEndReminder] = []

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

    func deliver(_ reminder: SessionEndReminder) async {
        deliveredReminders.append(reminder)
    }
}
