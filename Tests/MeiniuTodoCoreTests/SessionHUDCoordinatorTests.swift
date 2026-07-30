import XCTest
@testable import MeiniuTodoCore

final class SessionHUDCoordinatorTests: XCTestCase {
    func testEnteringRunningPresentsStartedHUDOnce() {
        let now = Date(timeIntervalSince1970: 1_000)
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting),
            duration: 1.8
        )

        let presentation = coordinator.observe(
            update(state: .running, remaining: 2_400),
            enabled: true,
            at: now
        )

        XCTAssertEqual(presentation?.kind, .started)
        XCTAssertEqual(presentation?.dismissAt, now.addingTimeInterval(1.8))
        XCTAssertEqual(
            coordinator.observe(
                update(state: .running, remaining: 2_399),
                enabled: true,
                at: now.addingTimeInterval(1)
            )?.sequence,
            presentation?.sequence
        )
    }

    func testCancelledOutcomeReplacesStartedHUD() {
        let startedAt = Date(timeIntervalSince1970: 2_000)
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting)
        )
        let started = coordinator.observe(
            update(state: .running, remaining: 2_400),
            enabled: true,
            at: startedAt
        )

        let cancelled = coordinator.observe(
            update(state: .waiting, outcome: .cancelled),
            enabled: true,
            at: startedAt.addingTimeInterval(0.5)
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
        var coordinator = SessionHUDCoordinator(
            initialUpdate: update(state: .waiting),
            duration: 1.8
        )
        coordinator.observe(
            update(state: .running, remaining: 2_400),
            enabled: true,
            at: now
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
            configuration: SessionConfiguration(activationWindow: 10)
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
                at: now
            )
        )

        let running = engine.handle(
            .advance(to: now.addingTimeInterval(10))
        )
        XCTAssertEqual(
            coordinator.observe(
                running,
                enabled: true,
                at: now.addingTimeInterval(10)
            )?.kind,
            .started
        )
    }

    func testAwayReturnAndCompletionDoNotPresentAdditionalHUDs() {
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
        XCTAssertNil(
            coordinator.observe(
                update(state: .waiting, outcome: .completed),
                enabled: true,
                at: now.addingTimeInterval(2)
            )
        )
    }

    private func update(
        state: SessionState,
        remaining: TimeInterval? = nil,
        outcome: SessionOutcome? = nil
    ) -> SessionUpdate {
        SessionUpdate(
            state: state,
            remaining: remaining,
            outcome: outcome
        )
    }
}
