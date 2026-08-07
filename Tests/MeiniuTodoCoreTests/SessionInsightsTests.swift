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

    func testDailySummaryAggregatesEventsAndResetsAtDayBoundary() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let firstDay = Date(timeIntervalSince1970: 100)
        let secondDay = Date(timeIntervalSince1970: 24 * 60 * 60 + 100)
        let event = SessionEvent(
            id: UUID(),
            outcome: .completed,
            startedAt: firstDay.addingTimeInterval(-60),
            endedAt: firstDay,
            actualDuration: 60,
            startMode: .manual,
            continuity: .uninterrupted
        )
        var summary = DailySessionSummary(
            dayIdentifier: DailySessionSummary.dayIdentifier(
                for: firstDay,
                calendar: calendar
            )
        )

        XCTAssertTrue(summary.record(event, now: firstDay, calendar: calendar))
        XCTAssertEqual(summary.completedCount, 1)
        XCTAssertEqual(summary.completedDuration, 60)

        summary.roll(to: secondDay, calendar: calendar)
        XCTAssertEqual(summary.completedCount, 0)
        XCTAssertEqual(summary.awayCount, 0)
    }
}
