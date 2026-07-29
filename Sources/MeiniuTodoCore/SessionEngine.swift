import Foundation

public enum SessionState: String, Equatable, Sendable {
    case waiting
    case qualifying
    case running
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

    public init(
        duration: TimeInterval = 40 * 60,
        awayGracePeriod: TimeInterval = 60,
        activationWindow: TimeInterval = 60,
        autoStartEnabled: Bool = true
    ) {
        self.duration = duration
        self.awayGracePeriod = awayGracePeriod
        self.activationWindow = activationWindow
        self.autoStartEnabled = autoStartEnabled
    }

    public static let `default` = Self()
}

public enum SessionCommand: Equatable, Sendable {
    case start(at: Date)
    case advance(to: Date)
    case stop(at: Date)
    case activity(isActive: Bool, at: Date)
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
    private var activityIsActive = false
    private var autoStartSuppressed = false

    public init(configuration: SessionConfiguration = .default) {
        self.configuration = configuration
        self.state = .waiting
        self.deadline = nil
        self.qualificationDeadline = nil
    }

    public mutating func handle(_ command: SessionCommand) -> SessionUpdate {
        switch command {
        case .start(let now):
            if state == .running {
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

            guard let deadline, state == .running else {
                return update(at: now)
            }

            guard now < deadline else {
                return finish(outcome: .completed, at: now)
            }

            return update(at: now)

        case .stop(let now):
            guard let deadline, state == .running else {
                return update(at: now)
            }

            if now >= deadline {
                return finish(outcome: .completed, at: now)
            }

            return finish(outcome: .cancelled, at: now)

        case .activity(let isActive, let now):
            activityIsActive = isActive
            guard isActive else {
                if state == .qualifying {
                    qualificationDeadline = nil
                    state = .waiting
                }
                if state == .waiting {
                    autoStartSuppressed = false
                }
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

        case .settingsChanged(let newConfiguration, let now):
            let activationWindowChanged =
                newConfiguration.activationWindow != configuration.activationWindow
            configuration = newConfiguration

            guard state != .running else {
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
        state = .running
        return update(at: now)
    }

    private mutating func finish(
        outcome: SessionOutcome,
        at now: Date
    ) -> SessionUpdate {
        deadline = nil
        state = .waiting
        autoStartSuppressed = activityIsActive
        return update(at: now, outcome: outcome)
    }

    private func update(at now: Date, outcome: SessionOutcome? = nil) -> SessionUpdate {
        let remaining: TimeInterval?
        if let deadline, state == .running {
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
