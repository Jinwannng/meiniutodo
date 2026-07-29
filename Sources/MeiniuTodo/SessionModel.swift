import Foundation
import MeiniuTodoCore
import SwiftUI

@MainActor
final class SessionModel: ObservableObject {
    @Published private(set) var update: SessionUpdate
    @Published private(set) var lastOutcome: SessionOutcome?
    @Published private(set) var configuration: SessionConfiguration
    @Published private(set) var reminderStatusDescription: String?

    private var runtime: SessionRuntime
    private let settingsStore: UserDefaultsSessionSettingsStore
    private let reminderCoordinator: SessionReminderCoordinator
    private var timer: Timer?

    init(
        settingsStore: UserDefaultsSessionSettingsStore = .init(),
        sessionStore: UserDefaultsSessionStore = .init(),
        reminderCoordinator: SessionReminderCoordinator = .init(
            client: UserNotificationReminderClient()
        )
    ) {
        self.settingsStore = settingsStore
        self.reminderCoordinator = reminderCoordinator
        let configuration = settingsStore.load()
        self.configuration = configuration
        self.reminderStatusDescription = nil
        settingsStore.save(configuration)

        let runtime = SessionRuntime(
            configuration: configuration,
            store: sessionStore,
            now: Date()
        )
        self.update = runtime.update
        self.lastOutcome = runtime.update.outcome
        self.runtime = runtime

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refresh()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        if let outcome = update.outcome {
            let remindersEnabled = configuration.endRemindersEnabled
            Task {
                await reminderCoordinator.handle(
                    outcome: outcome,
                    enabled: remindersEnabled
                )
            }
        }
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
        guard configuration.showsRemainingTime,
              let remaining = update.remaining else {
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
        apply(runtime.handle(.start(at: Date())))
    }

    func stop() {
        apply(runtime.handle(.stop(at: Date())))
    }

    func prepareForExplicitQuit() {
        apply(runtime.cancelForExplicitQuit(at: Date()))
    }

    func receive(_ observation: ActivityObservation) {
        if let signal = observation.systemSignal {
            switch signal {
            case .systemWillSleep,
                 .screensDidSleep,
                 .sessionDidResignActive:
                apply(runtime.handle(.systemAway(at: observation.observedAt)))
            case .systemDidWake,
                 .screensDidWake,
                 .sessionDidBecomeActive:
                apply(
                    runtime.handle(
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
            runtime.handle(
                .activity(isActive: observation.isActive, at: observation.observedAt)
            )
        )
    }

    func updateSettings(_ configuration: SessionConfiguration) {
        let newConfiguration = configuration.validated()

        self.configuration = newConfiguration
        settingsStore.save(newConfiguration)
        apply(
            runtime.handle(
                .settingsChanged(configuration: newConfiguration, at: Date())
            )
        )
    }

    func setEndRemindersEnabled(_ enabled: Bool) {
        guard enabled else {
            reminderStatusDescription = nil
            updateEndReminderSetting(false)
            return
        }

        reminderStatusDescription = "Requesting notification permission…"
        Task { [weak self] in
            guard let self else { return }
            let authorized = await reminderCoordinator.enable()
            updateEndReminderSetting(authorized)
            reminderStatusDescription = authorized
                ? nil
                : "Notifications are disabled in System Settings."
        }
    }

    private func refresh() {
        apply(runtime.handle(.advance(to: Date())))
    }

    private func apply(_ update: SessionUpdate) {
        self.update = update
        if update.state == .running, update.outcome == nil {
            lastOutcome = nil
        }
        if let outcome = update.outcome {
            lastOutcome = outcome
            let remindersEnabled = configuration.endRemindersEnabled
            Task {
                await reminderCoordinator.handle(
                    outcome: outcome,
                    enabled: remindersEnabled
                )
            }
        }
    }

    private func updateEndReminderSetting(_ enabled: Bool) {
        var configuration = configuration
        configuration.endRemindersEnabled = enabled
        updateSettings(configuration)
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
