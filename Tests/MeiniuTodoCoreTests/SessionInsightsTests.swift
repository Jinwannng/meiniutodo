import XCTest
@testable import MeiniuTodoCore

final class SessionInsightsTests: XCTestCase {
    func testActivityStreakSurvivesShortInputGapAndEndsAtAwayGrace() {
        let start = Date(timeIntervalSince1970: 100)
        var tracker = ActivityStreakTracker()

        _ = tracker.observe(
            ActivityObservation(
                state: .active,
                observedAt: start,
                secondsSinceLastInput: 0
            ),
            awayGracePeriod: 10
        )
        let shortGap = tracker.observe(
            ActivityObservation(
                state: .waiting,
                observedAt: start.addingTimeInterval(9),
                secondsSinceLastInput: 9
            ),
            awayGracePeriod: 10
        )
        let ended = tracker.observe(
            ActivityObservation(
                state: .waiting,
                observedAt: start.addingTimeInterval(10),
                secondsSinceLastInput: 10
            ),
            awayGracePeriod: 10
        )

        XCTAssertEqual(shortGap?.duration(at: start.addingTimeInterval(9)), 9)
        XCTAssertNil(ended)
    }

    func testSystemAwayEndsActivityStreakImmediately() {
        let start = Date(timeIntervalSince1970: 100)
        var tracker = ActivityStreakTracker()
        _ = tracker.observe(
            ActivityObservation(
                state: .active,
                observedAt: start,
                secondsSinceLastInput: 0
            ),
            awayGracePeriod: 60
        )

        let ended = tracker.observe(
            ActivityObservation(
                state: .waiting,
                observedAt: start.addingTimeInterval(5),
                secondsSinceLastInput: 0,
                systemSignal: .sessionDidResignActive
            ),
            awayGracePeriod: 60
        )

        XCTAssertNil(ended)
    }

    func testAwayReturnReceiptConsumesOnceAndExpiresAfterTwelveHours() {
        let endedAt = Date(timeIntervalSince1970: 100)
        let receipt = AwayReturnReceipt(
            eventID: UUID(),
            endedAt: endedAt,
            actualDuration: 27 * 60,
            deliveryContext: .live
        )

        XCTAssertTrue(
            receipt.isEligible(at: endedAt.addingTimeInterval(12 * 60 * 60))
        )
        XCTAssertFalse(
            receipt.isEligible(
                at: endedAt.addingTimeInterval(12 * 60 * 60 + 1)
            )
        )
    }
}
