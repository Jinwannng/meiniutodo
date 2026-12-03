import AppKit
import MeiniuTodoCore
import SwiftUI
import XCTest
@testable import MeiniuTodo

final class MenuBarPanelLayoutTests: XCTestCase {
    func testTimingFitsContentInBothLanguages() async throws {
        try await MainActor.run {
            for language in [AppLanguage.english, .simplifiedChinese] {
                try withPanel(language: language) { session, panel, host in
                    let idleSize = host.view.fittingSize
                    XCTAssertEqual(idleSize.width, 340, accuracy: 1)
                    XCTAssertLessThan(idleSize.height, 300)

                    session.start()
                    RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                    host.view.layoutSubtreeIfNeeded()
                    let runningSize = host.view.fittingSize
                    XCTAssertGreaterThan(runningSize.height, idleSize.height)
                    XCTAssertLessThan(runningSize.height, 360)

                    panel.selectedTab = .activity
                    RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                    host.view.layoutSubtreeIfNeeded()
                    let activitySize = host.view.fittingSize
                    XCTAssertEqual(activitySize.width, runningSize.width, accuracy: 1)
                    XCTAssertLessThan(activitySize.height, 240)

                    panel.selectedTab = .settings
                    RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                    host.view.layoutSubtreeIfNeeded()
                    let settingsSize = host.view.fittingSize
                    XCTAssertGreaterThan(settingsSize.height, runningSize.height)
                    XCTAssertGreaterThan(settingsSize.height, 300)
                    XCTAssertGreaterThan(settingsSize.height - activitySize.height, 80)
                    XCTAssertEqual(settingsSize.width, runningSize.width, accuracy: 1)

                    panel.selectedTab = .timing
                    RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                    host.view.layoutSubtreeIfNeeded()
                    XCTAssertEqual(host.view.fittingSize.height, runningSize.height, accuracy: 1)
                }
            }
        }
    }

    @MainActor
    private func withPanel(
        language: AppLanguage,
        check: (SessionModel, MenuBarPanelModel, NSHostingController<MenuBarPanelView>) -> Void
    ) throws {
        _ = NSApplication.shared
        let suite = "MeiniuTodo.PanelLayoutTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = SessionModel(
            settingsStore: .init(defaults: defaults),
            sessionStore: .init(defaults: defaults),
            recentOutcomeStore: .init(defaults: defaults),
            returnReceiptStore: .init(defaults: defaults),
            dailySummaryStore: .init(defaults: defaults),
            reminderCoordinator: .init(client: SilentReminderClient())
        )
        let languageModel = AppLanguageModel(store: .init(defaults: defaults))
        languageModel.select(language)
        let panel = MenuBarPanelModel()
        let host = NSHostingController(rootView: MenuBarPanelView(
            sessionModel: session,
            activityModel: ActivityModel(),
            panelModel: panel,
            languageModel: languageModel
        ))
        host.sizingOptions = [.preferredContentSize]
        check(session, panel, host)
    }
}

private struct SilentReminderClient: SessionReminderClient {
    func authorizationStatus() async -> ReminderAuthorizationStatus { .denied }
    func requestAuthorization() async -> ReminderAuthorizationStatus { .denied }
    func deliver(_ reminder: SessionEndReminder) async {}
}
