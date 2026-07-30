import Foundation

public struct ActivityStreakSnapshot: Equatable, Sendable {
    public let startedAt: Date

    public init(startedAt: Date) {
        self.startedAt = startedAt
    }

    public func duration(at now: Date) -> TimeInterval {
        max(0, now.timeIntervalSince(startedAt))
    }
}

public struct ActivityStreakTracker: Sendable {
    public private(set) var snapshot: ActivityStreakSnapshot?

    public init() {}

    @discardableResult
    public mutating func observe(
        _ observation: ActivityObservation,
        awayGracePeriod: TimeInterval
    ) -> ActivityStreakSnapshot? {
        if let signal = observation.systemSignal {
            switch signal {
            case .systemWillSleep, .screensDidSleep, .sessionDidResignActive:
                snapshot = nil
            case .systemDidWake, .screensDidWake, .sessionDidBecomeActive:
                break
            }
            return snapshot
        }

        if observation.isActive {
            if snapshot == nil {
                snapshot = ActivityStreakSnapshot(
                    startedAt: observation.observedAt
                )
            }
        } else if let inputAge = observation.secondsSinceLastInput,
                  inputAge >= awayGracePeriod {
            snapshot = nil
        }
        return snapshot
    }
}

public struct AwayReturnReceipt: Codable, Equatable, Sendable {
    public static let lifetime: TimeInterval = 12 * 60 * 60

    public let eventID: UUID
    public let endedAt: Date
    public let actualDuration: TimeInterval
    public let deliveryContext: SessionDeliveryContext

    public init(
        eventID: UUID,
        endedAt: Date,
        actualDuration: TimeInterval,
        deliveryContext: SessionDeliveryContext
    ) {
        self.eventID = eventID
        self.endedAt = endedAt
        self.actualDuration = actualDuration
        self.deliveryContext = deliveryContext
    }

    public init?(event: SessionEvent) {
        guard event.outcome == .away else { return nil }
        self.init(
            eventID: event.id,
            endedAt: event.endedAt,
            actualDuration: event.actualDuration,
            deliveryContext: event.deliveryContext
        )
    }

    public func isEligible(at now: Date) -> Bool {
        now >= endedAt && now.timeIntervalSince(endedAt) <= Self.lifetime
    }
}

public enum AwayReturnReceiptStoreKey {
    public static let pending = "meiniuTodo.feedback.pendingAwayReturnReceipt"
}

public struct UserDefaultsAwayReturnReceiptStore {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> AwayReturnReceipt? {
        guard let data = defaults.data(
            forKey: AwayReturnReceiptStoreKey.pending
        ) else {
            return nil
        }
        return try? decoder.decode(AwayReturnReceipt.self, from: data)
    }

    public func save(_ receipt: AwayReturnReceipt) {
        guard let data = try? encoder.encode(receipt) else { return }
        defaults.set(data, forKey: AwayReturnReceiptStoreKey.pending)
    }

    public func clear() {
        defaults.removeObject(forKey: AwayReturnReceiptStoreKey.pending)
    }
}
