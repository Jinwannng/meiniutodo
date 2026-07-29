import AppKit
import CoreGraphics
import Foundation
import OSLog

public enum ActivityState: String, Equatable, Sendable {
    case waiting
    case active
}

public enum SystemSignal: String, Equatable, Sendable {
    case systemWillSleep
    case systemDidWake
    case screensDidSleep
    case screensDidWake
    case sessionDidResignActive
    case sessionDidBecomeActive
}

public struct ActivityObservation: Equatable, Sendable {
    public let state: ActivityState
    public let observedAt: Date
    public let secondsSinceLastInput: TimeInterval?
    public let systemSignal: SystemSignal?

    public init(
        state: ActivityState,
        observedAt: Date,
        secondsSinceLastInput: TimeInterval?,
        systemSignal: SystemSignal? = nil
    ) {
        self.state = state
        self.observedAt = observedAt
        self.secondsSinceLastInput = secondsSinceLastInput
        self.systemSignal = systemSignal
    }

    public var isActive: Bool {
        state == .active
    }
}

public struct ActivityDetectorConfiguration: Equatable, Sendable {
    public var activeInputWindow: TimeInterval
    public var pollingInterval: TimeInterval
    public var timerTolerance: TimeInterval

    public init(
        activeInputWindow: TimeInterval = 2.5,
        pollingInterval: TimeInterval = 1.0,
        timerTolerance: TimeInterval = 0.25
    ) {
        self.activeInputWindow = activeInputWindow
        self.pollingInterval = pollingInterval
        self.timerTolerance = timerTolerance
    }
}

public protocol InputAgeSource: Sendable {
    func secondsSinceLastQualifyingInput() -> TimeInterval?
}

/// Reads only elapsed time since the last qualifying event. It never opens an
/// event tap and never inspects the event's content.
public struct CGEventInputAgeSource: InputAgeSource {
    public static let qualifyingEventTypes: [CGEventType] = [
        .keyDown,
        .flagsChanged,
        .leftMouseDown,
        .rightMouseDown,
        .otherMouseDown,
        .mouseMoved,
        .leftMouseDragged,
        .rightMouseDragged,
        .otherMouseDragged,
        .scrollWheel
    ]

    public init() {}

    public func secondsSinceLastQualifyingInput() -> TimeInterval? {
        let ages = Self.qualifyingEventTypes.map {
            CGEventSource.secondsSinceLastEventType(
                .combinedSessionState,
                eventType: $0
            )
        }

        return ages
            .filter { $0.isFinite && $0 >= 0 }
            .min()
    }
}

/// Converts a private input-age reading plus system lifecycle signals into a
/// small, deterministic observation. Product policy belongs in SessionEngine;
/// this module only answers whether there is recent device Activity.
public struct ActivityDetectorEvaluator: Sendable {
    public let configuration: ActivityDetectorConfiguration

    public init(configuration: ActivityDetectorConfiguration = .init()) {
        self.configuration = configuration
    }

    public func evaluate(
        now: Date,
        inputAge: TimeInterval?,
        systemAway: Bool,
        signal: SystemSignal? = nil
    ) -> ActivityObservation {
        let normalizedAge: TimeInterval?
        if let age = inputAge, age.isFinite, age >= 0 {
            normalizedAge = age
        } else {
            normalizedAge = nil
        }

        let isActive = !systemAway && normalizedAge.map {
            $0 <= configuration.activeInputWindow
        } == true

        return ActivityObservation(
            state: isActive ? .active : .waiting,
            observedAt: now,
            secondsSinceLastInput: normalizedAge,
            systemSignal: signal
        )
    }
}

/// Runtime adapter for the menu bar app. Polling is intentionally slow and
/// tolerant: the app needs an input age, not a stream of input events.
public typealias ActivityObservationHandler = @Sendable @MainActor (ActivityObservation) -> Void

