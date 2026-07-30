import Foundation

public enum SessionHUDKind: Equatable, Sendable {
    case started
    case cancelled
}

public struct SessionHUDPresentation: Equatable, Sendable {
    public let sequence: UInt
    public let kind: SessionHUDKind
    public let dismissAt: Date

    public init(sequence: UInt, kind: SessionHUDKind, dismissAt: Date) {
        self.sequence = sequence
        self.kind = kind
        self.dismissAt = dismissAt
    }
}

public struct SessionHUDCoordinator: Sendable {
    public private(set) var presentation: SessionHUDPresentation?

    private let duration: TimeInterval
    private var previousUpdate: SessionUpdate
    private var nextSequence: UInt

    public init(
        initialUpdate: SessionUpdate,
        duration: TimeInterval = 1.8
    ) {
        self.presentation = nil
        self.duration = duration
        self.previousUpdate = initialUpdate
        self.nextSequence = 1
    }

    @discardableResult
    public mutating func observe(
        _ update: SessionUpdate,
        enabled: Bool,
        at now: Date
    ) -> SessionHUDPresentation? {
        defer { previousUpdate = update }

        guard enabled else {
            presentation = nil
            return nil
        }

        let wasInSession = Self.isInSession(previousUpdate.state)
        let isInSession = Self.isInSession(update.state)

        if !wasInSession, isInSession {
            present(.started, at: now)
        } else if previousUpdate.outcome != .cancelled,
                  update.outcome == .cancelled {
            present(.cancelled, at: now)
        }

        return presentation
    }

    @discardableResult
    public mutating func advance(to now: Date) -> Bool {
        guard let presentation, now >= presentation.dismissAt else {
            return false
        }

        self.presentation = nil
        return true
    }

    private mutating func present(_ kind: SessionHUDKind, at now: Date) {
        presentation = SessionHUDPresentation(
            sequence: nextSequence,
            kind: kind,
            dismissAt: now.addingTimeInterval(duration)
        )
        nextSequence &+= 1
    }

    private static func isInSession(_ state: SessionState) -> Bool {
        state == .running || state == .awayGrace
    }
}
