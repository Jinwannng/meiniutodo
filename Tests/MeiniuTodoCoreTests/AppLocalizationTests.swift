import XCTest
@testable import MeiniuTodoCore

final class AppLocalizationTests: XCTestCase {
    func testNotificationDeliverySettingIsLocalized() {
        let english = AppLocalization(language: .english)
        let chinese = AppLocalization(language: .simplifiedChinese)

        XCTAssertEqual(english[.notificationDelivery], "Notifications")
        XCTAssertEqual(
            english.notificationDelivery(.notificationCenter),
            "Notification Center"
        )
        XCTAssertEqual(chinese[.notificationDelivery], "通知方式")
        XCTAssertEqual(
            chinese.notificationDelivery(.notificationCenter),
            "通知中心"
        )
    }

    func testLanguageStoreDefaultsToEnglishAndPersistsSimplifiedChinese() {
        let suiteName = "AppLocalizationTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = UserDefaultsAppLanguageStore(defaults: defaults)

        XCTAssertEqual(store.load(), .english)

        store.save(.simplifiedChinese)

        XCTAssertEqual(store.load(), .simplifiedChinese)
    }

    func testSimplifiedChineseCoversStateDynamicTextAndReminderCopy() {
        let text = AppLocalization(language: .simplifiedChinese)

        XCTAssertEqual(text[.startSession], "开始专注")
        XCTAssertEqual(text.sessionState(.awayGrace), "离开宽限")
        XCTAssertEqual(text.duration(60), "1 分钟")
        XCTAssertEqual(text.inputAge(0.5), "距上次有效输入：不到 1 秒")

        let reminder = text.reminder(.away)
        XCTAssertEqual(reminder.title, "专注因离开而结束")
        XCTAssertEqual(reminder.body, "你未在离开宽限期内返回。")
    }

    func testHUDCopyAndCompactMenuBarCountdownAreLocalized() {
        let english = AppLocalization(language: .english)
        let chinese = AppLocalization(language: .simplifiedChinese)

        XCTAssertEqual(english.menuBarCountdown(remaining: "39:59"), "39:59")
        XCTAssertEqual(chinese.menuBarCountdown(remaining: "39:59"), "39:59")

        XCTAssertEqual(english.sessionHUD(.started).title, "Session Started")
        XCTAssertEqual(
            chinese.sessionHUD(.started).title,
            "专注已开始"
        )
        XCTAssertEqual(
            english.sessionHUD(.cancelled).title,
            "Session Cancelled"
        )
        XCTAssertEqual(
            chinese.sessionHUD(.cancelled).title,
            "专注已取消"
        )
    }

    func testTimingHelpLabelAndNoteAreLocalized() {
        let english = AppLocalization(language: .english)
        let chinese = AppLocalization(language: .simplifiedChinese)

        XCTAssertEqual(english[.timingHelp], "Timing information")
        XCTAssertEqual(chinese[.timingHelp], "计时说明")
        XCTAssertTrue(english[.timingNote].contains("Activation Window"))
        XCTAssertTrue(chinese[.timingNote].contains("启动确认时长"))
    }

    func testCompletedAndAwayCopyUsesActualDurationAndStaysDeclarative() {
        let english = AppLocalization(language: .english)
        let chinese = AppLocalization(language: .simplifiedChinese)

        XCTAssertEqual(
            english.sessionHUD(.completed, actualDuration: 40 * 60).detail,
            "This Session lasted 40 minutes."
        )
        XCTAssertEqual(
            english.sessionHUD(.away, actualDuration: 27 * 60).detail,
            "This Session lasted 27 minutes."
        )
        XCTAssertEqual(
            chinese.sessionHUD(.completed, actualDuration: 40 * 60).detail,
            "本次专注共 40 分钟。"
        )
        XCTAssertEqual(
            chinese.sessionHUD(.away, actualDuration: 27 * 60).detail,
            "本次专注共 27 分钟。"
        )

        XCTAssertEqual(
            chinese.reminder(.completed, actualDuration: 40 * 60).body,
            "本次专注共 40 分钟。"
        )
        XCTAssertEqual(
            chinese.reminder(.away, actualDuration: 27 * 60).body,
            "本次专注因离开结束，共 27 分钟。"
        )
    }

