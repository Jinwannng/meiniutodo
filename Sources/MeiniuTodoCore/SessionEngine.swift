import Foundation

public enum SessionState: String, Codable, Equatable, Sendable {
    case waiting
    case qualifying
    case running
    case awayGrace
}

public enum SessionOutcome: String, Codable, Equatable, Sendable {
    case completed
    case away
    case cancelled
}

public enum SessionSoundMode: String, CaseIterable, Codable, Equatable, Sendable {
    case off
    case systemDefault
    case meiniuSignature
}

public enum SessionHUDPosition: String, CaseIterable, Codable, Equatable, Sendable {
    case bottom
    case top
}

public enum SessionHUDDuration: String, CaseIterable, Codable, Equatable, Sendable {
    case short
    case standard
    case long

    public var seconds: TimeInterval {
        switch self {
        case .short: return 1.2
        case .standard: return 1.8
        case .long: return 3
        }
    }
}

public enum SessionNotificationDelivery: String, CaseIterable, Codable, Equatable, Sendable {
    case hud
    case notificationCenter
}

public struct SessionConfiguration: Equatable, Sendable {
    public var duration: TimeInterval
    public var awayGracePeriod: TimeInterval
    public var activationWindow: TimeInterval
    public var autoStartEnabled: Bool
    public var showsRemainingTime: Bool
    public var showsSessionHUD: Bool
    public var showsAutomaticStartHUD: Bool
    public var endRemindersEnabled: Bool
    public var soundMode: SessionSoundMode
    public var soundVolume: Double
    public var showsRecentOutcomeMarker: Bool
    public var showsFinalWarning: Bool
    public var passiveMediaAssistanceEnabled: Bool
    public var hudPosition: SessionHUDPosition
    public var hudDuration: SessionHUDDuration
    public var notificationDelivery: SessionNotificationDelivery

    public init(
        duration: TimeInterval = 40 * 60,
        awayGracePeriod: TimeInterval = 60,
        activationWindow: TimeInterval = 60,
        autoStartEnabled: Bool = true,
        showsRemainingTime: Bool = true,
        showsSessionHUD: Bool = true,
        showsAutomaticStartHUD: Bool = false,
        endRemindersEnabled: Bool = false,
        soundMode: SessionSoundMode = .systemDefault,
        soundVolume: Double = 0.55,
        showsRecentOutcomeMarker: Bool = true,
        showsFinalWarning: Bool = true,
        passiveMediaAssistanceEnabled: Bool = false,
        hudPosition: SessionHUDPosition = .bottom,
        hudDuration: SessionHUDDuration = .standard,
        notificationDelivery: SessionNotificationDelivery = .hud
    ) {
        self.duration = duration
        self.awayGracePeriod = awayGracePeriod
        self.activationWindow = activationWindow
        self.autoStartEnabled = autoStartEnabled
        self.showsRemainingTime = showsRemainingTime
        self.showsSessionHUD = showsSessionHUD
        self.showsAutomaticStartHUD = showsAutomaticStartHUD
        self.endRemindersEnabled = endRemindersEnabled
        self.soundMode = soundMode
        self.soundVolume = soundVolume
        self.showsRecentOutcomeMarker = showsRecentOutcomeMarker
        self.showsFinalWarning = showsFinalWarning
        self.passiveMediaAssistanceEnabled = passiveMediaAssistanceEnabled
        self.hudPosition = hudPosition
        self.hudDuration = hudDuration
        self.notificationDelivery = notificationDelivery
    }

    public static let `default` = Self()
}

public enum SessionStartMode: String, Codable, Equatable, Sendable {
    case manual
    case automatic
}

public enum SessionContinuity: String, Codable, Equatable, Sendable {
    case uninterrupted
    case graceRecovered
    case awayGraceEnded
    case passiveSupported
}

public enum SessionDeliveryContext: String, Codable, Equatable, Sendable {
    case live
    case recovered
}

public struct SessionEvent: Codable, Equatable, Sendable {
    public let id: UUID
    public let outcome: SessionOutcome
    public let startedAt: Date
    public let endedAt: Date
    public let actualDuration: TimeInterval
    public let startMode: SessionStartMode
    public let continuity: SessionContinuity
    public let deliveryContext: SessionDeliveryContext

    public init(
        id: UUID,
        outcome: SessionOutcome,
        startedAt: Date,
        endedAt: Date,
        actualDuration: TimeInterval,
        startMode: SessionStartMode,
        continuity: SessionContinuity,
        deliveryContext: SessionDeliveryContext = .live
    ) {
        self.id = id
        self.outcome = outcome
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.actualDuration = actualDuration
        self.startMode = startMode
        self.continuity = continuity
        self.deliveryContext = deliveryContext
    }

