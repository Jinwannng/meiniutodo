import XCTest
@testable import MeiniuTodoCore

final class SessionSettingsTests: XCTestCase {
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
            autoStartEnabled: false
        )
        store.save(changed)

        XCTAssertEqual(store.load(), changed)
    }
}
