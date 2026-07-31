import XCTest
@testable import MeiniuTodo

final class MenuBarPanelLayoutTests: XCTestCase {
    func testTabContentHeightsStayCompactAndDistinct() {
        XCTAssertLessThan(
            MenuBarPanelLayout.contentHeight(for: .timing),
            MenuBarPanelLayout.contentHeight(for: .settings)
        )
        XCTAssertLessThan(
            MenuBarPanelLayout.contentHeight(for: .activity),
            MenuBarPanelLayout.contentHeight(for: .settings)
        )
        XCTAssertEqual(MenuBarPanelLayout.width, 300)
    }

    func testPanelHeightIncludesStateDependentRows() {
        let base = MenuBarPanelLayout.panelHeight(
            for: .timing,
            isRunning: false,
            hasLastOutcome: false
        )
        let running = MenuBarPanelLayout.panelHeight(
            for: .timing,
            isRunning: true,
            hasLastOutcome: false
        )
        let withOutcome = MenuBarPanelLayout.panelHeight(
            for: .timing,
            isRunning: false,
            hasLastOutcome: true
        )

        XCTAssertEqual(running - base, 42)
        XCTAssertEqual(withOutcome - base, 22)
    }

    func testSizeKeepsWidthFixedWhileHeightFollowsTab() {
        let timing = MenuBarPanelLayout.size(
            for: .timing,
            isRunning: false,
            hasLastOutcome: false
        )
        let settings = MenuBarPanelLayout.size(
            for: .settings,
            isRunning: false,
            hasLastOutcome: false
        )

        XCTAssertEqual(timing.width, 300)
        XCTAssertEqual(settings.width, 300)
        XCTAssertLessThan(timing.height, settings.height)
    }
}
