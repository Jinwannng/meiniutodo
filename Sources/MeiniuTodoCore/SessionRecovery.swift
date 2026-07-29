import Foundation

public struct ActiveSessionSnapshot: Codable, Equatable, Sendable {
    public let id: UUID
    public let startedAt: Date
    public let deadline: Date
    public let mostRecentActivityAt: Date?
    public let startMode: SessionStartMode
    public let state: SessionState
    public let awayDeadline: Date?
    public let duration: TimeInterval
    public let awayGracePeriod: TimeInterval
    public let activityIsActive: Bool

    public init(
        id: UUID,
        startedAt: Date,
        deadline: Date,
        mostRecentActivityAt: Date?,
        startMode: SessionStartMode,
        state: SessionState,
        awayDeadline: Date?,
        duration: TimeInterval,
        awayGracePeriod: TimeInterval,
        activityIsActive: Bool
    ) {
        self.id = id
        self.startedAt = startedAt
        self.deadline = deadline
        self.mostRecentActivityAt = mostRecentActivityAt
        self.startMode = startMode
        self.state = state
        self.awayDeadline = awayDeadline
        self.duration = duration
        self.awayGracePeriod = awayGracePeriod
        self.activityIsActive = activityIsActive
    }

    var isValid: Bool {
        guard startedAt.timeIntervalSince1970.isFinite,
              deadline.timeIntervalSince1970.isFinite,
              duration.isFinite,
              duration > 0,
              awayGracePeriod.isFinite,
              awayGracePeriod > 0,
              deadline > startedAt,
              abs(deadline.timeIntervalSince(startedAt) - duration) < 0.001
        else {
            return false
        }

        switch state {
        case .running:
            return awayDeadline == nil
        case .awayGrace:
            guard let awayDeadline else { return false }
            return awayDeadline.timeIntervalSince1970.isFinite
                && awayDeadline > startedAt
                && !activityIsActive
        case .waiting, .qualifying:
            return false
        }
    }
}

public enum SessionRecoveryState: Codable, Equatable, Sendable {
    case active(ActiveSessionSnapshot)
    case suppressed
}

public protocol SessionStore: AnyObject {
    func load() -> SessionRecoveryState?
    func save(_ state: SessionRecoveryState)
    func clear()
}

public enum SessionStoreKey {
    public static let recoveryState = "meiniuTodo.session.recoveryState"
}

public final class UserDefaultsSessionStore: SessionStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> SessionRecoveryState? {
        guard let data = defaults.data(forKey: SessionStoreKey.recoveryState) else {
            return nil
        }

        do {
            return try decoder.decode(SessionRecoveryState.self, from: data)
        } catch {
            clear()
            return nil
        }
    }

    public func save(_ state: SessionRecoveryState) {
        guard let data = try? encoder.encode(state) else {
            clear()
            return
        }
        defaults.set(data, forKey: SessionStoreKey.recoveryState)
    }

    public func clear() {
        defaults.removeObject(forKey: SessionStoreKey.recoveryState)
    }
}

public struct SessionRuntime {
    public private(set) var update: SessionUpdate

    private var engine: SessionEngine
    private let store: any SessionStore

    public init(
        configuration: SessionConfiguration = .default,
        store: any SessionStore,
        now: Date
    ) {
        self.store = store

        switch store.load() {
        case .active(let snapshot) where snapshot.isValid:
            var engine = SessionEngine(
                configuration: configuration,
                restoring: snapshot
            )
            self.update = engine.handle(.advance(to: now))
            self.engine = engine
        case .active:
            store.clear()
            var engine = SessionEngine(configuration: configuration)
            self.update = engine.handle(.advance(to: now))
            self.engine = engine
        case .suppressed:
            var engine = SessionEngine(
                configuration: configuration,
                autoStartSuppressed: true
            )
            self.update = engine.handle(.advance(to: now))
            self.engine = engine
        case nil:
            var engine = SessionEngine(configuration: configuration)
            self.update = engine.handle(.advance(to: now))
            self.engine = engine
        }

        persistRecoveryState()
    }

    @discardableResult
    public mutating func handle(_ command: SessionCommand) -> SessionUpdate {
        let update = engine.handle(command)
        self.update = update
        persistRecoveryState()
        return update
    }

    @discardableResult
    public mutating func cancelForExplicitQuit(at now: Date) -> SessionUpdate {
        let update = engine.handle(.stop(at: now))
        self.update = update
        store.clear()
        return update
    }

    private func persistRecoveryState() {
        if let snapshot = engine.recoverySnapshot {
            store.save(.active(snapshot))
        } else if engine.isAutoStartSuppressed {
            store.save(.suppressed)
        } else {
            store.clear()
        }
    }
}
