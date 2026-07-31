import XCTest
@testable import MeiniuTodo

final class MenuBarPanelLayoutTests: XCTestCase {
    func testAllTabsShareOneStableContentHeight() {
        let heights = MenuBarPanelTab.allCases.map {
            MenuBarPanelLayout.contentHeight(for: $0)
        }

        XCTAssertEqual(Set(heights).count, 1)
        XCTAssertEqual(heights.first, 270)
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

    func testSizeDoesNotChangeWhenSwitchingTabs() {
        for isRunning in [false, true] {
            for hasLastOutcome in [false, true] {
                let sizes = MenuBarPanelTab.allCases.map {
                    MenuBarPanelLayout.size(
                        for: $0,
                        isRunning: isRunning,
                        hasLastOutcome: hasLastOutcome
                    )
                }

                XCTAssertEqual(Set(sizes.map(\.width)), [300])
                XCTAssertEqual(Set(sizes.map(\.height)).count, 1)
            }
        }
    }
}
