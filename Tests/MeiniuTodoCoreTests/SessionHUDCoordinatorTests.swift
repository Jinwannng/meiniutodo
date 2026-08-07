import XCTest
@testable import MeiniuTodoCore

final class SessionHUDCoordinatorTests: XCTestCase {
    func testEnteringRunningPresentsStartedHUDOnce() {
        let now = Date(timeIntervalSince1970: 1_000)
        var configuration = SessionConfiguration.default
        configuration.hudDuration = .standard
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting),
            duration: 1.8
        )

        let presentation = coordinator.observe(
            update(state: .running, remaining: 2_400),
            enabled: true,
            at: now,
            configuration: configuration
        )

        XCTAssertEqual(presentation?.kind, .started)
        XCTAssertEqual(presentation?.dismissAt, now.addingTimeInterval(1.8))
        XCTAssertEqual(
            coordinator.observe(
                update(state: .running, remaining: 2_399),
                enabled: true,
                at: now.addingTimeInterval(1),
                configuration: configuration
            )?.sequence,
            presentation?.sequence
        )
    }

    func testCancelledOutcomeReplacesStartedHUD() {
        let startedAt = Date(timeIntervalSince1970: 2_000)
        var configuration = SessionConfiguration.default
        configuration.hudDuration = .standard
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )
        let started = coordinator.observe(
            update(state: .running, remaining: 2_400),
            enabled: true,
            at: startedAt,
            configuration: configuration
        )

        let cancelled = coordinator.observe(
            update(state: .waiting, outcome: .cancelled),
            enabled: true,
            at: startedAt.addingTimeInterval(0.5),
            configuration: configuration
        )

        XCTAssertEqual(cancelled?.kind, .cancelled)
        XCTAssertEqual(cancelled?.sequence, (started?.sequence ?? 0) + 1)
        XCTAssertEqual(
            cancelled?.dismissAt,
            startedAt.addingTimeInterval(2.3)
        )
    }

    func testPresentationDismissesAtInjectedDeadline() {
        let now = Date(timeIntervalSince1970: 3_000)
        var configuration = SessionConfiguration.default
        configuration.hudDuration = .standard
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting),
            duration: 1.8
        )
        coordinator.observe(
            update(state: .running, remaining: 2_400),
            enabled: true,
            at: now,
            configuration: configuration
        )

        XCTAssertFalse(
            coordinator.advance(to: now.addingTimeInterval(1.799))
        )
        XCTAssertNotNil(coordinator.presentation)
        XCTAssertTrue(
            coordinator.advance(to: now.addingTimeInterval(1.8))
        )
        XCTAssertNil(coordinator.presentation)
    }

    func testDisabledHUDNeverPresentsAndClearsVisiblePresentation() {
        let now = Date(timeIntervalSince1970: 4_000)
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )

        XCTAssertNil(
            coordinator.observe(
                update(state: .running, remaining: 2_400),
                enabled: false,
                at: now
            )
        )

        coordinator.observe(
            update(state: .waiting),
            enabled: true,
            at: now.addingTimeInterval(1)
        )
        XCTAssertNotNil(
            coordinator.observe(
                update(state: .running, remaining: 2_400),
                enabled: true,
                at: now.addingTimeInterval(2)
            )
        )
        XCTAssertNil(
            coordinator.observe(
                update(state: .running, remaining: 2_399),
                enabled: false,
                at: now.addingTimeInterval(3)
            )
        )
    }

    func testRestoredRunningStateDoesNotPretendSessionJustStarted() {
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .running, remaining: 1_200)
        )

        XCTAssertNil(
            coordinator.observe(
                update(state: .running, remaining: 1_199),
                enabled: true,
                at: Date(timeIntervalSince1970: 5_000)
            )
        )
    }

    func testAutomaticStartProducesTheSameStartedPresentation() {
        let now = Date(timeIntervalSince1970: 6_000)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                activationWindow: 10,
                showsAutomaticStartHUD: true
            )
        )
        var initialEngine = engine
        var coordinator = SessionHUDCoordinator(
            initialUpdate: initialEngine.handle(.advance(to: now))
        )

        let qualifying = engine.handle(
            .activity(isActive: true, at: now)
        )
        XCTAssertNil(
            coordinator.observe(
                qualifying,
                enabled: true,
                at: now,
                configuration: engine.configuration
            )
        )

        let running = engine.handle(
            .advance(to: now.addingTimeInterval(10))
        )
        XCTAssertEqual(
            coordinator.observe(
                running,
                enabled: true,
                at: now.addingTimeInterval(10),
                configuration: engine.configuration
            )?.kind,
            .started
        )
    }

    func testAwayReturnPresentsCompletedHUDAtTheBoundary() {
        let now = Date(timeIntervalSince1970: 7_000)
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .running, remaining: 100)
        )

        XCTAssertNil(
            coordinator.observe(
                update(state: .awayGrace, remaining: 90),
                enabled: true,
                at: now
            )
        )
        XCTAssertNil(
            coordinator.observe(
                update(state: .running, remaining: 80),
                enabled: true,
                at: now.addingTimeInterval(1)
            )
        )
        XCTAssertEqual(
            coordinator.observe(
                update(state: .waiting, outcome: .completed),
                enabled: true,
                at: now.addingTimeInterval(2)
            )?.kind,
            .completed
        )
    }

    func testCompletedAndAwayEventsMapToDistinctHUDsExactlyOnce() {
        let now = Date(timeIntervalSince1970: 8_000)
        let completedEvent = event(
            outcome: .completed,
            actualDuration: 2_400
        )
        var completedCoordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )

        let completed = completedCoordinator.observe(
            update(
                state: .waiting,
                outcome: .completed,
                event: completedEvent
            ),
            enabled: true,
            at: now
        )
        let repeatedCompleted = completedCoordinator.observe(
            update(
                state: .waiting,
                outcome: .completed,
                event: completedEvent
            ),
            enabled: true,
            at: now.addingTimeInterval(1)
        )

        XCTAssertEqual(completed?.kind, .completed)
        XCTAssertEqual(completed?.event, completedEvent)
        XCTAssertEqual(repeatedCompleted?.sequence, completed?.sequence)

        let awayEvent = event(outcome: .away, actualDuration: 1_620)
        var awayCoordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )
        let away = awayCoordinator.observe(
            update(state: .waiting, outcome: .away, event: awayEvent),
            enabled: true,
            at: now
        )

        XCTAssertEqual(away?.kind, .away)
        XCTAssertNotEqual(away?.kind, completed?.kind)
        XCTAssertEqual(away?.event?.actualDuration, 1_620)
    }

    func testRecoveredEndEventDoesNotPresentAStaleHUD() {
        let recoveredEvent = event(
            outcome: .completed,
            actualDuration: 2_400,
            deliveryContext: .recovered
        )
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(
                state: .waiting,
                outcome: .completed,
                event: recoveredEvent
            )
        )

        XCTAssertNil(
            coordinator.observe(
                update(
                    state: .waiting,
                    outcome: .completed,
                    event: recoveredEvent
                ),
                enabled: true,
                at: Date(timeIntervalSince1970: 9_000)
            )
        )
    }

    func testDisabledEndEventIsConsumedWithoutPresentingLater() {
        let endEvent = event(outcome: .away, actualDuration: 1_620)
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )
        let endUpdate = update(
            state: .waiting,
            outcome: .away,
            event: endEvent
        )

        XCTAssertNil(
            coordinator.observe(
                endUpdate,
                enabled: false,
                at: Date(timeIntervalSince1970: 9_100)
            )
        )
        XCTAssertNil(
            coordinator.observe(
                endUpdate,
                enabled: true,
                at: Date(timeIntervalSince1970: 9_101)
            )
        )
    }

    func testConfiguredHUDDurationControlsDismissal() {
        let now = Date(timeIntervalSince1970: 9_200)
        var configuration = SessionConfiguration.default
        configuration.hudDuration = .long
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )

        let presentation = coordinator.observe(
            update(state: .running),
            enabled: true,
            at: now,
            configuration: configuration
        )

        XCTAssertEqual(
            presentation?.dismissAt,
            now.addingTimeInterval(SessionHUDDuration.long.seconds)
        )
    }

    private func update(
        state: SessionState,
        remaining: TimeInterval? = nil,
        outcome: SessionOutcome? = nil,
        event: SessionEvent? = nil
    ) -> SessionUpdate {
        SessionUpdate(
            state: state,
            remaining: remaining,
            outcome: outcome,
            event: event
        )
    }

    private func event(
        outcome: SessionOutcome,
        actualDuration: TimeInterval,
        deliveryContext: SessionDeliveryContext = .live
    ) -> SessionEvent {
        let startedAt = Date(timeIntervalSince1970: 8_000)
        return SessionEvent(
            id: UUID(),
            outcome: outcome,
            startedAt: startedAt,
            endedAt: startedAt.addingTimeInterval(actualDuration),
            actualDuration: actualDuration,
            startMode: .manual,
            continuity: outcome == .away ? .awayGraceEnded : .uninterrupted,
            deliveryContext: deliveryContext
        )
    }
}
