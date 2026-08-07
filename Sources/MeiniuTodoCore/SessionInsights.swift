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

public struct DailySessionSummary: Codable, Equatable, Sendable {
    public private(set) var dayIdentifier: String
    public private(set) var completedCount: Int
    public private(set) var completedDuration: TimeInterval
    public private(set) var awayCount: Int
    public private(set) var cancelledCount: Int

    public init(dayIdentifier: String) {
        self.dayIdentifier = dayIdentifier
        self.completedCount = 0
        self.completedDuration = 0
        self.awayCount = 0
        self.cancelledCount = 0
    }

    public static func dayIdentifier(
        for date: Date,
        calendar: Calendar = .current
    ) -> String {
        let components = calendar.dateComponents(
            [.year, .month, .day],
            from: date
        )
        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
    }

    public mutating func roll(
        to now: Date,
        calendar: Calendar = .current
    ) {
        let current = Self.dayIdentifier(for: now, calendar: calendar)
        if dayIdentifier != current {
            self = Self(dayIdentifier: current)
        }
    }

    @discardableResult
    public mutating func record(
        _ event: SessionEvent,
        now: Date,
        calendar: Calendar = .current
    ) -> Bool {
        roll(to: now, calendar: calendar)
        guard Self.dayIdentifier(for: event.endedAt, calendar: calendar)
                == dayIdentifier else {
            return false
        }
        switch event.outcome {
        case .completed:
            completedCount += 1
            completedDuration += event.actualDuration
        case .away:
            awayCount += 1
        case .cancelled:
            cancelledCount += 1
        }
        return true
    }
}

public enum DailySessionSummaryStoreKey {
    public static let current = "meiniuTodo.insights.dailySummary"
}

public struct UserDefaultsDailySessionSummaryStore {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load(now: Date = Date()) -> DailySessionSummary {
        if let data = defaults.data(forKey: DailySessionSummaryStoreKey.current),
           var summary = try? decoder.decode(DailySessionSummary.self, from: data) {
            summary.roll(to: now)
            return summary
        }
        return DailySessionSummary(
            dayIdentifier: DailySessionSummary.dayIdentifier(for: now)
        )
    }

    public func save(_ summary: DailySessionSummary) {
        guard let data = try? encoder.encode(summary) else { return }
        defaults.set(data, forKey: DailySessionSummaryStoreKey.current)
    }
}
