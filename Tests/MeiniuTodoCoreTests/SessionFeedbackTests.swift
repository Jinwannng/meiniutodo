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

    func testStartSoundCueFollowsStartModeAndSoundMode() {
        let signatureConfig = SessionConfiguration(soundMode: .meiniuSignature)
        let systemConfig = SessionConfiguration(soundMode: .systemDefault)
        let offConfig = SessionConfiguration(soundMode: .off)

        XCTAssertEqual(
            SessionFeedbackPolicy.startSoundCue(
                for: .manual,
                configuration: signatureConfig
            ),
            .startedManual
        )
        XCTAssertEqual(
            SessionFeedbackPolicy.startSoundCue(
                for: .automatic,
                configuration: signatureConfig
            ),
            .startedAutomatic
        )
        XCTAssertEqual(
            SessionFeedbackPolicy.startSoundCue(
                for: .manual,
                configuration: systemConfig
            ),
            .startedManual
        )
        XCTAssertEqual(
            SessionFeedbackPolicy.startSoundCue(
                for: .automatic,
                configuration: systemConfig
            ),
            .startedAutomatic
        )
        XCTAssertNil(
            SessionFeedbackPolicy.startSoundCue(
                for: .manual,
                configuration: offConfig
            )
        )
        XCTAssertNil(
            SessionFeedbackPolicy.startSoundCue(
                for: .automatic,
                configuration: offConfig
            )
        )
    }

    func testUninterruptedCompletionGetsStrongSignalAndDefaultSoundInNotificationCenter() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let configuration = SessionConfiguration(
            endRemindersEnabled: true,
            soundMode: .systemDefault,
            notificationDelivery: .notificationCenter
        )

        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: configuration
        )

        XCTAssertEqual(decision.hudKind, .completed)
        XCTAssertEqual(decision.intensity, .strongest)
        XCTAssertEqual(decision.reminder, .completed)
        XCTAssertEqual(decision.sound, .default)
        XCTAssertFalse(decision.playsSignatureSound)
        XCTAssertNil(decision.soundCue)
        XCTAssertEqual(decision.marker, .completed)
    }

    func testSystemDefaultInHUDModeProducesLocalCompletionSoundCue() {
        let strongEvent = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let mediumEvent = makeEvent(
            outcome: .completed,
            continuity: .graceRecovered
        )
        let hudConfig = SessionConfiguration(
            showsSessionHUD: true,
            endRemindersEnabled: false,
            soundMode: .systemDefault,
            notificationDelivery: .hud
        )

        let strongDecision = SessionFeedbackPolicy.decision(
            for: strongEvent,
            configuration: hudConfig
        )
        let mediumDecision = SessionFeedbackPolicy.decision(
            for: mediumEvent,
            configuration: hudConfig
        )

        XCTAssertEqual(strongDecision.sound, .none)
        XCTAssertFalse(strongDecision.playsSignatureSound)
        XCTAssertEqual(strongDecision.soundCue, .completedStrong)

        XCTAssertEqual(mediumDecision.sound, .none)
        XCTAssertFalse(mediumDecision.playsSignatureSound)
        XCTAssertEqual(mediumDecision.soundCue, .completedMedium)
    }

    func testGraceRecoveredCompletionIsMediumAndDoesNotClaimUninterrupted() {
        let event = makeEvent(
            outcome: .completed,
            continuity: .graceRecovered
        )
        let decision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(
                endRemindersEnabled: true,
                soundMode: .systemDefault
            )
        )

        XCTAssertEqual(decision.intensity, .medium)
        XCTAssertEqual(decision.marker, .completed)
        XCTAssertEqual(decision.sound, .default)
        XCTAssertNil(decision.soundCue)
    }

    func testSignatureModeUsesLocalCompletionCuesInsteadOfNotificationSound() {
        let strongEvent = makeEvent(
            outcome: .completed,
            continuity: .uninterrupted
        )
        let mediumEvent = makeEvent(
            outcome: .completed,
            continuity: .graceRecovered
        )
        let config = SessionConfiguration(
            endRemindersEnabled: true,
            soundMode: .meiniuSignature
        )

        let strongDecision = SessionFeedbackPolicy.decision(
            for: strongEvent,
            configuration: config
        )
        let mediumDecision = SessionFeedbackPolicy.decision(
            for: mediumEvent,
            configuration: config
        )

        XCTAssertEqual(strongDecision.sound, .none)
        XCTAssertTrue(strongDecision.playsSignatureSound)
        XCTAssertEqual(strongDecision.soundCue, .completedStrong)

        XCTAssertEqual(mediumDecision.sound, .none)
        XCTAssertTrue(mediumDecision.playsSignatureSound)
        XCTAssertEqual(mediumDecision.soundCue, .completedMedium)
    }

    func testAwayRemainsSilentAcrossAllSoundModesWhileRemainingVisible() {
        let event = makeEvent(
            outcome: .away,
            continuity: .awayGraceEnded
        )

        for mode in SessionSoundMode.allCases {
            let decision = SessionFeedbackPolicy.decision(
                for: event,
                configuration: SessionConfiguration(
                    endRemindersEnabled: true,
                    soundMode: mode
                )
            )

            XCTAssertEqual(decision.hudKind, .away)
            XCTAssertEqual(decision.intensity, .muted)
            XCTAssertEqual(decision.reminder, .away)
            XCTAssertEqual(decision.sound, .none)
            XCTAssertFalse(decision.playsSignatureSound)
            XCTAssertNil(decision.soundCue)
            XCTAssertEqual(decision.marker, .away)
        }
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
        XCTAssertFalse(decision.playsSignatureSound)
        XCTAssertNil(decision.soundCue)
        XCTAssertNil(decision.marker)
    }

    func testCancelledEventEmitsCancelledCueOnlyWhenSoundIsEnabled() {
        let event = makeEvent(
            outcome: .cancelled,
            continuity: .uninterrupted
        )

        let signatureDecision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(soundMode: .meiniuSignature)
        )
        XCTAssertEqual(signatureDecision.hudKind, .cancelled)
        XCTAssertEqual(signatureDecision.intensity, .neutral)
        XCTAssertNil(signatureDecision.reminder)
        XCTAssertEqual(signatureDecision.sound, .none)
        XCTAssertTrue(signatureDecision.playsSignatureSound)
        XCTAssertEqual(signatureDecision.soundCue, .cancelled)
        XCTAssertNil(signatureDecision.marker)

        let systemDecision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(soundMode: .systemDefault)
        )
        XCTAssertEqual(systemDecision.sound, .none)
        XCTAssertFalse(systemDecision.playsSignatureSound)
        XCTAssertEqual(systemDecision.soundCue, .cancelled)

        let offDecision = SessionFeedbackPolicy.decision(
            for: event,
            configuration: SessionConfiguration(soundMode: .off)
        )
        XCTAssertEqual(offDecision.sound, .none)
        XCTAssertFalse(offDecision.playsSignatureSound)
        XCTAssertNil(offDecision.soundCue)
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
