import Foundation

public enum DurationInputUnit: String, Equatable, Sendable {
    case minutes
    case seconds

    public var multiplier: TimeInterval {
        switch self {
        case .minutes:
            return 60
        case .seconds:
            return 1
        }
    }

    public static func displayed(for value: TimeInterval) -> Self {
        guard value.isFinite else { return .minutes }
        let rounded = value.rounded()
        return abs(rounded.truncatingRemainder(dividingBy: 60)) < 0.001
            ? .minutes
            : .seconds
    }
}

public enum DurationInputError: Equatable, Sendable {
    case empty
    case malformed
    case outOfRange
}

public enum DurationInputParseResult: Equatable, Sendable {
    case valid(TimeInterval)
    case invalid(DurationInputError)
}

public enum DurationInputParser {
    public static func parse(
        _ rawValue: String,
        bareUnit: DurationInputUnit
    ) -> DurationInputParseResult {
        let value = rawValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard !value.isEmpty else { return .invalid(.empty) }
        guard !value.contains(where: { $0.isWhitespace }) else {
            return .invalid(.malformed)
        }

        let parsed: TimeInterval?
        if value.contains("m") || value.contains("s") {
            parsed = parseExplicit(value)
        } else {
            parsed = Double(value).flatMap { number in
                number.isFinite ? number * bareUnit.multiplier : nil
            }
        }

        guard let parsed, parsed.isFinite else {
            return .invalid(.malformed)
        }
        return .valid(parsed)
    }

    public static func parseAndValidate(
        _ rawValue: String,
        bareUnit: DurationInputUnit,
        in range: ClosedRange<TimeInterval>
    ) -> DurationInputParseResult {
        switch parse(rawValue, bareUnit: bareUnit) {
        case .invalid(let error):
            return .invalid(error)
        case .valid(let value):
            guard range.contains(value) else {
                return .invalid(.outOfRange)
            }
            return .valid(value)
        }
    }

    private static func parseExplicit(_ value: String) -> TimeInterval? {
        let characters = Array(value)
        var index = 0
        var total: TimeInterval = 0
        var sawMinutes = false
        var sawSeconds = false

        while index < characters.count {
            let numberStart = index
            var digitCount = 0
            var decimalPointCount = 0

            while index < characters.count {
                let character = characters[index]
                if character.isNumber {
                    digitCount += 1
                    index += 1
                } else if character == "." {
                    decimalPointCount += 1
                    guard decimalPointCount == 1 else { return nil }
                    index += 1
                } else {
                    break
                }
            }

            guard digitCount > 0,
                  index < characters.count,
                  let number = Double(
                      String(characters[numberStart..<index])
                  ),
                  number.isFinite,
                  number >= 0 else {
                return nil
            }

            let unit = characters[index]
            index += 1

            switch unit {
            case "m":
                guard !sawMinutes, !sawSeconds else { return nil }
                sawMinutes = true
                total += number * DurationInputUnit.minutes.multiplier
            case "s":
                guard !sawSeconds else { return nil }
                sawSeconds = true
                total += number * DurationInputUnit.seconds.multiplier
            default:
                return nil
            }
        }

        guard sawMinutes || sawSeconds, total.isFinite else { return nil }
        return total
    }
}

public enum DurationInputCommitResult: Equatable, Sendable {
    case committed(TimeInterval)
    case rejected(DurationInputError)
}

public struct DurationSettingEditor: Equatable, Sendable {
    public let range: ClosedRange<TimeInterval>
    public private(set) var value: TimeInterval
    public private(set) var draft: String
    public private(set) var validationError: DurationInputError?
    public private(set) var isEditing = false

    private var bareUnit: DurationInputUnit

    public init(
        value: TimeInterval,
        range: ClosedRange<TimeInterval>
    ) {
        self.range = range
        self.value = Self.clamp(value, to: range)
        self.bareUnit = .displayed(for: self.value)
        self.draft = Self.bareNumber(
            self.value,
            in: self.bareUnit
        )
        self.validationError = nil
    }

    public var displayedUnit: DurationInputUnit {
        .displayed(for: value)
    }

    public mutating func beginEditing() {
        isEditing = true
        validationError = nil
        bareUnit = .displayed(for: value)
        draft = Self.bareNumber(value, in: bareUnit)
    }