    public func with(
        deliveryContext: SessionDeliveryContext
    ) -> Self {
        Self(
            id: id,
            outcome: outcome,
            startedAt: startedAt,
            endedAt: endedAt,
            actualDuration: actualDuration,
            startMode: startMode,
            continuity: continuity,
            deliveryContext: deliveryContext
        )
    }
}

public enum SessionCommand: Equatable, Sendable {
    case start(at: Date)
    case advance(to: Date)
    case stop(at: Date)
    case activity(isActive: Bool, at: Date)
    case systemAway(at: Date)
    case systemAvailable(isActive: Bool, at: Date)
    case passiveEngagement(isPresent: Bool, at: Date)
    case extend(by: TimeInterval, at: Date)
    case settingsChanged(configuration: SessionConfiguration, at: Date)
}

public struct SessionUpdate: Equatable, Sendable {
    public let state: SessionState
    public let remaining: TimeInterval?
    public let outcome: SessionOutcome?
    public let event: SessionEvent?
    public let startMode: SessionStartMode?

    public init(
        state: SessionState,
        remaining: TimeInterval?,
        outcome: SessionOutcome?,
        event: SessionEvent? = nil,
        startMode: SessionStartMode? = nil
    ) {
        self.state = state
        self.remaining = remaining
        self.outcome = outcome
        self.event = event
        self.startMode = startMode
    }

    public func with(
        event: SessionEvent?
    ) -> Self {
        Self(
            state: state,
            remaining: remaining,
            outcome: outcome,
            event: event,
            startMode: startMode
        )
    }
}

public struct SessionEngine: Sendable {
    public private(set) var configuration: SessionConfiguration
    public private(set) var state: SessionState

    private var deadline: Date?
    private var qualificationDeadline: Date?
    private var awayDeadline: Date?
    private var activeAwayGracePeriod: TimeInterval?
    private var activityIsActive = false
    private var autoStartSuppressed = false
    private var lastActiveAt: Date?
    private var activeSessionID: UUID?
    private var activeSessionStartedAt: Date?
    private var activeSessionStartMode: SessionStartMode?
    private var activeSessionDuration: TimeInterval?
    private var activeSessionHadAwayGrace = false
    private var activeSessionUsedPassiveSupport = false

    public init(configuration: SessionConfiguration = .default) {
        self.configuration = configuration
        self.state = .waiting
        self.deadline = nil
        self.qualificationDeadline = nil
        self.awayDeadline = nil
        self.activeAwayGracePeriod = nil
    }

    init(
        configuration: SessionConfiguration,
        autoStartSuppressed: Bool
    ) {
        self.init(configuration: configuration)
        self.autoStartSuppressed = autoStartSuppressed
    }

    init(
        configuration: SessionConfiguration,
        restoring snapshot: ActiveSessionSnapshot
    ) {
        self.configuration = configuration
        self.state = snapshot.state
        self.deadline = snapshot.deadline
        self.qualificationDeadline = nil
        self.awayDeadline = snapshot.awayDeadline
        self.activeAwayGracePeriod = snapshot.awayGracePeriod
        self.activityIsActive = snapshot.activityIsActive
        self.autoStartSuppressed = false
        self.lastActiveAt = snapshot.mostRecentActivityAt
        self.activeSessionID = snapshot.id
        self.activeSessionStartedAt = snapshot.startedAt
        self.activeSessionStartMode = snapshot.startMode
        self.activeSessionDuration = snapshot.duration
        self.activeSessionHadAwayGrace = snapshot.hadAwayGrace
            || snapshot.state == .awayGrace
        self.activeSessionUsedPassiveSupport = snapshot.usedPassiveSupport
    }

