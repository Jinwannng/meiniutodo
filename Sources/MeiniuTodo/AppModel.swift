import MeiniuTodoCore
import SwiftUI

@MainActor
final class ActivityModel: ObservableObject {
    @Published private(set) var observation = ActivityObservation(
        state: .waiting,
        observedAt: Date(),
        secondsSinceLastInput: nil
    )

    private let detector: ActivityDetector
    private let onObservation: ((ActivityObservation) -> Void)?

    init(onObservation: ((ActivityObservation) -> Void)? = nil) {
        self.onObservation = onObservation
        let detector = ActivityDetector()
        self.detector = detector
        Task { [weak self] in
            await detector.setObservationHandler { [weak self] observation in
                self?.observation = observation
                self?.onObservation?(observation)
            }
            await detector.start()
        }
    }

    var statusTitle: String {
        observation.isActive ? "Activity" : "Waiting"
    }

    var statusSymbol: String {
        observation.isActive ? "bolt.fill" : "circle"
    }

    var inputAgeDescription: String {
        guard let age = observation.secondsSinceLastInput else {
            return "No qualifying input observed"
        }
        return "Last qualifying input: \(Self.format(age: age)) ago"
    }

    var lifecycleDescription: String? {
        guard let signal = observation.systemSignal else { return nil }
        switch signal {
        case .systemWillSleep: return "System is going to sleep"
        case .systemDidWake: return "System woke"
        case .screensDidSleep: return "Display is asleep"
        case .screensDidWake: return "Display woke"
        case .sessionDidResignActive: return "User session became inactive"
        case .sessionDidBecomeActive: return "User session became active"
        }
    }

    private static func format(age: TimeInterval) -> String {
        if age < 1 { return "less than 1 second" }
        let seconds = Int(age.rounded())
        return seconds == 1 ? "1 second" : "\(seconds) seconds"
    }
}
