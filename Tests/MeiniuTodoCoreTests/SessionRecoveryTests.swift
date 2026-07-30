import XCTest
@testable import MeiniuTodoCore

final class SessionRecoveryTests: XCTestCase {
    func testRelaunchRestoresLiveSessionWithOriginalDeadline() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(duration: 60),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))

        let restored = SessionRuntime(
            configuration: SessionConfiguration(duration: 300),
            store: store,
            now: start.addingTimeInterval(20)
        )

        XCTAssertEqual(restored.update.state, .running)
        XCTAssertEqual(restored.update.remaining, 40)
        XCTAssertNil(restored.update.outcome)
    }

    func testRelaunchPreservesPassiveSupportedContinuity() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(duration: 60),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))
        _ = original.handle(
            .passiveEngagement(
                isPresent: true,
                at: start.addingTimeInterval(10)
            )
        )

        var restored = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(20)
        )
        let completion = restored.handle(
            .advance(to: start.addingTimeInterval(60))
        )

        XCTAssertEqual(completion.outcome, .completed)
        XCTAssertEqual(completion.event?.continuity, .passiveSupported)
    }

    func testRelaunchPreservesExtendedDeadline() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(duration: 60),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))
        _ = original.handle(.extend(by: 5 * 60, at: start))

        let restored = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(60)
        )

        XCTAssertEqual(restored.update.state, .running)
        XCTAssertEqual(restored.update.remaining, 5 * 60)
    }

    func testRelaunchRestoresAwayGraceWithOriginalDeadlines() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            ),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))
        _ = original.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let restored = SessionRuntime(
            configuration: SessionConfiguration(
                duration: 300,
                awayGracePeriod: 10
            ),
            store: store,
            now: start.addingTimeInterval(50)
        )

        XCTAssertEqual(restored.update.state, .awayGrace)
        XCTAssertEqual(restored.update.remaining, 70)
        XCTAssertNil(restored.update.outcome)
    }

    func testExpiredCompletionFinalizesOnceAndPreservesSuppression() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(
                duration: 60,
                activationWindow: 10
            ),
            store: store,
            now: start
        )
        _ = original.handle(.activity(isActive: true, at: start))
        _ = original.handle(.start(at: start))

        let finalized = SessionRuntime(
            configuration: originalConfiguration,
            store: store,
            now: start.addingTimeInterval(60)
        )
        var relaunched = SessionRuntime(
            configuration: originalConfiguration,
            store: store,
            now: start.addingTimeInterval(61)
        )
        let repeatedOutcome = relaunched.update.outcome
        let continuousActivity = relaunched.handle(
            .activity(isActive: true, at: start.addingTimeInterval(62))
        )
        let activityBreak = relaunched.handle(
            .activity(isActive: false, at: start.addingTimeInterval(63))
        )
        let newActivity = relaunched.handle(
            .activity(isActive: true, at: start.addingTimeInterval(64))
        )

        XCTAssertEqual(finalized.update.state, .waiting)
        XCTAssertEqual(finalized.update.outcome, .completed)
        XCTAssertEqual(
            finalized.update.event?.deliveryContext,
            .recovered
        )
        XCTAssertEqual(finalized.update.event?.actualDuration, 60)
        XCTAssertNil(repeatedOutcome)
        XCTAssertEqual(continuousActivity.state, .waiting)
        XCTAssertEqual(activityBreak.state, .waiting)
        XCTAssertEqual(newActivity.state, .qualifying)
    }

    func testExpiredAwayGraceChoosesAwayAndDoesNotRepeat() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            ),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))
        _ = original.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let finalized = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(90)
        )
        let relaunched = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(91)
        )

        XCTAssertEqual(finalized.update.outcome, .away)
        XCTAssertEqual(
            finalized.update.event?.deliveryContext,
            .recovered
        )
        XCTAssertEqual(finalized.update.event?.actualDuration, 90)
        XCTAssertNil(relaunched.update.outcome)
    }

    func testExpiredExactDeadlineTieChoosesCompleted() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(
                duration: 90,
                awayGracePeriod: 60
            ),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))
        _ = original.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let finalized = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(90)
        )

        XCTAssertEqual(finalized.update.outcome, .completed)
    }

    func testCorruptPersistedStateFailsSafelyToWaitingAndIsCleared() {
        let suiteName = "SessionRecoveryTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(
            Data("not a recovery snapshot".utf8),
            forKey: SessionStoreKey.recoveryState
        )
        let store = UserDefaultsSessionStore(defaults: defaults)

        let runtime = SessionRuntime(
            configuration: .default,
            store: store,
            now: Date(timeIntervalSince1970: 100)
        )

        XCTAssertEqual(runtime.update.state, .waiting)
        XCTAssertNil(runtime.update.outcome)
        XCTAssertNil(defaults.data(forKey: SessionStoreKey.recoveryState))
    }

    func testUserDefaultsStoreRoundTripsLiveSessionLocally() {
        let suiteName = "SessionRecoveryTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(duration: 60),
            store: UserDefaultsSessionStore(defaults: defaults),
            now: start
        )
        _ = original.handle(.start(at: start))

        let restored = SessionRuntime(
            configuration: .default,
            store: UserDefaultsSessionStore(defaults: defaults),
            now: start.addingTimeInterval(10)
        )

        XCTAssertEqual(restored.update.state, .running)
        XCTAssertEqual(restored.update.remaining, 50)
        XCTAssertNil(restored.update.outcome)
    }

    func testIncompleteSnapshotFailsSafelyToWaitingAndIsCleared() {
        let store = InMemorySessionStore()
        store.save(
            .active(
                ActiveSessionSnapshot(
                    id: UUID(),
                    startedAt: Date(timeIntervalSince1970: 100),
                    deadline: Date(timeIntervalSince1970: 160),
                    mostRecentActivityAt: nil,
                    startMode: .manual,
                    state: .waiting,
                    awayDeadline: nil,
                    duration: 60,
                    awayGracePeriod: 10,
                    activityIsActive: false
                )
            )
        )

        let runtime = SessionRuntime(
            configuration: .default,
            store: store,
            now: Date(timeIntervalSince1970: 110)
        )

        XCTAssertEqual(runtime.update.state, .waiting)
        XCTAssertNil(runtime.update.outcome)
        XCTAssertNil(store.load())
    }

    func testExplicitQuitCancelsAndClearsRecoveryState() {
        let store = InMemorySessionStore()
        let start = Date(timeIntervalSince1970: 100)
        var runtime = SessionRuntime(
            configuration: SessionConfiguration(duration: 60),
            store: store,
            now: start
        )
        _ = runtime.handle(.start(at: start))

        let cancellation = runtime.cancelForExplicitQuit(
            at: start.addingTimeInterval(10)
        )
        let relaunched = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(11)
        )

        XCTAssertEqual(cancellation.outcome, .cancelled)
        XCTAssertNil(store.load())
        XCTAssertEqual(relaunched.update.state, .waiting)
        XCTAssertNil(relaunched.update.outcome)
    }

    func testRecoveredOutcomeRequestsReminderOnlyOnceAcrossRelaunches() async {
        let store = InMemorySessionStore()
        let reminderClient = RecoveryReminderClient()
        let reminders = SessionReminderCoordinator(client: reminderClient)
        let start = Date(timeIntervalSince1970: 100)
        var original = SessionRuntime(
            configuration: SessionConfiguration(duration: 60),
            store: store,
            now: start
        )
        _ = original.handle(.start(at: start))

        let finalized = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(60)
        )
        if let outcome = finalized.update.outcome {
            await reminders.handle(outcome: outcome, enabled: true)
        }

        let relaunched = SessionRuntime(
            configuration: .default,
            store: store,
            now: start.addingTimeInterval(61)
        )
        if let outcome = relaunched.update.outcome {
            await reminders.handle(outcome: outcome, enabled: true)
        }

        let delivered = await reminderClient.delivered
        XCTAssertEqual(delivered, [.completed])
    }

    private var originalConfiguration: SessionConfiguration {
        SessionConfiguration(
            duration: 60,
            activationWindow: 10
        )
    }
}

private actor RecoveryReminderClient: SessionReminderClient {
    private(set) var delivered: [SessionEndReminder] = []

    func authorizationStatus() async -> ReminderAuthorizationStatus {
        .authorized
    }

    func requestAuthorization() async -> ReminderAuthorizationStatus {
        XCTFail("Recovery must not request notification authorization")
        return .denied
    }

    func deliver(_ reminder: SessionEndReminder) async {
        delivered.append(reminder)
    }
}

private final class InMemorySessionStore: SessionStore {
    private var state: SessionRecoveryState?

    func load() -> SessionRecoveryState? {
        state
    }

    func save(_ state: SessionRecoveryState) {
        self.state = state
    }

    func clear() {
        state = nil
    }
}
