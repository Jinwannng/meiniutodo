import Foundation

/// The amount of attention a feedback event is allowed to ask for.
public enum SessionFeedbackIntensity: String, Codable, Equatable, Sendable {
    case strongest
    case medium
    case muted
    case neutral
}

/// The passive marker shown in the menu bar after a Session outcome.
public enum SessionOutcomeMarker: String, Codable, Equatable, Sendable {
    case completed
    case away
}

/// Semantic cue played by the local sound player across the Session lifecycle.
public enum SessionSoundCue: String, Codable, Equatable, Sendable {
    case startedManual
    case startedAutomatic
    case cancelled
    case completedStrong
    case completedMedium
}

/// The normalized decision shared by HUD, reminder, and menu-bar feedback.
/// Each delivery surface can consume only the channel it owns.
public struct SessionFeedbackDecision: Equatable, Sendable {
    public let event: SessionEvent
    public let hudKind: SessionHUDKind?
    public let intensity: SessionFeedbackIntensity
    public let reminder: SessionEndReminder?
    public let sound: SessionReminderSound
    public let playsSignatureSound: Bool
    public let soundCue: SessionSoundCue?
    public let marker: SessionOutcomeMarker?

    public init(
        event: SessionEvent,
        hudKind: SessionHUDKind?,
        intensity: SessionFeedbackIntensity,
        reminder: SessionEndReminder?,
        sound: SessionReminderSound,
        playsSignatureSound: Bool = false,
        soundCue: SessionSoundCue? = nil,
        marker: SessionOutcomeMarker?
    ) {
        self.event = event
        self.hudKind = hudKind
        self.intensity = intensity
        self.reminder = reminder
        self.sound = sound
        self.playsSignatureSound = playsSignatureSound
        self.soundCue = soundCue
        self.marker = marker
    }
}

/// Product policy for the first Meiniu Signal slice.
///
/// SessionEngine remains responsible for truth about state transitions. This
/// type only decides how one normalized SessionEvent is presented.
public enum SessionFeedbackPolicy {
    public static func startHUDKind(
        for mode: SessionStartMode,
        configuration: SessionConfiguration
    ) -> SessionHUDKind? {
        guard configuration.showsSessionHUD else { return nil }
        if mode == .automatic && !configuration.showsAutomaticStartHUD {
            return nil
        }
        return .started
    }

    public static func startSoundCue(
        for mode: SessionStartMode,
        configuration: SessionConfiguration
    ) -> SessionSoundCue? {
        guard configuration.soundMode != .off else { return nil }
        switch mode {
        case .manual:
            return .startedManual
        case .automatic:
            return .startedAutomatic
        }
    }

    public static func decision(
        for event: SessionEvent,
        configuration: SessionConfiguration
    ) -> SessionFeedbackDecision {
        let hudKind: SessionHUDKind?
        let intensity: SessionFeedbackIntensity
        let reminder: SessionEndReminder?
        let sound: SessionReminderSound
        let playsSignatureSound: Bool
        let soundCue: SessionSoundCue?
        let marker: SessionOutcomeMarker?

        switch event.outcome {
        case .completed:
            hudKind = configuration.showsSessionHUD ? .completed : nil
            intensity = event.continuity == .uninterrupted
                ? .strongest
                : .medium
            reminder = configuration.endRemindersEnabled ? .completed : nil
            let completionCue: SessionSoundCue = intensity == .strongest
                ? .completedStrong
                : .completedMedium

            switch configuration.soundMode {
            case .meiniuSignature:
                sound = .none
                playsSignatureSound = true
                soundCue = completionCue
            case .systemDefault:
                if reminder != nil {
                    sound = .default
                    playsSignatureSound = false
                    soundCue = nil
                } else {
                    sound = .none
                    playsSignatureSound = false
                    soundCue = completionCue
                }
            case .off:
                sound = .none
                playsSignatureSound = false
                soundCue = nil
            }

            marker = configuration.showsRecentOutcomeMarker
                ? .completed
                : nil
        case .away:
            hudKind = configuration.showsSessionHUD ? .away : nil
            intensity = .muted
            reminder = configuration.endRemindersEnabled ? .away : nil
            // Away is a quiet closure by default. A future setting can opt
            // into an additional tail without changing this event contract.
            sound = .none
            playsSignatureSound = false
            soundCue = nil
            marker = configuration.showsRecentOutcomeMarker ? .away : nil
        case .cancelled:
            hudKind = configuration.showsSessionHUD ? .cancelled : nil
            intensity = .neutral
            reminder = nil
            sound = .none
            if configuration.soundMode != .off {
                soundCue = .cancelled
                playsSignatureSound = configuration.soundMode == .meiniuSignature
            } else {
                soundCue = nil
                playsSignatureSound = false
            }
            marker = nil
        }

        return SessionFeedbackDecision(
            event: event,
            hudKind: hudKind,
            intensity: intensity,
            reminder: reminder,
            sound: sound,
            playsSignatureSound: playsSignatureSound,
            soundCue: soundCue,
            marker: marker
        )
    }

