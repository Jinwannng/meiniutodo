import Foundation

public enum SessionState: String, Equatable, Sendable {
    case waiting
    case qualifying
    case running
    case awayGrace
}

public enum SessionOutcome: String, Equatable, Sendable {
    case completed
    case away
    case cancelled
}

public struct SessionConfiguration: Equatable, Sendable {
    public var duration: TimeInterval
    public var awayGracePeriod: TimeInterval
    public var activationWindow: TimeInterval
    public var autoStartEnabled: Bool
    public var showsRemainingTime: Bool
    public var endRemindersEnabled: Bool

    public init(
        duration: TimeInterval = 40 * 60,
        awayGracePeriod: TimeInterval = 60,
        activationWindow: TimeInterval = 60,
        autoStartEnabled: Bool = true,
        showsRemainingTime: Bool = true,
        endRemindersEnabled: Bool = false
    ) {
        self.duration = duration
        self.awayGracePeriod = awayGracePeriod
        self.activationWindow = activationWindow
        self.autoStartEnabled = autoStartEnabled
        self.showsRemainingTime = showsRemainingTime
        self.endRemindersEnabled = endRemindersEnabled
    }

    public static let `default` = Self()
}

public enum SessionCommand: Equatable, Sendable {
    case start(at: Date)
    case advance(to: Date)
    case stop(at: Date)
    case activity(isActive: Bool, at: Date)
    case systemAway(at: Date)
    case systemAvailable(isActive: Bool, at: Date)
    case settingsChanged(configuration: SessionConfiguration, at: Date)
}

public struct SessionUpdate: Equatable, Sendable {
    public let state: SessionState
    public let remaining: TimeInterval?
    public let outcome: SessionOutcome?

    public init(
        state: SessionState,
        remaining: TimeInterval?,
        outcome: SessionOutcome?
    ) {
        self.state = state
        self.remaining = remaining
        self.outcome = outcome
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

    public init(configuration: SessionConfiguration = .default) {
        self.configuration = configuration
        self.state = .waiting
        self.deadline = nil
        self.qualificationDeadline = nil
        self.awayDeadline = nil
        self.activeAwayGracePeriod = nil
    }

    public mutating func handle(_ command: SessionCommand) -> SessionUpdate {
        switch command {
        case .start(let now):
            if state == .running || state == .awayGrace {
                return handle(.advance(to: now))
            }
            return beginSession(at: now, observedAt: now)

        case .advance(let now):
            if state == .qualifying {
                guard let qualificationDeadline else {
                    return update(at: now)
                }

                guard now < qualificationDeadline else {
                    return beginSession(
                        at: qualificationDeadline,
                        observedAt: now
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
                        observedAt: now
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
        observedAt now: Date
    ) -> SessionUpdate {
        autoStartSuppressed = false
        qualificationDeadline = nil
        deadline = start.addingTimeInterval(configuration.duration)
        awayDeadline = nil
        activeAwayGracePeriod = configuration.awayGracePeriod
        lastActiveAt = now
        state = .running
        return update(at: now)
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
        state = .awayGrace

        return handle(.advance(to: now))
    }

    private mutating func finish(
        outcome: SessionOutcome,
        at now: Date
    ) -> SessionUpdate {
        deadline = nil
        qualificationDeadline = nil
        awayDeadline = nil
        activeAwayGracePeriod = nil
        state = .waiting
        autoStartSuppressed = activityIsActive
        return update(at: now, outcome: outcome)
    }

    private func update(at now: Date, outcome: SessionOutcome? = nil) -> SessionUpdate {
        let remaining: TimeInterval?
        if let deadline, state == .running || state == .awayGrace {
            remaining = max(0, deadline.timeIntervalSince(now))
        } else {
            remaining = nil
        }

        return SessionUpdate(
            state: state,
            remaining: remaining,
            outcome: outcome
        )
    }
}
