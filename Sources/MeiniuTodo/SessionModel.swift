import Foundation
import MeiniuTodoCore
import SwiftUI

@MainActor
final class SessionModel: ObservableObject {
    @Published private(set) var update: SessionUpdate
    @Published private(set) var lastOutcome: SessionOutcome?

    private var engine: SessionEngine
    private var timer: Timer?

    init() {
        var engine = SessionEngine()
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
        case .running:
            return "Running"
        }
    }

    var stateSymbol: String {
        update.state == .running ? "timer" : "circle"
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
        update.state == .running
    }

    func start() {
        apply(engine.handle(.start(at: Date())))
    }

    func stop() {
        apply(engine.handle(.stop(at: Date())))
    }

    private func refresh() {
        apply(engine.handle(.advance(to: Date())))
    }

    private func apply(_ update: SessionUpdate) {
        self.update = update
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
