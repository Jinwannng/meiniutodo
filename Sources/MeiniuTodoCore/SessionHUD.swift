import Foundation

public enum SessionHUDKind: Equatable, Sendable {
    case started
    case completed
    case away
    case returnedAfterAway
    case cancelled
}

public enum SessionHUDPlacement {
    public static let physicalBottomInset: CGFloat = 96
    public static let visibleFrameBottomInset: CGFloat = 24
    public static let visibleFrameTopInset: CGFloat = 24

    public static func frame(
        for size: CGSize,
        screenFrame: CGRect,
        visibleFrame: CGRect,
        position: SessionHUDPosition = .bottom
    ) -> CGRect {
        let originY: CGFloat
        switch position {
        case .bottom:
            let requestedY = max(
                screenFrame.minY + physicalBottomInset,
                visibleFrame.minY + visibleFrameBottomInset
            )
            originY = clampedOriginY(
                requestedY,
                size: size,
                screenFrame: screenFrame
            )
        case .top:
            let requestedY = min(
                screenFrame.maxY - size.height,
                visibleFrame.maxY - visibleFrameTopInset - size.height
            )
            originY = clampedOriginY(
                requestedY,
                size: size,
                screenFrame: screenFrame
            )
        }

        return CGRect(
            x: screenFrame.midX - size.width / 2,
            y: originY,
            width: size.width,
            height: size.height
        )
    }

    private static func clampedOriginY(
        _ requestedY: CGFloat,
        size: CGSize,
        screenFrame: CGRect
    ) -> CGFloat {
        let maximumY = max(screenFrame.minY, screenFrame.maxY - size.height)
        return min(max(requestedY, screenFrame.minY), maximumY)
    }
}

public struct SessionHUDMotionFrames: Equatable, Sendable {
    public let initial: CGRect
    public let overshoot: CGRect
    public let exit: CGRect

    public init(initial: CGRect, overshoot: CGRect, exit: CGRect) {
        self.initial = initial
        self.overshoot = overshoot
        self.exit = exit
    }
}

public enum SessionHUDMotion {
    public static func frames(
        around finalFrame: CGRect,
        position: SessionHUDPosition
    ) -> SessionHUDMotionFrames {
        let edgeDirection: CGFloat = position == .bottom ? -1 : 1
        return SessionHUDMotionFrames(
            initial: scaled(
                finalFrame,
                by: 0.965,
                offsetY: edgeDirection * 7
            ),
            overshoot: scaled(
                finalFrame,
                by: 1.01,
                offsetY: edgeDirection * -1.5
            ),
            exit: scaled(
                finalFrame,
                by: 0.985,
                offsetY: edgeDirection * 5
            )
        )
    }

    private static func scaled(
        _ frame: CGRect,
        by scale: CGFloat,
        offsetY: CGFloat
    ) -> CGRect {
        let width = frame.width * scale
        let height = frame.height * scale
        return CGRect(
            x: frame.midX - width / 2,
            y: frame.midY - height / 2 + offsetY,
            width: width,
            height: height
        )
    }
}

public struct SessionHUDPresentation: Equatable, Sendable {
    public let sequence: UInt
    public let kind: SessionHUDKind
    public let dismissAt: Date
    public let event: SessionEvent?
    public let returnReceipt: AwayReturnReceipt?
    public let intensity: SessionFeedbackIntensity

    public init(
        sequence: UInt,
        kind: SessionHUDKind,
        dismissAt: Date,
        event: SessionEvent? = nil,
        returnReceipt: AwayReturnReceipt? = nil,
        intensity: SessionFeedbackIntensity = .strongest
    ) {
        self.sequence = sequence
        self.kind = kind
        self.dismissAt = dismissAt
        self.event = event
        self.returnReceipt = returnReceipt
        self.intensity = intensity
    }
}

public struct SessionHUDCoordinator: Sendable {
    public private(set) var presentation: SessionHUDPresentation?

    private var duration: TimeInterval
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
        at now: Date,
        configuration: SessionConfiguration = .default
    ) -> SessionHUDPresentation? {
        duration = configuration.hudDuration.seconds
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
            present(
                SessionFeedbackPolicy.hudKind(for: event.outcome),
                at: now,
                event: event,
                intensity: Self.intensity(for: event)
            )
        } else if update.event == nil,
                  let outcome = update.outcome,
                  previousUpdate.outcome != outcome {
            present(SessionFeedbackPolicy.hudKind(for: outcome), at: now)
        } else if !wasInSession, isInSession {
            let startMode = update.startMode ?? .manual
            if let kind = SessionFeedbackPolicy.startHUDKind(
                for: startMode,
                configuration: configuration
            ) {
                present(kind, at: now)
            }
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

    @discardableResult
    public mutating func presentReturnReceipt(
        _ receipt: AwayReturnReceipt,
        enabled: Bool,
        at now: Date,
        configuration: SessionConfiguration = .default
    ) -> SessionHUDPresentation? {
        guard enabled else { return nil }
        duration = configuration.hudDuration.seconds
        presentation = SessionHUDPresentation(
            sequence: nextSequence,
            kind: .returnedAfterAway,
            dismissAt: now.addingTimeInterval(duration),
            returnReceipt: receipt,
            intensity: .muted
        )
        nextSequence &+= 1
        return presentation
    }

    private mutating func present(
        _ kind: SessionHUDKind,
        at now: Date,
        event: SessionEvent? = nil,
        intensity: SessionFeedbackIntensity = .strongest
    ) {
        presentation = SessionHUDPresentation(
            sequence: nextSequence,
            kind: kind,
            dismissAt: now.addingTimeInterval(duration),
            event: event,
            intensity: intensity
        )
        nextSequence &+= 1
    }

    private static func intensity(
        for event: SessionEvent
    ) -> SessionFeedbackIntensity {
        switch event.outcome {
        case .completed:
            return event.continuity == .uninterrupted
                ? .strongest
                : .medium
        case .away:
            return .muted
        case .cancelled:
            return .neutral
        }
    }

    private static func isInSession(_ state: SessionState) -> Bool {
        state == .running || state == .awayGrace
    }
}