    public static func hudKind(for outcome: SessionOutcome) -> SessionHUDKind {
        switch outcome {
        case .completed:
            return .completed
        case .away:
            return .away
        case .cancelled:
            return .cancelled
        }
    }
}

/// The latest outcome kept for the passive menu-bar trace. It is deliberately
/// a single record rather than a history database.
public struct RecentSessionOutcome: Codable, Equatable, Sendable {
    public let id: UUID
    public let outcome: SessionOutcome
    public let endedAt: Date
    public let actualDuration: TimeInterval
    public let continuity: SessionContinuity
    public let deliveryContext: SessionDeliveryContext

    public init(
        id: UUID,
        outcome: SessionOutcome,
        endedAt: Date,
        actualDuration: TimeInterval,
        continuity: SessionContinuity,
        deliveryContext: SessionDeliveryContext = .live
    ) {
        self.id = id
        self.outcome = outcome
        self.endedAt = endedAt
        self.actualDuration = actualDuration
        self.continuity = continuity
        self.deliveryContext = deliveryContext
    }

    public init(event: SessionEvent) {
        self.init(
            id: event.id,
            outcome: event.outcome,
            endedAt: event.endedAt,
            actualDuration: event.actualDuration,
            continuity: event.continuity,
            deliveryContext: event.deliveryContext
        )
    }

    private enum CodingKeys: String, CodingKey {
        case id, outcome, endedAt, actualDuration, continuity, deliveryContext
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        outcome = try container.decode(SessionOutcome.self, forKey: .outcome)
        endedAt = try container.decode(Date.self, forKey: .endedAt)
        actualDuration = try container.decode(
            TimeInterval.self,
            forKey: .actualDuration
        )
        continuity = try container.decode(
            SessionContinuity.self,
            forKey: .continuity
        )
        deliveryContext = try container.decodeIfPresent(
            SessionDeliveryContext.self,
            forKey: .deliveryContext
        ) ?? .live
    }
}

public enum RecentSessionOutcomeStoreKey {
    public static let latest = "meiniuTodo.feedback.latestOutcome"
}

public struct UserDefaultsRecentSessionOutcomeStore {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> RecentSessionOutcome? {
        guard let data = defaults.data(
            forKey: RecentSessionOutcomeStoreKey.latest
        ) else {
            return nil
        }
        return try? decoder.decode(RecentSessionOutcome.self, from: data)
    }

    public func save(_ outcome: RecentSessionOutcome) {
        guard let data = try? encoder.encode(outcome) else { return }
        defaults.set(data, forKey: RecentSessionOutcomeStoreKey.latest)
    }

    public func clear() {
        defaults.removeObject(forKey: RecentSessionOutcomeStoreKey.latest)
    }
}
