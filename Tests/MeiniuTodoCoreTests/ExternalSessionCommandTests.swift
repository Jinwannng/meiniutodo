import XCTest
@testable import MeiniuTodoCore

final class ExternalSessionCommandTests: XCTestCase {
    func testParsesSupportedCommandsAndRejectsInvalidInput() {
        XCTAssertEqual(command("meiniutodo://start"), .start)
        XCTAssertEqual(command("meiniutodo://stop"), .stop)
        XCTAssertEqual(command("meiniutodo://toggle"), .toggle)
        XCTAssertEqual(command("meiniutodo://show"), .show)
        XCTAssertEqual(
            command("meiniutodo://extend?minutes=5"),
            .extend(minutes: 5)
        )
        XCTAssertNil(command("meiniutodo://extend?minutes=30"))
        XCTAssertNil(command("meiniutodo://extend?minutes=5&minutes=10"))
        XCTAssertNil(command("meiniutodo://start?minutes=5"))
        XCTAssertNil(command("meiniutodo://start/path"))
        XCTAssertNil(command("https://start"))
        XCTAssertNil(command("meiniutodo://unknown"))
    }

    private func command(_ value: String) -> ExternalSessionCommand? {
        URL(string: value).flatMap(ExternalSessionCommand.init(url:))
    }
}
