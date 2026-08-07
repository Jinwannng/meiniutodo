import XCTest
@testable import MeiniuTodoCore

final class SessionHUDPlacementTests: XCTestCase {
    func testPlacementKeepsHUDInsideScreenAndAboveBothBottomInsets() {
        let screenFrame = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let visibleFrame = CGRect(x: 0, y: 70, width: 1440, height: 830)

        let hudFrame = SessionHUDPlacement.frame(
            for: CGSize(width: 340, height: 126),
            screenFrame: screenFrame,
            visibleFrame: visibleFrame
        )

        XCTAssertEqual(hudFrame.midX, screenFrame.midX)
        XCTAssertGreaterThanOrEqual(
            hudFrame.minY,
            screenFrame.minY + SessionHUDPlacement.physicalBottomInset
        )
        XCTAssertGreaterThanOrEqual(
            hudFrame.minY,
            visibleFrame.minY + SessionHUDPlacement.visibleFrameBottomInset
        )
        XCTAssertGreaterThanOrEqual(hudFrame.minY, screenFrame.minY)
        XCTAssertLessThanOrEqual(hudFrame.maxY, screenFrame.maxY)
    }

    func testPlacementClampsCompleteHUDWhenBottomAnchorDoesNotFit() {
        let screenFrame = CGRect(x: 0, y: 0, width: 500, height: 160)
        let visibleFrame = screenFrame

        let hudFrame = SessionHUDPlacement.frame(
            for: CGSize(width: 340, height: 126),
            screenFrame: screenFrame,
            visibleFrame: visibleFrame
        )

        XCTAssertGreaterThanOrEqual(hudFrame.minY, screenFrame.minY)
        XCTAssertLessThanOrEqual(hudFrame.maxY, screenFrame.maxY)
    }

    func testTopPlacementUsesSelectedScreenVisibleFrame() {
        let screenFrame = CGRect(x: 1440, y: -200, width: 1920, height: 1080)
        let visibleFrame = CGRect(x: 1440, y: -200, width: 1920, height: 1055)

        let hudFrame = SessionHUDPlacement.frame(
            for: CGSize(width: 340, height: 126),
            screenFrame: screenFrame,
            visibleFrame: visibleFrame,
            position: .top
        )

        XCTAssertEqual(hudFrame.midX, screenFrame.midX)
        XCTAssertEqual(
            hudFrame.maxY,
            visibleFrame.maxY - SessionHUDPlacement.visibleFrameTopInset
        )
        XCTAssertGreaterThanOrEqual(hudFrame.minY, screenFrame.minY)
        XCTAssertLessThanOrEqual(hudFrame.maxY, screenFrame.maxY)
    }

    func testMotionUsesAStationaryElasticScaleCurve() {
        let profile = SessionHUDMotion.profile

        XCTAssertEqual(profile.scales.first, 0.88)
        XCTAssertGreaterThan(profile.scales[1], 1.05)
        XCTAssertLessThan(profile.scales[2], 1)
        XCTAssertEqual(profile.scales.last, 1)
        XCTAssertEqual(profile.scales.count, profile.keyTimes.count)
        XCTAssertEqual(profile.duration, 0.38)
    }
}