    public mutating func updateDraft(_ draft: String) {
        if !isEditing {
            beginEditing()
        }
        self.draft = draft
        validationError = nil
    }

    @discardableResult
    public mutating func commit() -> DurationInputCommitResult {
        let result = DurationInputParser.parseAndValidate(
            draft,
            bareUnit: bareUnit,
            in: range
        )

        switch result {
        case .invalid(let error):
            validationError = error
            isEditing = true
            return .rejected(error)
        case .valid(let newValue):
            value = newValue
            bareUnit = .displayed(for: newValue)
            draft = Self.bareNumber(newValue, in: bareUnit)
            validationError = nil
            isEditing = false
            return .committed(newValue)
        }
    }

    public mutating func revert() {
        isEditing = false
        validationError = nil
        bareUnit = .displayed(for: value)
        draft = Self.bareNumber(value, in: bareUnit)
    }

    public mutating func syncCommittedValue(_ newValue: TimeInterval) {
        guard !isEditing else { return }
        value = Self.clamp(newValue, to: range)
        bareUnit = .displayed(for: value)
        draft = Self.bareNumber(value, in: bareUnit)
        validationError = nil
    }

    private static func clamp(
        _ value: TimeInterval,
        to range: ClosedRange<TimeInterval>
    ) -> TimeInterval {
        guard value.isFinite else { return range.lowerBound }
        return min(max(value, range.lowerBound), range.upperBound)
    }

    private static func bareNumber(
        _ value: TimeInterval,
        in unit: DurationInputUnit
    ) -> String {
        let amount = value / unit.multiplier
        let rounded = amount.rounded()
        if abs(amount - rounded) < 0.001 {
            return String(Int(rounded))
        }
        return String(format: "%.2f", amount)
    }
}

public enum SessionSettingRange {
    public static let duration: ClosedRange<TimeInterval> = 60...(180 * 60)
    public static let activationWindow: ClosedRange<TimeInterval> = 10...(30 * 60)
    public static let awayGracePeriod: ClosedRange<TimeInterval> = 10...(30 * 60)
    public static let soundVolume: ClosedRange<Double> = 0...1
}

