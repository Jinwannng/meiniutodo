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
        XCTAssertFalse(configuration.endRemindersEnabled)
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
            endRemindersEnabled: true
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
                activationWindow: 9_000
            )
        )

        let configuration = store.load()

        XCTAssertEqual(configuration.duration, 60)
        XCTAssertEqual(configuration.awayGracePeriod, 10)
        XCTAssertEqual(configuration.activationWindow, 1_800)
    }
}
