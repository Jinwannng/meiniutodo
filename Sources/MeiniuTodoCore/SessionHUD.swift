import Foundation

public enum SessionHUDKind: Equatable, Sendable {
    case started
    case completed
    case away
    case cancelled
}

public enum SessionHUDPlacement {
    public static let physicalBottomInset: CGFloat = 96
    public static let visibleFrameBottomInset: CGFloat = 24

    public static func frame(
        for size: CGSize,
        screenFrame: CGRect,
        visibleFrame: CGRect
    ) -> CGRect {
        let requestedY = max(
            screenFrame.minY + physicalBottomInset,
            visibleFrame.minY + visibleFrameBottomInset
        )
        let maximumY = screenFrame.maxY - size.height
        let originY: CGFloat

        if requestedY <= maximumY {
            originY = requestedY
        } else {
            // The normal lower anchor is impossible on an unusually small
            // display. Keep the complete HUD on the physical screen instead.
            originY = max(
                screenFrame.minY,
                min(requestedY, maximumY)
            )
        }

        return CGRect(
            x: screenFrame.midX - size.width / 2,
            y: originY,
            width: size.width,
            height: size.height
        )
    }
}

public struct SessionHUDPresentation: Equatable, Sendable {
    public let sequence: UInt
    public let kind: SessionHUDKind
    public let dismissAt: Date
    public let event: SessionEvent?

    public init(
        sequence: UInt,
        kind: SessionHUDKind,
        dismissAt: Date,
        event: SessionEvent? = nil
    ) {
        self.sequence = sequence
        self.kind = kind
        self.dismissAt = dismissAt
        self.event = event
    }
}

public struct SessionHUDCoordinator: Sendable {
    public private(set) var presentation: SessionHUDPresentation?

    private let duration: TimeInterval
    private var previousUpdate: SessionUpdate
    private var nextSequence: UInt
    private var consumedEventIDs: Set<UUID>

    public init(
        initialUpdate: SessionUpdate,
        duration: TimeInterval = 1.8
    ) {
        self.presentation = nil
        self.duration = duration
        self.previousUpdate = initialUpdate
        self.nextSequence = 1
        self.consumedEventIDs = initialUpdate.event.map { [$0.id] } ?? []
    }

    @discardableResult
    public mutating func observe(
        _ update: SessionUpdate,
        enabled: Bool,
        at now: Date
    ) -> SessionHUDPresentation? {
        defer { previousUpdate = update }

        let eventWasNew: Bool
        if let event = update.event {
            eventWasNew = consumedEventIDs.insert(event.id).inserted
        } else {
            eventWasNew = false
        }

        guard enabled else {
            presentation = nil
            return nil
        }

        let wasInSession = Self.isInSession(previousUpdate.state)
        let isInSession = Self.isInSession(update.state)

        if eventWasNew, let event = update.event {
            present(Self.kind(for: event.outcome), at: now, event: event)
        } else if update.event == nil,
                  let outcome = update.outcome,
                  previousUpdate.outcome != outcome {
            present(Self.kind(for: outcome), at: now)
        } else if !wasInSession, isInSession {
            present(.started, at: now)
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

    private mutating func present(
        _ kind: SessionHUDKind,
        at now: Date,
        event: SessionEvent? = nil
    ) {
        presentation = SessionHUDPresentation(
            sequence: nextSequence,
            kind: kind,
            dismissAt: now.addingTimeInterval(duration),
            event: event
        )
        nextSequence &+= 1
    }

    private static func kind(for outcome: SessionOutcome) -> SessionHUDKind {
        switch outcome {
        case .completed:
            return .completed
        case .away:
            return .away
        case .cancelled:
            return .cancelled
        }
    }

    private static func isInSession(_ state: SessionState) -> Bool {
        state == .running || state == .awayGrace
    }
}
