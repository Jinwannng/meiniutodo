import XCTest
@testable import MeiniuTodoCore

final class SessionFeedbackTests: XCTestCase {
    func testNotificationDeliveryUsesNotificationCenterInsteadOfHUD() {
        let sessionEvent = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let configuration = SessionConfiguration.default.applying(
            notificationDelivery: .notificationCenter
        )

        let decision = SessionFeedbackPolicy.decision(
            for: sessionEvent,
            configuration: configuration
        )

        XCTAssertNil(decision.hudKind)
        XCTAssertEqual(decision.reminder, .completed)
    }

    func testAutomaticStartIsSilentUntilItsExplicitHUDSettingIsEnabled() {
        XCTAssertNil(
            SessionFeedbackPolicy.startHUDKind(
                for: .automatic,
                configuration: .default
            )
        )
        XCTAssertEqual(
            SessionFeedbackPolicy.startHUDKind(
                for: .automatic,
                configuration: SessionConfiguration(
                    showsAutomaticStartHUD: true
                )
            ),
            .started
        )
        XCTAssertEqual(
            SessionFeedbackPolicy.startHUDKind(
                for: .manual,
                configuration: .default
            ),
            .started
        )
    }

    func testUninterruptedCompletionGetsStrongSignalAndDefaultSound() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let configuration = SessionConfiguration(
            endRemindersEnabled: true,
            soundMode: .systemDefault
        )

        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: configuration
        )

        XCTAssertEqual(decision.hudKind, .completed)
        XCTAssertEqual(decision.intensity, .strongest)
        XCTAssertEqual(decision.reminder, .completed)
        XCTAssertEqual(decision.sound, .default)
        XCTAssertEqual(decision.marker, .completed)
    }

    func testGraceRecoveredCompletionIsMediumAndDoesNotClaimUninterrupted() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .graceRecovered
        )
        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(endRemindersEnabled: true)
        )

        XCTAssertEqual(decision.intensity, .medium)
        XCTAssertEqual(decision.marker, .completed)
        XCTAssertEqual(decision.sound, .default)
    }

    func testSignatureModeUsesTheLocalOwnerInsteadOfNotificationSound() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(
                endRemindersEnabled: true,
                soundMode: .meiniuSignature
            )
        )

        XCTAssertEqual(decision.sound, .none)
        XCTAssertTrue(decision.playsSignatureSound)
    }

    func testAwayIsMutedAndSilentByDefaultWhileRemainingVisible() {
        let event = makeEvent(
            outcome: .away,
            continuity: .awayGraceEnded
        )
        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(endRemindersEnabled: true)
        )

        XCTAssertEqual(decision.hudKind, .away)
        XCTAssertEqual(decision.intensity, .muted)
        XCTAssertEqual(decision.reminder, .away)
        XCTAssertEqual(decision.sound, .none)
        XCTAssertEqual(decision.marker, .away)
    }

    func testDisabledFeedbackChannelsDoNotLeakThroughPolicy() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let configuration = SessionConfiguration(
            showsSessionHUD: false,
            endRemindersEnabled: false,
            soundMode: .off,
            showsRecentOutcomeMarker: false
        )

        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: configuration
        )

        XCTAssertNil(decision.hudKind)
        XCTAssertNil(decision.reminder)
        XCTAssertEqual(decision.sound, .none)
        XCTAssertNil(decision.marker)
    }

    func testCancelledEventHasNoEndFeedback() {
        let event = makeEvent(
            outcome: .cancelled,
            continuity: .uninterrupted
        )
        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: .default
        )

        XCTAssertEqual(decision.hudKind, .cancelled)
        XCTAssertEqual(decision.intensity, .neutral)
        XCTAssertNil(decision.reminder)
        XCTAssertEqual(decision.sound, .none)
        XCTAssertNil(decision.marker)
    }

    func testRecentOutcomeStoreRoundTripsOnlyLatestRecord() throws {
        let suiteName = "MeiniuTodo.SessionFeedbackTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = UserDefaultsRecentSessionOutcomeStore(defaults: defaults)
        let event = makeEvent(
            outcome: .completed,
            continuity: .graceRecovered
        )

        XCTAssertNil(store.load())
        store.save(RecentSessionOutcome(event: event))
        XCTAssertEqual(store.load(), RecentSessionOutcome(event: event))

        store.clear()
        XCTAssertNil(store.load())
    }

    func testHUDCoordinatorCarriesFeedbackIntensityFromEventContinuity() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .graceRecovered
        )
        var coordinator = SessionHUDCoordinator(
            initialUpdate: SessionUpdate(
                state: .waiting,
                remaining: nil,
                outcome: nil
            )
        )

        let presentation = coordinator.observe(
            SessionUpdate(
                state: .waiting,
                remaining: nil,
                outcome: .completed,
                event: event
            ),
            enabled: true,
            at: event.endedAt
        )

        XCTAssertEqual(presentation?.intensity, .medium)
    }

    private func makeEvent(
        outcome: SessionOutcome,
        continuity: SessionContinuity
    ) -> SessionEvent {
        let startedAt = Date(timeIntervalSince1970: 100)
        return SessionEvent(
            id: UUID(),
            outcome: outcome,
            startedAt: startedAt,
            endedAt: startedAt.addingTimeInterval(2_400),
            actualDuration: 2_400,
            startMode: .automatic,
            continuity: continuity
        )
    }
}