public extension SessionConfiguration {
    func applying(
        notificationDelivery: SessionNotificationDelivery
    ) -> Self {
        var configuration = self
        configuration.notificationDelivery = notificationDelivery
        configuration.showsSessionHUD = notificationDelivery == .hud
        configuration.endRemindersEnabled =
            notificationDelivery == .notificationCenter
        return configuration
    }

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
        configuration.soundVolume = Self.validated(
            soundVolume,
            in: SessionSettingRange.soundVolume,
            default: Self.default.soundVolume
        )
        return configuration.applying(
            notificationDelivery: configuration.notificationDelivery
        )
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
    public static let showsAutomaticStartHUD =
        "meiniuTodo.feedback.showsAutomaticStartHUD"
    public static let endRemindersEnabled = "meiniuTodo.session.endRemindersEnabled"
    public static let soundMode = "meiniuTodo.feedback.soundMode"
    public static let soundVolume = "meiniuTodo.feedback.soundVolume"
    public static let showsRecentOutcomeMarker =
        "meiniuTodo.feedback.showsRecentOutcomeMarker"
    public static let showsFinalWarning = "meiniuTodo.feedback.showsFinalWarning"
    public static let passiveMediaAssistanceEnabled =
        "meiniuTodo.experimental.passiveMediaAssistanceEnabled"
    public static let hudPosition = "meiniuTodo.feedback.hudPosition"
    public static let hudDuration = "meiniuTodo.feedback.hudDuration"
    public static let notificationDelivery =
        "meiniuTodo.feedback.notificationDelivery"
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
            showsAutomaticStartHUD: storedBool(
                forKey: SessionSettingsKey.showsAutomaticStartHUD,
                default: defaultsConfiguration.showsAutomaticStartHUD
            ),
            endRemindersEnabled: storedBool(
                forKey: SessionSettingsKey.endRemindersEnabled,
                default: defaultsConfiguration.endRemindersEnabled
            ),
            soundMode: storedSoundMode(
                forKey: SessionSettingsKey.soundMode,
                default: defaultsConfiguration.soundMode
            ),
            soundVolume: storedTimeInterval(
                forKey: SessionSettingsKey.soundVolume,
                default: defaultsConfiguration.soundVolume
            ),
            showsRecentOutcomeMarker: storedBool(
                forKey: SessionSettingsKey.showsRecentOutcomeMarker,
                default: defaultsConfiguration.showsRecentOutcomeMarker
            ),
            showsFinalWarning: storedBool(
                forKey: SessionSettingsKey.showsFinalWarning,
                default: defaultsConfiguration.showsFinalWarning
            ),
            passiveMediaAssistanceEnabled: storedBool(
                forKey: SessionSettingsKey.passiveMediaAssistanceEnabled,
                default: defaultsConfiguration.passiveMediaAssistanceEnabled
            ),
            hudPosition: storedHUDPosition(
                forKey: SessionSettingsKey.hudPosition,
                default: defaultsConfiguration.hudPosition
            ),
            hudDuration: storedHUDDuration(
                forKey: SessionSettingsKey.hudDuration,
                default: defaultsConfiguration.hudDuration
            ),
            notificationDelivery: storedNotificationDelivery(
                default: defaultsConfiguration.notificationDelivery,
                showsSessionHUD: storedBool(
                    forKey: SessionSettingsKey.showsSessionHUD,
                    default: defaultsConfiguration.showsSessionHUD
                ),
                endRemindersEnabled: storedBool(
                    forKey: SessionSettingsKey.endRemindersEnabled,
                    default: defaultsConfiguration.endRemindersEnabled
                )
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
            configuration.showsAutomaticStartHUD,
            forKey: SessionSettingsKey.showsAutomaticStartHUD
        )
        defaults.set(
            configuration.endRemindersEnabled,
            forKey: SessionSettingsKey.endRemindersEnabled
        )
        defaults.set(
            configuration.soundMode.rawValue,
            forKey: SessionSettingsKey.soundMode
        )
        defaults.set(
            configuration.soundVolume,
            forKey: SessionSettingsKey.soundVolume
        )
        defaults.set(
            configuration.showsRecentOutcomeMarker,
            forKey: SessionSettingsKey.showsRecentOutcomeMarker
        )
        defaults.set(
            configuration.showsFinalWarning,
            forKey: SessionSettingsKey.showsFinalWarning
        )
        defaults.set(
            configuration.passiveMediaAssistanceEnabled,
            forKey: SessionSettingsKey.passiveMediaAssistanceEnabled
        )
        defaults.set(
            configuration.hudPosition.rawValue,
            forKey: SessionSettingsKey.hudPosition
        )
        defaults.set(
            configuration.hudDuration.rawValue,
            forKey: SessionSettingsKey.hudDuration
        )
        defaults.set(
            configuration.notificationDelivery.rawValue,
            forKey: SessionSettingsKey.notificationDelivery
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

    private func storedHUDPosition(
        forKey key: String,
        default defaultValue: SessionHUDPosition
    ) -> SessionHUDPosition {
        defaults.string(forKey: key)
            .flatMap(SessionHUDPosition.init(rawValue:))
            ?? defaultValue
    }

    private func storedHUDDuration(
        forKey key: String,
        default defaultValue: SessionHUDDuration
    ) -> SessionHUDDuration {
        defaults.string(forKey: key)
            .flatMap(SessionHUDDuration.init(rawValue:))
            ?? defaultValue
    }

    private func storedNotificationDelivery(
        default defaultValue: SessionNotificationDelivery,
        showsSessionHUD: Bool,
        endRemindersEnabled: Bool
    ) -> SessionNotificationDelivery {
        if let rawValue = defaults.string(
            forKey: SessionSettingsKey.notificationDelivery
        ),
        let delivery = SessionNotificationDelivery(rawValue: rawValue) {
            return delivery
        }
        if !showsSessionHUD && endRemindersEnabled {
            return .notificationCenter
        }
        return defaultValue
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

    private func storedSoundMode(
        forKey key: String,
        default defaultValue: SessionSoundMode
    ) -> SessionSoundMode {
        guard let rawValue = defaults.string(forKey: key) else {
            return defaultValue
        }
        return SessionSoundMode(rawValue: rawValue) ?? defaultValue
    }
}
