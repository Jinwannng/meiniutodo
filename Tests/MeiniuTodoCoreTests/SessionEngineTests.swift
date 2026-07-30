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
        XCTAssertEqual(completion.event?.outcome, .completed)
        XCTAssertEqual(completion.event?.actualDuration, 60)
        XCTAssertEqual(completion.event?.continuity, .uninterrupted)
        XCTAssertEqual(completion.event?.deliveryContext, .live)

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

    func testExtendingRunningSessionMovesOnlyItsSessionDeadline() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))

        let extended = engine.handle(
            .extend(by: 5 * 60, at: start.addingTimeInterval(30))
        )
        let originalDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(60))
        )
        let completion = engine.handle(
            .advance(to: start.addingTimeInterval(360))
        )

        XCTAssertEqual(extended.remaining, 330)
        XCTAssertEqual(originalDeadline.state, .running)
        XCTAssertEqual(completion.outcome, .completed)
        XCTAssertEqual(completion.event?.actualDuration, 360)
    }

    func testExtensionCapsTotalSessionAtOneHundredEightyMinutes() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 179 * 60)
        )
        _ = engine.handle(.start(at: start))

        let extended = engine.handle(.extend(by: 10 * 60, at: start))

        XCTAssertEqual(extended.remaining, 180 * 60)
    }

    func testExtensionDoesNotMoveAwayDeadline() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 60,
                awayGracePeriod: 10
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(5))
        )
        _ = engine.handle(
            .extend(by: 10 * 60, at: start.addingTimeInterval(6))
        )

        let ended = engine.handle(
            .advance(to: start.addingTimeInterval(15))
        )

        XCTAssertEqual(ended.outcome, .away)
    }

    func testReturningBeforeAwayDeadlineKeepsOriginalSession() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))

        let away = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )
        let duringGrace = engine.handle(
            .advance(to: start.addingTimeInterval(60))
        )
        let returned = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(80))
        )

        XCTAssertEqual(away.state, .awayGrace)
        XCTAssertEqual(away.remaining, 90)
        XCTAssertEqual(duringGrace.state, .awayGrace)
        XCTAssertEqual(duringGrace.remaining, 60)
        XCTAssertEqual(returned.state, .running)
        XCTAssertEqual(returned.remaining, 40)
    }

    func testAwayDeadlineEndsSessionWithAwayOutcome() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let beforeDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(89))
        )
        let atDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(90))
        )
        let afterDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(91))
        )

        XCTAssertEqual(beforeDeadline.state, .awayGrace)
        XCTAssertEqual(beforeDeadline.remaining, 31)
        XCTAssertEqual(atDeadline.state, .waiting)
        XCTAssertEqual(atDeadline.outcome, .away)
        XCTAssertEqual(atDeadline.event?.actualDuration, 90)
        XCTAssertEqual(atDeadline.event?.continuity, .awayGraceEnded)
        XCTAssertNil(afterDeadline.outcome)
    }

    func testSessionDeadlineWinsAnExactAwayDeadlineTie() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 90,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let update = engine.handle(
            .advance(to: start.addingTimeInterval(90))
        )

        XCTAssertEqual(update.state, .waiting)
        XCTAssertEqual(update.outcome, .completed)
        XCTAssertEqual(update.event?.actualDuration, 90)
        XCTAssertEqual(update.event?.continuity, .awayGraceEnded)
    }

    func testReturningAtAwayDeadlineEndsSessionBeforeItCanRestore() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let update = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(90))
        )

        XCTAssertEqual(update.state, .waiting)
        XCTAssertEqual(update.outcome, .away)
    }

    func testSystemAwayAndReturnUseTheSameAwayGraceRule() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))

        let away = engine.handle(
            .systemAway(at: start.addingTimeInterval(30))
        )
        let returned = engine.handle(
            .systemAvailable(
                isActive: true,
                at: start.addingTimeInterval(80)
            )
        )

        XCTAssertEqual(away.state, .awayGrace)
        XCTAssertEqual(away.remaining, 90)
        XCTAssertEqual(returned.state, .running)
        XCTAssertEqual(returned.remaining, 40)
    }

    func testChangingAwayGraceDuringSessionAppliesToTheNextSessionOnly() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )

        let changed = engine.handle(
            .settingsChanged(
                configuration: SessionConfiguration(
                    duration: 120,
                    awayGracePeriod: 10
                ),
                at: start.addingTimeInterval(40)
            )
        )
        let beforeOriginalDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(89))
        )
        let originalAwayDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(90))
        )

        _ = engine.handle(.start(at: start.addingTimeInterval(100)))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(110))
        )
        let nextSessionAwayDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(120))
        )

        XCTAssertEqual(changed.state, .awayGrace)
        XCTAssertEqual(beforeOriginalDeadline.state, .awayGrace)
        XCTAssertEqual(originalAwayDeadline.outcome, .away)
        XCTAssertEqual(nextSessionAwayDeadline.outcome, .away)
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
        XCTAssertEqual(update.event?.actualDuration, 60)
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

    func testChangingDurationDuringSessionAppliesToTheNextSessionOnly() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 120)
        )
        _ = engine.handle(.start(at: start))

        _ = engine.handle(
            .settingsChanged(
                configuration: SessionConfiguration(duration: 300),
                at: start.addingTimeInterval(10)
            )
        )
        let currentSession = engine.handle(
            .advance(to: start.addingTimeInterval(20))
        )
        _ = engine.handle(.stop(at: start.addingTimeInterval(21)))
        let nextSession = engine.handle(
            .start(at: start.addingTimeInterval(30))
        )

        XCTAssertEqual(currentSession.remaining, 100)
        XCTAssertEqual(nextSession.remaining, 300)
    }

    func testCompletedAfterGraceRecoveryRecordsNeutralContinuityMetadata() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 60
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )
        _ = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(40))
        )

        let completion = engine.handle(
            .advance(to: start.addingTimeInterval(120))
        )

        XCTAssertEqual(completion.outcome, .completed)
        XCTAssertEqual(completion.event?.actualDuration, 120)
        XCTAssertEqual(completion.event?.continuity, .graceRecovered)
    }

    func testCancellationEventUsesObservedElapsedDuration() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 120)
        )
        _ = engine.handle(.start(at: start))

        let cancellation = engine.handle(
            .stop(at: start.addingTimeInterval(17))
        )

        XCTAssertEqual(cancellation.event?.outcome, .cancelled)
        XCTAssertEqual(cancellation.event?.actualDuration, 17)
    }

    func testHidingCountdownDoesNotChangeActiveSessionBehavior() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 120)
        )
        _ = engine.handle(.start(at: start))

        var hiddenCountdownConfiguration = engine.configuration
        hiddenCountdownConfiguration.showsRemainingTime = false
        let update = engine.handle(
            .settingsChanged(
                configuration: hiddenCountdownConfiguration,
                at: start.addingTimeInterval(20)
            )
        )

        XCTAssertEqual(update.state, .running)
        XCTAssertEqual(update.remaining, 100)
        XCTAssertNil(update.outcome)
    }

    func testFirstActiveObservationBeginsQualification() {
        let now = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(activationWindow: 60)
        )

        let update = engine.handle(
            .activity(isActive: true, at: now)
        )

        XCTAssertEqual(update.state, .qualifying)
        XCTAssertNil(update.remaining)
        XCTAssertNil(update.outcome)
    }

    func testPassiveEngagementCannotBeginQualification() {
        let now = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(activationWindow: 60)
        )

        let update = engine.handle(
            .passiveEngagement(isPresent: true, at: now)
        )

        XCTAssertEqual(update.state, .waiting)
        XCTAssertNil(update.remaining)
        XCTAssertNil(update.outcome)
    }

    func testPassiveEngagementSupportsOnlyAnExistingSession() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 60,
                awayGracePeriod: 10
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(5))
        )

        let supported = engine.handle(
            .passiveEngagement(
                isPresent: true,
                at: start.addingTimeInterval(8)
            )
        )
        let completion = engine.handle(
            .advance(to: start.addingTimeInterval(60))
        )

        XCTAssertEqual(supported.state, .running)
        XCTAssertEqual(completion.outcome, .completed)
        XCTAssertEqual(completion.event?.continuity, .passiveSupported)
    }

    func testSystemAwayOverridesPassiveEngagement() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 60,
                awayGracePeriod: 10
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .passiveEngagement(
                isPresent: true,
                at: start.addingTimeInterval(5)
            )
        )

        let locked = engine.handle(
            .systemAway(at: start.addingTimeInterval(6))
        )
        let ended = engine.handle(
            .advance(to: start.addingTimeInterval(16))
        )

        XCTAssertEqual(locked.state, .awayGrace)
        XCTAssertEqual(ended.outcome, .away)
        XCTAssertEqual(ended.event?.continuity, .awayGraceEnded)
    }

    func testAwayGraceStartsWhenPassiveSupportDisappears() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 60,
                awayGracePeriod: 10
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .passiveEngagement(
                isPresent: true,
                at: start.addingTimeInterval(19)
            )
        )

        let supportEnded = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(20))
        )
        let stillInGrace = engine.handle(
            .advance(to: start.addingTimeInterval(29))
        )
        let ended = engine.handle(
            .advance(to: start.addingTimeInterval(30))
        )

        XCTAssertEqual(supportEnded.state, .awayGrace)
        XCTAssertEqual(stillInGrace.state, .awayGrace)
        XCTAssertEqual(ended.outcome, .away)
    }

    func testSustainedActivityStartsSessionAtQualificationDeadline() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                activationWindow: 60
            )
        )
        _ = engine.handle(.activity(isActive: true, at: start))

        let beforeDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(59))
        )
        let atDeadline = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(60))
        )

        XCTAssertEqual(beforeDeadline.state, .qualifying)
        XCTAssertNil(beforeDeadline.remaining)
        XCTAssertEqual(atDeadline.state, .running)
        XCTAssertEqual(atDeadline.remaining, 120)
        XCTAssertNil(atDeadline.outcome)
    }

    func testActivityBreakBeforeDeadlineResetsQualification() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(activationWindow: 60)
        )
        _ = engine.handle(.activity(isActive: true, at: start))

        let reset = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(30))
        )
        let newQualification = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(31))
        )
        let beforeNewDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(90))
        )

        XCTAssertEqual(reset.state, .waiting)
        XCTAssertEqual(newQualification.state, .qualifying)
        XCTAssertEqual(beforeNewDeadline.state, .qualifying)
    }

    func testChangingActivationWindowRestartsQualification() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                activationWindow: 60
            )
        )
        _ = engine.handle(.activity(isActive: true, at: start))
        _ = engine.handle(.advance(to: start.addingTimeInterval(30)))

        let changed = engine.handle(
            .settingsChanged(
                configuration: SessionConfiguration(
                    duration: 120,
                    activationWindow: 120
                ),
                at: start.addingTimeInterval(30)
            )
        )
        let beforeNewDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(149))
        )
        let atNewDeadline = engine.handle(
            .advance(to: start.addingTimeInterval(150))
        )

        XCTAssertEqual(changed.state, .qualifying)
        XCTAssertEqual(beforeNewDeadline.state, .qualifying)
        XCTAssertEqual(atNewDeadline.state, .running)
    }

    func testDisabledAutoStartSkipsQualificationButKeepsManualStart() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(autoStartEnabled: false)
        )

        let activity = engine.handle(.activity(isActive: true, at: start))
        let afterWindow = engine.handle(
            .advance(to: start.addingTimeInterval(60))
        )
        let manualStart = engine.handle(
            .start(at: start.addingTimeInterval(61))
        )

        XCTAssertEqual(activity.state, .waiting)
        XCTAssertEqual(afterWindow.state, .waiting)
        XCTAssertEqual(manualStart.state, .running)
    }

    func testCompletionSuppressesAutoStartUntilActivityBreaks() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 5,
                activationWindow: 10
            )
        )
        _ = engine.handle(.activity(isActive: true, at: start))
        _ = engine.handle(.advance(to: start.addingTimeInterval(10)))

        let completion = engine.handle(
            .advance(to: start.addingTimeInterval(15))
        )
        let continuousActivity = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(16))
        )
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(17))
        )
        let rearmedActivity = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(18))
        )

        XCTAssertEqual(completion.outcome, .completed)
        XCTAssertEqual(continuousActivity.state, .waiting)
        XCTAssertEqual(rearmedActivity.state, .qualifying)
    }

    func testCancellationSuppressesAutoStartUntilActivityBreaks() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 5,
                activationWindow: 10
            )
        )
        _ = engine.handle(.activity(isActive: true, at: start))
        _ = engine.handle(.advance(to: start.addingTimeInterval(10)))

        let cancellation = engine.handle(
            .stop(at: start.addingTimeInterval(12))
        )
        let continuousActivity = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(13))
        )
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(14))
        )
        let rearmedActivity = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(15))
        )

        XCTAssertEqual(cancellation.outcome, .cancelled)
        XCTAssertEqual(continuousActivity.state, .waiting)
        XCTAssertEqual(rearmedActivity.state, .qualifying)
    }

    func testManualStartBypassesSuppressionWhileActivityContinues() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(duration: 60)
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(1))
        )
        _ = engine.handle(
            .stop(at: start.addingTimeInterval(2))
        )
        _ = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(3))
        )

        let manualStart = engine.handle(
            .start(at: start.addingTimeInterval(4))
        )

        XCTAssertEqual(manualStart.state, .running)
        XCTAssertEqual(manualStart.remaining, 60)
    }

    func testAwayEndedSessionRearmsOnNewActivity() {
        let start = Date(timeIntervalSince1970: 100)
        var engine = SessionEngine(
            configuration: SessionConfiguration(
                duration: 120,
                awayGracePeriod: 10
            )
        )
        _ = engine.handle(.start(at: start))
        _ = engine.handle(
            .activity(isActive: false, at: start.addingTimeInterval(10))
        )

        let away = engine.handle(
            .advance(to: start.addingTimeInterval(20))
        )
        let newActivity = engine.handle(
            .activity(isActive: true, at: start.addingTimeInterval(21))
        )

        XCTAssertEqual(away.outcome, .away)
        XCTAssertEqual(newActivity.state, .qualifying)
    }
}