    func testFeedbackSettingsAndRecentMarkerStayLocalized() {
        let english = AppLocalization(language: .english)
        let chinese = AppLocalization(language: .simplifiedChinese)

        XCTAssertEqual(english[.recentOutcomeMarker], "Show recent outcome marker")
        XCTAssertEqual(chinese[.recentOutcomeMarker], "显示最近结果标记")
        XCTAssertEqual(
            english.recentOutcome("Waiting", outcome: .completed),
            "Waiting · Last completed"
        )
        XCTAssertEqual(
            chinese.recentOutcome("等待", outcome: .away),
            "等待 · 上次因离开结束"
        )
        XCTAssertEqual(english[.soundMode], "Sound")
        XCTAssertEqual(chinese[.soundMode], "提示音")
        XCTAssertEqual(english[.settingsSectionTiming], "Timing & Menu Bar")
        XCTAssertEqual(chinese[.settingsSectionTiming], "计时与菜单栏")
        XCTAssertEqual(english[.settingsSectionFeedback], "Feedback & Sound")
        XCTAssertEqual(chinese[.settingsSectionFeedback], "提醒与声音")
        XCTAssertEqual(english[.settingsSectionGeneral], "General")
        XCTAssertEqual(chinese[.settingsSectionGeneral], "通用")
        XCTAssertEqual(
            english.soundMode(.systemDefault),
            "System default"
        )
        XCTAssertEqual(
            chinese.soundMode(.off),
            "关闭"
        )
        XCTAssertEqual(
            english.soundMode(.meiniuSignature),
            "Meiniu signature"
        )
        XCTAssertEqual(
            english[.passiveMediaAssistance],
            "Experimental passive-media assistance"
        )
        XCTAssertEqual(
            chinese[.passiveMediaAssistance],
            "实验性被动媒体辅助"
        )
    }

    func testEndCopyRotationIsDeterministicAndFactual() {
        let english = AppLocalization(language: .english)
        let firstSeed = UUID(uuidString: "10000000-0000-0000-0000-000000000000")!
        let secondSeed = UUID(uuidString: "20000000-0000-0000-0000-000000000000")!

        let first = english.sessionHUD(
            .completed,
            actualDuration: 40 * 60,
            continuity: .uninterrupted,
            copySeed: firstSeed
        )
        let repeatedFirst = english.sessionHUD(
            .completed,
            actualDuration: 40 * 60,
            continuity: .uninterrupted,
            copySeed: firstSeed
        )
        let second = english.sessionHUD(
            .completed,
            actualDuration: 40 * 60,
            continuity: .graceRecovered,
            copySeed: secondSeed
        )

        XCTAssertEqual(first, repeatedFirst)
        XCTAssertNotEqual(first.detail, second.detail)
        XCTAssertFalse(first.detail.lowercased().contains("uninterrupted"))
        XCTAssertFalse(second.detail.lowercased().contains("uninterrupted"))
    }

    func testDailySummaryFormattingOmitsZeroAwayAndCancelledCounts() {
        let english = AppLocalization(language: .english)
        let chinese = AppLocalization(language: .simplifiedChinese)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 10_000)

        var summary = DailySessionSummary(
            dayIdentifier: DailySessionSummary.dayIdentifier(
                for: now,
                calendar: calendar
            )
        )

        XCTAssertEqual(english.dailySummary(summary), "Today: no Sessions yet")
        XCTAssertEqual(chinese.dailySummary(summary), "今日暂无专注记录")

        summary.record(
            SessionEvent(
                id: UUID(),
                outcome: .completed,
                startedAt: now.addingTimeInterval(-40 * 60),
                endedAt: now,
                actualDuration: 40 * 60,
                startMode: .manual,
                continuity: .uninterrupted
            ),
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(
            english.dailySummary(summary),
            "Today: 1 completed (40 min)"
        )
        XCTAssertEqual(
            chinese.dailySummary(summary),
            "今日：完成 1 次（40 分钟）"
        )

        summary.record(
            SessionEvent(
                id: UUID(),
                outcome: .away,
                startedAt: now.addingTimeInterval(-10 * 60),
                endedAt: now,
                actualDuration: 10 * 60,
                startMode: .automatic,
                continuity: .uninterrupted
            ),
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(
            english.dailySummary(summary),
            "Today: 1 completed (40 min), 1 away"
        )
        XCTAssertEqual(
            chinese.dailySummary(summary),
            "今日：完成 1 次（40 分钟），离开 1 次"
        )

        summary.record(
            SessionEvent(
                id: UUID(),
                outcome: .cancelled,
                startedAt: now.addingTimeInterval(-5 * 60),
                endedAt: now,
                actualDuration: 5 * 60,
                startMode: .manual,
                continuity: .uninterrupted
            ),
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(
            english.dailySummary(summary),
            "Today: 1 completed (40 min), 1 away, 1 cancelled"
        )
        XCTAssertEqual(
            chinese.dailySummary(summary),
            "今日：完成 1 次（40 分钟），离开 1 次，取消 1 次"
        )
    }
}
