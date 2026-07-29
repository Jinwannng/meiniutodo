import XCTest
@testable import MeiniuTodoCore

final class SessionEngineTests: XCTestCase {
    func testManualStartBeginsRunningWithDefaultDuration() {
        var engine = SessionEngine()
        let start = Date(timeIntervalSince1970: 100)

        let update = engine.handle(.start(at: start))

        XCTAssertEqual(update.state, .running)
        XCTAssertEqual(update.remaining, 40 * 60)
        XCTAssertNil(update.outcome)
    }

    func testReachingDeadlineCompletesOnceAndReturnsToWaiting() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))

        let completion = engine.handle(.advance(to: start.addingTimeInterval(60)))

        XCTAssertEqual(completion.state, .waiting)
        XCTAssertNil(completion.remaining)
        XCTAssertEqual(completion.outcome, .completed)

        let afterCompletion = engine.handle(
            .advance(to: start.addingTimeInterval(61))
        )

        XCTAssertEqual(afterCompletion.state, .waiting)
        XCTAssertNil(afterCompletion.outcome)
    }

    func testManualStopCancelsRunningSessionWithoutCompletion() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))

        let cancellation = engine.handle(
            .stop(at: start.addingTimeInterval(10))
        )

        XCTAssertEqual(cancellation.state, .waiting)
        XCTAssertNil(cancellation.remaining)
        XCTAssertEqual(cancellation.outcome, .cancelled)

        let afterCancellation = engine.handle(
            .advance(to: start.addingTimeInterval(61))
        )

        XCTAssertEqual(afterCancellation.state, .waiting)
        XCTAssertNil(afterCancellation.outcome)
    }

    func testAdvanceReportsRemainingTimeUntilDeadline() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))

        let update = engine.handle(
            .advance(to: start.addingTimeInterval(15))
        )

        XCTAssertEqual(update.state, .running)
        XCTAssertEqual(update.remaining, 45)
        XCTAssertNil(update.outcome)
    }

    func testDeadlineWinsWhenStopArrivesAtTheExactBoundary() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))

        let update = engine.handle(
            .stop(at: start.addingTimeInterval(60))
        )

        XCTAssertEqual(update.state, .waiting)
        XCTAssertEqual(update.outcome, .completed)
    }

    func testStartingWhileRunningKeepsTheOriginalDeadline() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))

        let update = engine.handle(
            .start(at: start.addingTimeInterval(10))
        )

        XCTAssertEqual(update.state, .running)
        XCTAssertEqual(update.remaining, 50)
        XCTAssertNil(update.outcome)
    }
}
