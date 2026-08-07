import XCTest
@testable import MeiniuTodoCore

final class PassiveEngagementTests: XCTestCase {
    func testOnlyDisplaySleepAssertionSupportsSessionContinuity() {
        XCTAssertTrue(
            PassiveEngagementEvidence(
                preventsUserIdleDisplaySleep: true,
                preventsUserIdleSystemSleep: false
            ).supportsSessionContinuity
        )
        XCTAssertFalse(
            PassiveEngagementEvidence(
                preventsUserIdleDisplaySleep: false,
                preventsUserIdleSystemSleep: true
            ).supportsSessionContinuity
        )
    }
}
