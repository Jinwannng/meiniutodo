import XCTest
@testable import MeiniuTodoCore

final class ActivityDetectorTests: XCTestCase {
    func testRecentInputIsActivity() {
        let now = Date(timeIntervalSince1970: 100)
        let evaluator = ActivityDetectorEvaluator(
            configuration: ActivityDetectorConfiguration(activeInputWindow: 2.5)
        )

        let observation = evaluator.evaluate(
            now: now,
            inputAge: 1.25,
            systemAway: false
        )

        XCTAssertEqual(observation.state, .active)
        XCTAssertEqual(observation.secondsSinceLastInput, 1.25)
        XCTAssertNil(observation.systemSignal)
    }

    func testStaleInputIsWaiting() {
        let evaluator = ActivityDetectorEvaluator(
            configuration: ActivityDetectorConfiguration(activeInputWindow: 2.5)
        )

        let observation = evaluator.evaluate(
            now: Date(timeIntervalSince1970: 100),
            inputAge: 2.51,
            systemAway: false
        )

        XCTAssertEqual(observation.state, .waiting)
    }

    func testLifecycleAwayOverridesRecentInput() {
        let evaluator = ActivityDetectorEvaluator()

        let observation = evaluator.evaluate(
            now: Date(timeIntervalSince1970: 100),
            inputAge: 0.1,
            systemAway: true,
            signal: .sessionDidResignActive
        )

        XCTAssertEqual(observation.state, .waiting)
        XCTAssertEqual(observation.systemSignal, .sessionDidResignActive)
    }

    func testInvalidInputAgeIsNotActivity() {
        let evaluator = ActivityDetectorEvaluator()

        let negative = evaluator.evaluate(
            now: Date(timeIntervalSince1970: 100),
            inputAge: -1,
            systemAway: false
        )
        let infinite = evaluator.evaluate(
            now: Date(timeIntervalSince1970: 100),
            inputAge: .infinity,
            systemAway: false
        )

        XCTAssertEqual(negative.state, .waiting)
        XCTAssertNil(negative.secondsSinceLastInput)
        XCTAssertEqual(infinite.state, .waiting)
        XCTAssertNil(infinite.secondsSinceLastInput)
    }

    func testQualifyingEventCoverageIsElapsedTimeOnly() {
        let eventTypes = Set(CGEventInputAgeSource.qualifyingEventTypes)

        XCTAssertTrue(eventTypes.contains(.keyDown))
        XCTAssertTrue(eventTypes.contains(.flagsChanged))
        XCTAssertTrue(eventTypes.contains(.mouseMoved))
        XCTAssertTrue(eventTypes.contains(.leftMouseDown))
        XCTAssertTrue(eventTypes.contains(.scrollWheel))
        XCTAssertEqual(
            eventTypes.count,
            CGEventInputAgeSource.qualifyingEventTypes.count,
            "Qualifying event types should not contain redundant queries"
        )
    }
}
