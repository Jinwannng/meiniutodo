import Foundation

public enum SessionState: String, Equatable, Sendable {
    case waiting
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

    public init(
        duration: TimeInterval = 40 * 60,
        awayGracePeriod: TimeInterval = 60
    ) {
        self.duration = duration
        self.awayGracePeriod = awayGracePeriod
    }

    public static let `default` = Self()
}

public enum SessionCommand: Equatable, Sendable {
    case start(at: Date)
    case advance(to: Date)
    case stop(at: Date)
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
    public let configuration: SessionConfiguration
    public private(set) var state: SessionState

    private var deadline: Date?

    public init(configuration: SessionConfiguration = .default) {
        self.configuration = configuration
        self.state = .waiting
        self.deadline = nil
    }

    public mutating func handle(_ command: SessionCommand) -> SessionUpdate {
        switch command {
        case .start(let now):
            if state == .running {
                return handle(.advance(to: now))
            }
            deadline = now.addingTimeInterval(configuration.duration)
            state = .running
            return update(at: now)

        case .advance(let now):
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
        }
    }

    private mutating func finish(
        outcome: SessionOutcome,
        at now: Date
    ) -> SessionUpdate {
        deadline = nil
        state = .waiting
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