    public mutating func handle(_ command: SessionCommand) -> SessionUpdate {
        switch command {
        case .start(let now):
            if state == .running || state == .awayGrace {
                return handle(.advance(to: now))
            }
            return beginSession(at: now, observedAt: now, mode: .manual)

        case .advance(let now):
            if state == .qualifying {
                guard let qualificationDeadline else {
                    return update(at: now)
                }

                guard now < qualificationDeadline else {
                    return beginSession(
                        at: qualificationDeadline,
                        observedAt: now,
                        mode: .automatic
                    )
                }

                return update(at: now)
            }

            guard let deadline,
                  state == .running || state == .awayGrace
            else {
                return update(at: now)
            }

            if state == .awayGrace, let awayDeadline {
                if now >= deadline {
                    return finish(outcome: .completed, at: now)
                }

                if now >= awayDeadline {
                    return finish(outcome: .away, at: now)
                }

                return update(at: now)
            }

            guard now < deadline else {
                return finish(outcome: .completed, at: now)
            }

            return update(at: now)

        case .stop(let now):
            guard state == .running || state == .awayGrace else {
                return update(at: now)
            }

            let current = handle(.advance(to: now))
            if current.outcome != nil {
                return current
            }

            return finish(outcome: .cancelled, at: now)

        case .activity(let isActive, let now):
            let wasActive = activityIsActive
            activityIsActive = isActive
            if isActive {
                lastActiveAt = now

                if state == .awayGrace {
                    let current = handle(.advance(to: now))
                    if current.outcome != nil {
                        return current
                    }

                    state = .running
                    awayDeadline = nil
                    return update(at: now)
                }

                guard configuration.autoStartEnabled else {
                    if state == .qualifying {
                        qualificationDeadline = nil
                        state = .waiting
                    }
                    return update(at: now)
                }

                guard !autoStartSuppressed else {
                    return update(at: now)
                }

                if state == .qualifying,
                   let qualificationDeadline,
                   now >= qualificationDeadline {
                    return beginSession(
                        at: qualificationDeadline,
                        observedAt: now,
                        mode: .automatic
                    )
                }

                if state == .waiting {
                    state = .qualifying
                    qualificationDeadline = now.addingTimeInterval(
                        configuration.activationWindow
                    )
                }

                return update(at: now)
            }

            if state == .running {
                return beginAwayGrace(
                    from: wasActive ? (lastActiveAt ?? now) : now,
                    observedAt: now
                )
            }

            if state == .awayGrace {
                return handle(.advance(to: now))
            }

            if state == .qualifying {
                qualificationDeadline = nil
                state = .waiting
            }

            if state == .waiting {
                autoStartSuppressed = false
            }

            return update(at: now)

        case .systemAway(let now):
            activityIsActive = false

            if state == .running {
                return beginAwayGrace(from: now, observedAt: now)
            }

            if state == .awayGrace {
                return handle(.advance(to: now))
            }

            if state == .qualifying {
                qualificationDeadline = nil
                state = .waiting
            }

            if state == .waiting {
                autoStartSuppressed = false
            }

            return update(at: now)

        case .systemAvailable(let isActive, let now):
            let current = handle(.advance(to: now))
            if current.outcome != nil || !isActive {
                return current
            }

            return handle(.activity(isActive: true, at: now))

        case .passiveEngagement(let isPresent, let now):
            guard isPresent, state == .running || state == .awayGrace else {
                return update(at: now)
            }

            let current = handle(.advance(to: now))
            guard current.outcome == nil else { return current }

            activeSessionUsedPassiveSupport = true
            lastActiveAt = now
            if state == .awayGrace {
                state = .running
                awayDeadline = nil
            }
            return update(at: now)

        case .extend(let interval, let now):
            guard interval.isFinite,
                  interval > 0,
                  state == .running || state == .awayGrace,
                  let startedAt = activeSessionStartedAt,
                  let currentDeadline = deadline else {
                return update(at: now)
            }

            let current = handle(.advance(to: now))
            guard current.outcome == nil else { return current }

            let maximumDeadline = startedAt.addingTimeInterval(
                SessionSettingRange.duration.upperBound
            )
            deadline = min(
                currentDeadline.addingTimeInterval(interval),
                maximumDeadline
            )
            activeSessionDuration = deadline?.timeIntervalSince(startedAt)
            return update(at: now)

        case .settingsChanged(let newConfiguration, let now):
            let activationWindowChanged =
                newConfiguration.activationWindow != configuration.activationWindow
            configuration = newConfiguration

            guard state != .running, state != .awayGrace else {
                return update(at: now)
            }

            guard newConfiguration.autoStartEnabled,
                  activityIsActive,
                  !autoStartSuppressed else {
                qualificationDeadline = nil
                if state == .qualifying {
                    state = .waiting
                }
                return update(at: now)
            }

            if state == .qualifying, activationWindowChanged {
                qualificationDeadline = now.addingTimeInterval(
                    newConfiguration.activationWindow
                )
            } else if state == .waiting {
                state = .qualifying
                qualificationDeadline = now.addingTimeInterval(
                    newConfiguration.activationWindow
                )
            }

            return update(at: now)
        }
    }