/// The runtime adapter owns its low-frequency timer off the menu bar's main
/// run loop. Only the privacy-safe observation crosses back to the UI actor.
public actor ActivityDetector {
    private var onObservation: ActivityObservationHandler?

    private let source: any InputAgeSource
    private let evaluator: ActivityDetectorEvaluator
    private let clock: @Sendable () -> Date
    private let logger = Logger(
        subsystem: "com.jinwannng.meiniutodo",
        category: "activity"
    )
    private var timer: DispatchSourceTimer?
    private var notificationTokens: [NSObjectProtocol] = []
    private var systemAway = false
    private var lastLoggedState: ActivityState?

    public init(
        source: any InputAgeSource = CGEventInputAgeSource(),
        configuration: ActivityDetectorConfiguration = .init(),
        clock: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.source = source
        self.evaluator = ActivityDetectorEvaluator(configuration: configuration)
        self.clock = clock
    }

    public func setObservationHandler(_ handler: ActivityObservationHandler?) {
        onObservation = handler
    }

    public func start() {
        guard timer == nil else { return }

        logger.info(
            "Activity detector starting; interval=\(self.evaluator.configuration.pollingInterval, privacy: .public)s tolerance=\(self.evaluator.configuration.timerTolerance, privacy: .public)s"
        )
        installLifecycleObservers()
        poll()

        let pollingTimer = DispatchSource.makeTimerSource(
            queue: DispatchQueue(
                label: "com.jinwannng.meiniutodo.activity",
                qos: .utility
            )
        )
        let interval = DispatchTimeInterval.nanoseconds(
            Int(evaluator.configuration.pollingInterval * 1_000_000_000)
        )
        let tolerance = DispatchTimeInterval.nanoseconds(
            Int(evaluator.configuration.timerTolerance * 1_000_000_000)
        )
        pollingTimer.schedule(
            deadline: .now(),
            repeating: interval,
            leeway: tolerance
        )
        pollingTimer.setEventHandler { [weak self] in
            guard let self else { return }
            Task {
                await self.poll()
            }
        }
        pollingTimer.resume()
        timer = pollingTimer
    }

    public func stop() {
        timer?.setEventHandler {}
        timer?.cancel()
        timer = nil

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        notificationTokens.forEach { token in
            workspaceCenter.removeObserver(token)
        }
        notificationTokens.removeAll()
        logger.info("Activity detector stopped")
    }

    private func poll(signal: SystemSignal? = nil) {
        let observation = evaluator.evaluate(
            now: clock(),
            inputAge: source.secondsSinceLastQualifyingInput(),
            systemAway: systemAway,
            signal: signal
        )
        if observation.state != lastLoggedState || signal != nil {
            let signalDescription = signal?.rawValue ?? "none"
            logger.debug(
                "Activity state=\(observation.state.rawValue, privacy: .public) signal=\(signalDescription, privacy: .public)"
            )
            lastLoggedState = observation.state
        }
        let handler = onObservation
        if let handler {
            Task { @MainActor in
                handler(observation)
            }
        }
    }

    private func receive(_ signal: SystemSignal) {
        switch signal {
        case .systemWillSleep, .screensDidSleep, .sessionDidResignActive:
            systemAway = true
        case .systemDidWake, .screensDidWake, .sessionDidBecomeActive:
            systemAway = false
        }

        poll(signal: signal)
    }

    private func installLifecycleObservers() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        let workspaceSignals: [(Notification.Name, SystemSignal)] = [
            (NSWorkspace.willSleepNotification, .systemWillSleep),
            (NSWorkspace.didWakeNotification, .systemDidWake),
            (NSWorkspace.screensDidSleepNotification, .screensDidSleep),
            (NSWorkspace.screensDidWakeNotification, .screensDidWake),
            (NSWorkspace.sessionDidResignActiveNotification, .sessionDidResignActive),
            (NSWorkspace.sessionDidBecomeActiveNotification, .sessionDidBecomeActive)
        ]

        workspaceSignals.forEach { name, signal in
            let token = workspaceCenter.addObserver(
                forName: name,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                guard let self else { return }
                Task {
                    await self.receive(signal)
                }
            }
            notificationTokens.append(token)
        }
    }
}
