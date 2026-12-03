import Foundation
import MeiniuTodoCore
import SwiftUI

enum ReminderStatus {
    case requestingPermission
    case notificationsDisabled
}

@MainActor
final class SessionModel: ObservableObject {
    @Published private(set) var update: SessionUpdate
    @Published private(set) var lastOutcome: SessionOutcome?
    @Published private(set) var configuration: SessionConfiguration
    @Published private(set) var reminderStatus: ReminderStatus?
    @Published private(set) var recentOutcome: RecentSessionOutcome?
    @Published private(set) var passiveEngagementIsSupportingSession = false
    @Published private(set) var activityStreak: ActivityStreakSnapshot?
    @Published private(set) var returnReceiptPresentation: AwayReturnReceipt?
    @Published private(set) var dailySummary: DailySessionSummary

    private var runtime: SessionRuntime
    private let settingsStore: UserDefaultsSessionSettingsStore
    private let recentOutcomeStore: UserDefaultsRecentSessionOutcomeStore
    private let returnReceiptStore: UserDefaultsAwayReturnReceiptStore
    private let dailySummaryStore: UserDefaultsDailySessionSummaryStore
    private let reminderCoordinator: SessionReminderCoordinator
    private let passiveEngagementSource: any PassiveEngagementEvidenceSource
    private let signatureSoundPlayer = MeiniuSignatureSoundPlayer()
    private var timer: Timer?
    private var lastActivityIsActive = false
    private var deliveredFeedbackEventIDs: Set<UUID> = []
    private var lastPassiveEvidenceReadAt: Date?
    private var cachedPassiveSupport = false
    private var activityStreakTracker = ActivityStreakTracker()
    private var pendingReturnReceipt: AwayReturnReceipt?
    private var notificationDeliveryRequestID = 0
    private var isQuitting = false

    private static let passiveEvidencePollingInterval: TimeInterval = 15

    init(
        settingsStore: UserDefaultsSessionSettingsStore = .init(),
        sessionStore: UserDefaultsSessionStore = .init(),
        recentOutcomeStore: UserDefaultsRecentSessionOutcomeStore = .init(),
        returnReceiptStore: UserDefaultsAwayReturnReceiptStore = .init(),
        dailySummaryStore: UserDefaultsDailySessionSummaryStore = .init(),
        passiveEngagementSource: any PassiveEngagementEvidenceSource =
            IOPMPassiveEngagementEvidenceSource(),
        reminderCoordinator: SessionReminderCoordinator = .init(
            client: UserNotificationReminderClient()
        )
    ) {
        self.settingsStore = settingsStore
        self.recentOutcomeStore = recentOutcomeStore
        self.returnReceiptStore = returnReceiptStore
        self.dailySummaryStore = dailySummaryStore
        self.passiveEngagementSource = passiveEngagementSource
        self.reminderCoordinator = reminderCoordinator
        let configuration = settingsStore.load()
        self.configuration = configuration
        self.reminderStatus = nil
        self.recentOutcome = recentOutcomeStore.load()
        self.pendingReturnReceipt = returnReceiptStore.load()
        self.dailySummary = dailySummaryStore.load()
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

        if let event = runtime.update.event {
            processFeedback(for: event)
        }

        if update.event == nil, let outcome = update.outcome {
            let remindersEnabled = configuration.endRemindersEnabled
            Task {
                await reminderCoordinator.handle(
                    outcome: outcome,
                    enabled: remindersEnabled,
                    soundEnabled: configuration.soundMode == .systemDefault
                )
            }
        }
    }

    deinit {
        timer?.invalidate()
    }

    var remainingDescription: String? {
        guard let remaining = update.remaining else { return nil }
        return Self.format(remaining: remaining)
    }

    var isRunning: Bool {
        update.state == .running || update.state == .awayGrace
    }

