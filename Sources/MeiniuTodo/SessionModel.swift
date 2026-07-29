import Foundation
import MeiniuTodoCore
import SwiftUI

@MainActor
final class SessionModel: ObservableObject {
    @Published private(set) var update: SessionUpdate
    @Published private(set) var lastOutcome: SessionOutcome?
    @Published private(set) var configuration: SessionConfiguration

    private var engine: SessionEngine
    private let settingsStore: UserDefaultsSessionSettingsStore
    private var timer: Timer?

    init(
        settingsStore: UserDefaultsSessionSettingsStore = .init()
    ) {
        self.settingsStore = settingsStore
        let configuration = settingsStore.load()
        self.configuration = configuration

        var engine = SessionEngine(configuration: configuration)
        self.update = engine.handle(.advance(to: Date()))
        self.engine = engine

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    deinit {
        timer?.invalidate()
    }

    var stateTitle: String {
        switch update.state {
        case .waiting:
            return "Waiting"
        case .qualifying:
            return "Qualifying"
        case .running:
            return "Running"
        case .awayGrace:
            return "Away Grace"
        }
    }

    var stateSymbol: String {
        switch update.state {
        case .waiting:
            return "circle"
        case .qualifying:
            return "hourglass"
        case .running:
            return "timer"
        case .awayGrace:
            return "figure.walk"
        }
    }

    var menuBarTitle: String {
        guard let remaining = update.remaining else {
            return "MeiniuTodo"
        }
        return "Session " + Self.format(remaining: remaining)
    }

    var remainingDescription: String? {
        guard let remaining = update.remaining else { return nil }
        return Self.format(remaining: remaining)
    }

    var isRunning: Bool {
        update.state == .running || update.state == .awayGrace
    }

    func start() {
        lastOutcome = nil
        apply(engine.handle(.start(at: Date())))
    }

    func stop() {
        apply(engine.handle(.stop(at: Date())))
    }

    func receive(_ observation: ActivityObservation) {
        if let signal = observation.systemSignal {
            switch signal {
            case .systemWillSleep,
                 .screensDidSleep,
                 .sessionDidResignActive:
                apply(engine.handle(.systemAway(at: observation.observedAt)))
            case .systemDidWake,
                 .screensDidWake,
                 .sessionDidBecomeActive:
                apply(
                    engine.handle(
                        .systemAvailable(
                            isActive: observation.isActive,
                            at: observation.observedAt
                        )
                    )
                )
            }
            return
        }

        apply(
            engine.handle(
                .activity(isActive: observation.isActive, at: observation.observedAt)
            )
        )
    }

    func updateSettings(
        activationWindow: TimeInterval? = nil,
        awayGracePeriod: TimeInterval? = nil,
        autoStartEnabled: Bool? = nil
    ) {
        var newConfiguration = configuration
        if let activationWindow {
            newConfiguration.activationWindow = activationWindow
        }
        if let awayGracePeriod {
            newConfiguration.awayGracePeriod = awayGracePeriod
        }
        if let autoStartEnabled {
            newConfiguration.autoStartEnabled = autoStartEnabled
        }

        configuration = newConfiguration
        settingsStore.save(newConfiguration)
        apply(
            engine.handle(
                .settingsChanged(configuration: newConfiguration, at: Date())
            )
        )
    }

    private func refresh() {
        apply(engine.handle(.advance(to: Date())))
    }

    private func apply(_ update: SessionUpdate) {
        self.update = update
        if update.state == .running, update.outcome == nil {
            lastOutcome = nil
        }
        if let outcome = update.outcome {
            lastOutcome = outcome
        }
    }

    private static func format(remaining: TimeInterval) -> String {
        let totalSeconds = max(0, Int(remaining.rounded(.up)))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

extension SessionOutcome {
    var title: String {
        switch self {
        case .completed:
            return "Completed"
        case .away:
            return "Away"
        case .cancelled:
            return "Cancelled"
        }
    }
}
