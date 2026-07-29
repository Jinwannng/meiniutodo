import Foundation

public enum SessionSettingsKey {
    public static let duration = "meiniuTodo.session.duration"
    public static let awayGracePeriod = "meiniuTodo.session.awayGracePeriod"
    public static let activationWindow = "meiniuTodo.session.activationWindow"
    public static let autoStartEnabled = "meiniuTodo.session.autoStartEnabled"
}

public struct UserDefaultsSessionSettingsStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> SessionConfiguration {
        let defaultsConfiguration = SessionConfiguration.default

        return SessionConfiguration(
            duration: storedTimeInterval(
                forKey: SessionSettingsKey.duration,
                default: defaultsConfiguration.duration
            ),
            awayGracePeriod: storedTimeInterval(
                forKey: SessionSettingsKey.awayGracePeriod,
                default: defaultsConfiguration.awayGracePeriod
            ),
            activationWindow: storedTimeInterval(
                forKey: SessionSettingsKey.activationWindow,
                default: defaultsConfiguration.activationWindow
            ),
            autoStartEnabled: storedBool(
                forKey: SessionSettingsKey.autoStartEnabled,
                default: defaultsConfiguration.autoStartEnabled
            )
        )
    }

    public func save(_ configuration: SessionConfiguration) {
        defaults.set(configuration.duration, forKey: SessionSettingsKey.duration)
        defaults.set(
            configuration.awayGracePeriod,
            forKey: SessionSettingsKey.awayGracePeriod
        )
        defaults.set(
            configuration.activationWindow,
            forKey: SessionSettingsKey.activationWindow
        )
        defaults.set(
            configuration.autoStartEnabled,
            forKey: SessionSettingsKey.autoStartEnabled
        )
    }

    private func storedTimeInterval(
        forKey key: String,
        default defaultValue: TimeInterval
    ) -> TimeInterval {
        guard let value = defaults.object(forKey: key) as? NSNumber else {
            return defaultValue
        }

        let interval = value.doubleValue
        return interval.isFinite ? interval : defaultValue
    }

    private func storedBool(
        forKey key: String,
        default defaultValue: Bool
    ) -> Bool {
        guard defaults.object(forKey: key) != nil else {
            return defaultValue
        }
        return defaults.bool(forKey: key)
    }
}