    var isInFinalWarning: Bool {
        guard configuration.showsFinalWarning,
              isRunning,
              let remaining = update.remaining else {
            return false
        }
        return remaining > 0 && remaining <= 2 * 60
    }

    func start() {
        clearRecentOutcome()
        clearPendingReturnReceipt()
        lastOutcome = nil
        apply(runtime.handle(.start(at: Date())))
    }

    func stop() {
        apply(runtime.handle(.stop(at: Date())))
    }

    func extend(by interval: TimeInterval) {
        apply(runtime.handle(.extend(by: interval, at: Date())))
    }

    @discardableResult
    func handle(_ command: ExternalSessionCommand) -> Bool {
        switch command {
        case .start:
            if !isRunning { start() }
        case .stop:
            if isRunning { stop() }
        case .toggle:
            isRunning ? stop() : start()
        case .extend(let minutes):
            if isRunning { extend(by: TimeInterval(minutes * 60)) }
        case .show:
            return true
        }
        return false
    }

    func prepareForExplicitQuit() {
        isQuitting = true
        apply(runtime.cancelForExplicitQuit(at: Date()))
    }

    func receive(_ observation: ActivityObservation) {
        activityStreak = activityStreakTracker.observe(
            observation,
            awayGracePeriod: configuration.awayGracePeriod
        )
        consumeReturnReceiptIfNeeded(for: observation)

        let awaySignal: Bool
        if let signal = observation.systemSignal {
            awaySignal = signal == .systemWillSleep
                || signal == .screensDidSleep
                || signal == .sessionDidResignActive
        } else {
            awaySignal = false
        }

        if recentOutcome?.outcome == .completed,
           lastActivityIsActive,
           (!observation.isActive || awaySignal) {
            clearRecentOutcome()
        }
        lastActivityIsActive = observation.isActive

        if let signal = observation.systemSignal {
            passiveEngagementIsSupportingSession = false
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

        if !observation.isActive,
           passiveEngagementSupportsSession(at: observation.observedAt) {
            passiveEngagementIsSupportingSession = true
            apply(
                runtime.handle(
                    .passiveEngagement(
                        isPresent: true,
                        at: observation.observedAt
                    )
                )
            )
            return
        }

        passiveEngagementIsSupportingSession = false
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
        if !newConfiguration.showsRecentOutcomeMarker {
            clearRecentOutcome()
        }
        if !newConfiguration.passiveMediaAssistanceEnabled {
            resetPassiveEngagement()
        }
        apply(
            runtime.handle(
                .settingsChanged(configuration: newConfiguration, at: Date())
            )
        )
    }

    func setNotificationDelivery(
        _ delivery: SessionNotificationDelivery
    ) {
        notificationDeliveryRequestID &+= 1
        let requestID = notificationDeliveryRequestID

        guard delivery == .notificationCenter else {
            reminderStatus = nil
            updateSettings(
                configuration.applying(notificationDelivery: .hud)
            )
            return
        }

        reminderStatus = .requestingPermission
        Task { [weak self] in
            guard let self else { return }
            let authorized = await reminderCoordinator.enable()
            guard requestID == notificationDeliveryRequestID else { return }
            updateSettings(
                configuration.applying(
                    notificationDelivery: authorized
                        ? .notificationCenter
                        : .hud
                )
            )
            reminderStatus = authorized
                ? nil
                : .notificationsDisabled
        }
    }

    func clearAwayMarkerOnMenuOpen() {
        guard recentOutcome?.outcome == .away else { return }
        clearRecentOutcome()
    }

    func previewSound() {
        guard configuration.soundMode != .off else { return }
        signatureSoundPlayer.play(
            cue: .completedStrong,
            mode: configuration.soundMode,
            volume: configuration.soundVolume
        )
    }

    private func clearRecentOutcome() {
        guard recentOutcome != nil else { return }
        recentOutcome = nil
        recentOutcomeStore.clear()
    }

    private func refresh() {
        var currentSummary = dailySummary
        currentSummary.roll(to: Date())
        if currentSummary != dailySummary {
            dailySummary = currentSummary
            dailySummaryStore.save(currentSummary)
        }
        apply(runtime.handle(.advance(to: Date())))
    }

    private func apply(_ update: SessionUpdate) {
        let previousState = self.update.state
        self.update = update
        if !isRunning {
            resetPassiveEngagement()
        }
        if update.state == .running, update.outcome == nil {
            lastOutcome = nil
        }
        if !isQuitting,
           previousState != .running,
           previousState != .awayGrace,
           update.state == .running,
           let mode = update.startMode,
           let cue = SessionFeedbackPolicy.startSoundCue(
               for: mode,
               configuration: configuration
           ) {
            signatureSoundPlayer.play(
                cue: cue,
                mode: configuration.soundMode,
                volume: configuration.soundVolume
            )
        }
        if let event = update.event {
            lastOutcome = event.outcome
            processFeedback(for: event)
        } else if let outcome = update.outcome {
            lastOutcome = outcome
            let remindersEnabled = configuration.endRemindersEnabled
            Task {
                await reminderCoordinator.handle(
                    outcome: outcome,
                    enabled: remindersEnabled,
                    soundEnabled: configuration.soundMode == .systemDefault
                )
            }
        }
    }

    private func recordRecentOutcome(for event: SessionEvent) {
        let recent = RecentSessionOutcome(event: event)
        recentOutcome = recent
        recentOutcomeStore.save(recent)
    }

    private func processFeedback(for event: SessionEvent) {
        guard deliveredFeedbackEventIDs.insert(event.id).inserted else {
            return
        }

        if dailySummary.record(event, now: Date()) {
            dailySummaryStore.save(dailySummary)
        }

        let feedback = SessionFeedbackPolicy.decision(
            for: event,
            configuration: configuration
        )
        if feedback.marker != nil {
            recordRecentOutcome(for: event)
        } else {
            clearRecentOutcome()
        }
        if let receipt = AwayReturnReceipt(event: event) {
            pendingReturnReceipt = receipt
            returnReceiptStore.save(receipt)
        }
        if event.deliveryContext == .live,
           !isQuitting,
           let cue = feedback.soundCue {
            signatureSoundPlayer.play(
                cue: cue,
                mode: configuration.soundMode,
                volume: configuration.soundVolume
            )
        }
        Task {
            await reminderCoordinator.handle(
                event: event,
                enabled: feedback.reminder != nil,
                soundEnabled: feedback.sound == .default
            )
        }
    }

    private func passiveEngagementSupportsSession(at now: Date) -> Bool {
        guard configuration.passiveMediaAssistanceEnabled, isRunning else {
            return false
        }

        if let lastPassiveEvidenceReadAt,
           now.timeIntervalSince(lastPassiveEvidenceReadAt)
                < Self.passiveEvidencePollingInterval {
            return cachedPassiveSupport
        }

        lastPassiveEvidenceReadAt = now
        cachedPassiveSupport = passiveEngagementSource
            .currentEvidence()
            .supportsSessionContinuity
        return cachedPassiveSupport
    }

    private func resetPassiveEngagement() {
        passiveEngagementIsSupportingSession = false
        lastPassiveEvidenceReadAt = nil
        cachedPassiveSupport = false
    }

    private func consumeReturnReceiptIfNeeded(
        for observation: ActivityObservation
    ) {
        guard observation.isActive, let pendingReturnReceipt else { return }
        clearPendingReturnReceipt()
        guard pendingReturnReceipt.isEligible(at: observation.observedAt) else {
            return
        }
        returnReceiptPresentation = pendingReturnReceipt
    }

    private func clearPendingReturnReceipt() {
        pendingReturnReceipt = nil
        returnReceiptStore.clear()
    }

    private static func format(remaining: TimeInterval) -> String {
        let totalSeconds = max(0, Int(remaining.rounded(.up)))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
