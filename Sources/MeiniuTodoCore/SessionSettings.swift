import Foundation

public enum SessionSettingRange {
    public static let duration: ClosedRange<TimeInterval> = 60...(180 * 60)
    public static let activationWindow: ClosedRange<TimeInterval> = 10...(30 * 60)
    public static let awayGracePeriod: ClosedRange<TimeInterval> = 10...(30 * 60)
}

public extension SessionConfiguration {
    func validated() -> Self {
        var configuration = self
        configuration.duration = Self.validated(
            duration,
            in: SessionSettingRange.duration,
            default: Self.default.duration
        )
        configuration.activationWindow = Self.validated(
            activationWindow,
            in: SessionSettingRange.activationWindow,
            default: Self.default.activationWindow
        )
        configuration.awayGracePeriod = Self.validated(
            awayGracePeriod,
            in: SessionSettingRange.awayGracePeriod,
            default: Self.default.awayGracePeriod
        )
        return configuration
    }

    private static func validated(
        _ value: TimeInterval,
        in range: ClosedRange<TimeInterval>,
        default defaultValue: TimeInterval
    ) -> TimeInterval {
        guard value.isFinite else { return defaultValue }
        return min(max(value, range.lowerBound), range.upperBound)
    }
}

public enum SessionSettingsKey {
    public static let duration = "meiniuTodo.session.duration"
    public static let awayGracePeriod = "meiniuTodo.session.awayGracePeriod"
    public static let activationWindow = "meiniuTodo.session.activationWindow"
    public static let autoStartEnabled = "meiniuTodo.session.autoStartEnabled"
    public static let showsRemainingTime = "meiniuTodo.session.showsRemainingTime"
    public static let showsSessionHUD = "meiniuTodo.session.showsSessionHUD"
    public static let endRemindersEnabled = "meiniuTodo.session.endRemindersEnabled"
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
            ),
            showsRemainingTime: storedBool(
                forKey: SessionSettingsKey.showsRemainingTime,
                default: defaultsConfiguration.showsRemainingTime
            ),
            showsSessionHUD: storedBool(
                forKey: SessionSettingsKey.showsSessionHUD,
                default: defaultsConfiguration.showsSessionHUD
            ),
            endRemindersEnabled: storedBool(
                forKey: SessionSettingsKey.endRemindersEnabled,
                default: defaultsConfiguration.endRemindersEnabled
            )
        ).validated()
    }

    public func save(_ configuration: SessionConfiguration) {
        let configuration = configuration.validated()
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
        defaults.set(
            configuration.showsRemainingTime,
            forKey: SessionSettingsKey.showsRemainingTime
        )
        defaults.set(
            configuration.showsSessionHUD,
            forKey: SessionSettingsKey.showsSessionHUD
        )
        defaults.set(
            configuration.endRemindersEnabled,
            forKey: SessionSettingsKey.endRemindersEnabled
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
