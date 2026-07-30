import XCTest
@testable import MeiniuTodoCore

final class SessionSettingsTests: XCTestCase {
    func testDefaultSettingsMatchProductDefaults() {
        let configuration = SessionConfiguration.default

        XCTAssertEqual(configuration.duration, 40 * 60)
        XCTAssertEqual(configuration.activationWindow, 60)
        XCTAssertEqual(configuration.awayGracePeriod, 60)
        XCTAssertTrue(configuration.autoStartEnabled)
        XCTAssertTrue(configuration.showsRemainingTime)
        XCTAssertTrue(configuration.showsSessionHUD)
        XCTAssertFalse(configuration.showsAutomaticStartHUD)
        XCTAssertFalse(configuration.endRemindersEnabled)
        XCTAssertEqual(configuration.soundMode, .systemDefault)
        XCTAssertEqual(configuration.soundVolume, 0.55)
        XCTAssertTrue(configuration.showsRecentOutcomeMarker)
        XCTAssertTrue(configuration.showsFinalWarning)
        XCTAssertFalse(configuration.passiveMediaAssistanceEnabled)
        XCTAssertEqual(configuration.hudPosition, .bottom)
        XCTAssertEqual(configuration.hudDuration, .standard)
        XCTAssertEqual(configuration.notificationDelivery, .hud)
    }

    func testNotificationDeliverySelectsExactlyOnePresentationChannel() {
        let notificationCenter = SessionConfiguration.default
            .applying(notificationDelivery: .notificationCenter)
        let hud = notificationCenter.applying(notificationDelivery: .hud)

        XCTAssertEqual(
            notificationCenter.notificationDelivery,
            .notificationCenter
        )
        XCTAssertFalse(notificationCenter.showsSessionHUD)
        XCTAssertTrue(notificationCenter.endRemindersEnabled)
        XCTAssertEqual(hud.notificationDelivery, .hud)
        XCTAssertTrue(hud.showsSessionHUD)
        XCTAssertFalse(hud.endRemindersEnabled)
    }

    func testLegacyNotificationSettingsMigrateToNotificationCenter() {
        let suiteName = "MeiniuTodo.SessionSettingsTests.\(UUID().uuidString)"
        let defaults = try! XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(false, forKey: SessionSettingsKey.showsSessionHUD)
        defaults.set(true, forKey: SessionSettingsKey.endRemindersEnabled)

        let configuration = UserDefaultsSessionSettingsStore(
            defaults: defaults
        ).load()

        XCTAssertEqual(configuration.notificationDelivery, .notificationCenter)
        XCTAssertFalse(configuration.showsSessionHUD)
        XCTAssertTrue(configuration.endRemindersEnabled)
    }

    func testSettingsStoreUsesDefaultsAndPersistsChanges() {
        let suiteName = "MeiniuTodo.SessionSettingsTests.\(UUID().uuidString)"
        let defaults = try! XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSessionSettingsStore(defaults: defaults)

        XCTAssertEqual(
            store.load(),
            SessionConfiguration.default
        )

        let changed = SessionConfiguration(
            duration: 1_200,
            awayGracePeriod: 90,
            activationWindow: 30,
            autoStartEnabled: false,
            showsRemainingTime: false,
            showsSessionHUD: false,
            showsAutomaticStartHUD: true,
            endRemindersEnabled: true,
            soundMode: .meiniuSignature,
            soundVolume: 0.8,
            showsRecentOutcomeMarker: false,
            showsFinalWarning: false,
            passiveMediaAssistanceEnabled: true,
            hudPosition: .top,
            hudDuration: .long,
            notificationDelivery: .notificationCenter
        )
        store.save(changed)

        XCTAssertEqual(store.load(), changed)
    }

    func testSettingsStoreClampsDurationsToApprovedRanges() {
        let suiteName = "MeiniuTodo.SessionSettingsTests.\(UUID().uuidString)"
        let defaults = try! XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = UserDefaultsSessionSettingsStore(defaults: defaults)
        store.save(
            SessionConfiguration(
                duration: 1,
                awayGracePeriod: -10,
                activationWindow: 9_000,
                soundVolume: 2
            )
        )

        let configuration = store.load()

        XCTAssertEqual(configuration.duration, 60)
        XCTAssertEqual(configuration.awayGracePeriod, 10)
        XCTAssertEqual(configuration.activationWindow, 1_800)
        XCTAssertEqual(configuration.soundVolume, 1)
    }

    func testDurationParserAcceptsBareAndExplicitForms() {
        XCTAssertEqual(
            DurationInputParser.parse("45", bareUnit: .minutes),
            .valid(45 * 60)
        )
        XCTAssertEqual(
            DurationInputParser.parse("30", bareUnit: .seconds),
            .valid(30)
        )
        XCTAssertEqual(
            DurationInputParser.parse("45m", bareUnit: .seconds),
            .valid(45 * 60)
        )
        XCTAssertEqual(
            DurationInputParser.parse("1m30s", bareUnit: .minutes),
            .valid(90)
        )
    }

    func testDurationParserRejectsMalformedAndOutOfRangeInput() {
        XCTAssertEqual(
            DurationInputParser.parse("", bareUnit: .minutes),
            .invalid(.empty)
        )
        XCTAssertEqual(
            DurationInputParser.parse("1m30", bareUnit: .minutes),
            .invalid(.malformed)
        )
        XCTAssertEqual(
            DurationInputParser.parseAndValidate(
                "181",
                bareUnit: .minutes,
                in: SessionSettingRange.duration
            ),
            .invalid(.outOfRange)
        )
    }

    func testDurationEditorCommitsValidInputAndRevertsInvalidInput() {
        var editor = DurationSettingEditor(
            value: 40 * 60,
            range: SessionSettingRange.duration
        )

        editor.beginEditing()
        editor.updateDraft("45")
        XCTAssertEqual(editor.commit(), .committed(45 * 60))
        XCTAssertEqual(editor.value, 45 * 60)
        XCTAssertFalse(editor.isEditing)

        editor.beginEditing()
        editor.updateDraft("181")
        XCTAssertEqual(editor.commit(), .rejected(.outOfRange))
        XCTAssertEqual(editor.value, 45 * 60)
        XCTAssertTrue(editor.isEditing)
        XCTAssertEqual(editor.validationError, .outOfRange)

        editor.revert()
        XCTAssertEqual(editor.value, 45 * 60)
        XCTAssertEqual(editor.draft, "45")
        XCTAssertNil(editor.validationError)
        XCTAssertFalse(editor.isEditing)
    }

    func testDurationEditorDoesNotApplyPartialDraftBeforeCommit() {
        var editor = DurationSettingEditor(
            value: 40 * 60,
            range: SessionSettingRange.duration
        )

        editor.beginEditing()
        editor.updateDraft("4")

        XCTAssertEqual(editor.value, 40 * 60)
        XCTAssertNil(editor.validationError)
    }
}