    private mutating func beginSession(
        at start: Date,
        observedAt now: Date,
        mode: SessionStartMode
    ) -> SessionUpdate {
        autoStartSuppressed = false
        qualificationDeadline = nil
        deadline = start.addingTimeInterval(configuration.duration)
        awayDeadline = nil
        activeAwayGracePeriod = configuration.awayGracePeriod
        activeSessionHadAwayGrace = false
        activeSessionUsedPassiveSupport = false
        lastActiveAt = now
        activeSessionID = UUID()
        activeSessionStartedAt = start
        activeSessionStartMode = mode
        activeSessionDuration = configuration.duration
        state = .running
        return update(at: now, startMode: mode)
    }

    private mutating func beginAwayGrace(
        from start: Date,
        observedAt now: Date
    ) -> SessionUpdate {
        guard state == .running else {
            return update(at: now)
        }

        let gracePeriod = activeAwayGracePeriod ?? configuration.awayGracePeriod
        awayDeadline = start.addingTimeInterval(gracePeriod)
        activeSessionHadAwayGrace = true
        state = .awayGrace

        return handle(.advance(to: now))
    }

    private mutating func finish(
        outcome: SessionOutcome,
        at now: Date
    ) -> SessionUpdate {
        let sessionID = activeSessionID ?? UUID()
        let startedAt = activeSessionStartedAt ?? now
        let startMode = activeSessionStartMode ?? .manual
        let endedAt = terminalDate(for: outcome, observedAt: now)
        let actualDuration = max(0, endedAt.timeIntervalSince(startedAt))
        let continuity: SessionContinuity
        if state == .awayGrace {
            continuity = .awayGraceEnded
        } else if activeSessionUsedPassiveSupport {
            continuity = .passiveSupported
        } else if activeSessionHadAwayGrace {
            continuity = .graceRecovered
        } else {
            continuity = .uninterrupted
        }
        let event = SessionEvent(
            id: sessionID,
            outcome: outcome,
            startedAt: startedAt,
            endedAt: endedAt,
            actualDuration: actualDuration,
            startMode: startMode,
            continuity: continuity
        )

        deadline = nil
        qualificationDeadline = nil
        awayDeadline = nil
        activeAwayGracePeriod = nil
        activeSessionID = nil
        activeSessionStartedAt = nil
        activeSessionStartMode = nil
        activeSessionDuration = nil
        activeSessionHadAwayGrace = false
        activeSessionUsedPassiveSupport = false
        state = .waiting
        autoStartSuppressed = activityIsActive
        return update(at: now, outcome: outcome, event: event)
    }

    private func terminalDate(
        for outcome: SessionOutcome,
        observedAt now: Date
    ) -> Date {
        let startedAt = activeSessionStartedAt ?? now
        let candidate: Date
        switch outcome {
        case .completed:
            candidate = min(now, deadline ?? now)
        case .away:
            candidate = min(now, awayDeadline ?? now)
        case .cancelled:
            candidate = now
        }
        return max(startedAt, candidate)
    }

    var recoverySnapshot: ActiveSessionSnapshot? {
        guard state == .running || state == .awayGrace,
              let id = activeSessionID,
              let startedAt = activeSessionStartedAt,
              let deadline,
              let startMode = activeSessionStartMode,
              let duration = activeSessionDuration,
              let awayGracePeriod = activeAwayGracePeriod else {
            return nil
        }

        return ActiveSessionSnapshot(
            id: id,
            startedAt: startedAt,
            deadline: deadline,
            mostRecentActivityAt: lastActiveAt,
            startMode: startMode,
            state: state,
            awayDeadline: awayDeadline,
            duration: duration,
            awayGracePeriod: awayGracePeriod,
            activityIsActive: activityIsActive,
            hadAwayGrace: activeSessionHadAwayGrace,
            usedPassiveSupport: activeSessionUsedPassiveSupport
        )
    }

    var isAutoStartSuppressed: Bool {
        autoStartSuppressed
    }

    private func update(
        at now: Date,
        outcome: SessionOutcome? = nil,
        event: SessionEvent? = nil,
        startMode: SessionStartMode? = nil
    ) -> SessionUpdate {
        let remaining: TimeInterval?
        if let deadline, state == .running || state == .awayGrace {
            remaining = max(0, deadline.timeIntervalSince(now))
        } else {
            remaining = nil
        }

        return SessionUpdate(
            state: state,
            remaining: remaining,
            outcome: outcome,
            event: event,
            startMode: startMode ?? (
                state == .running || state == .awayGrace
                    ? activeSessionStartMode
                    : nil
            )
        )
    }
}
