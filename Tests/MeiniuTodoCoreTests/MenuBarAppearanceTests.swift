import AppKit
import XCTest
@testable import MeiniuTodoCore

final class MenuBarAppearanceTests: XCTestCase {
    func testForegroundColorFollowsMenuBarAppearance() {
        let darkAppearance = try! XCTUnwrap(
            NSAppearance(named: .darkAqua)
        )
        let lightAppearance = try! XCTUnwrap(
            NSAppearance(named: .aqua)
        )

        let darkColor = MenuBarAppearance.foregroundColor(
            for: darkAppearance
        )
        let lightColor = MenuBarAppearance.foregroundColor(
            for: lightAppearance
        )
        let darkRGBColor = try! XCTUnwrap(
            darkColor.usingColorSpace(.deviceRGB)
        )
        let lightRGBColor = try! XCTUnwrap(
            lightColor.usingColorSpace(.deviceRGB)
        )

        XCTAssertGreaterThan(darkRGBColor.redComponent, 0.8)
        XCTAssertGreaterThan(darkRGBColor.greenComponent, 0.8)
        XCTAssertGreaterThan(darkRGBColor.blueComponent, 0.8)
        XCTAssertLessThan(lightRGBColor.redComponent, 0.2)
        XCTAssertLessThan(lightRGBColor.greenComponent, 0.2)
        XCTAssertLessThan(lightRGBColor.blueComponent, 0.2)
    }

    func testDarkApplicationAppearanceWinsOverVibrantLightStatusItem() {
        let darkApplicationAppearance = try! XCTUnwrap(
            NSAppearance(named: .darkAqua)
        )
        let vibrantLightStatusItemAppearance = try! XCTUnwrap(
            NSAppearance(named: .vibrantLight)
        )

        let color = MenuBarAppearance.foregroundColor(
            for: darkApplicationAppearance,
            statusItemAppearance: vibrantLightStatusItemAppearance
        )
        let rgbColor = try! XCTUnwrap(
            color.usingColorSpace(.deviceRGB)
        )

        XCTAssertGreaterThan(rgbColor.redComponent, 0.8)
        XCTAssertGreaterThan(rgbColor.greenComponent, 0.8)
        XCTAssertGreaterThan(rgbColor.blueComponent, 0.8)
    }
}
