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

    var statusSymbol: String {
        observation.isActive ? "bolt.circle.fill" : "moon.zzz.fill"
    }
}
