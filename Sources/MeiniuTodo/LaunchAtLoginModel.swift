import ServiceManagement
import SwiftUI

@MainActor
final class LaunchAtLoginModel: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var statusDescription: String?
    @Published private(set) var errorDescription: String?

    private let service: SMAppService

    init(service: SMAppService = .mainApp) {
        self.service = service
        refresh()
    }

    func setEnabled(_ enabled: Bool) {
        errorDescription = nil

        do {
            if enabled {
                if service.status != .enabled {
                    try service.register()
                }
            } else if service.status != .notRegistered {
                try service.unregister()
            }
        } catch {
            errorDescription = error.localizedDescription
        }

        refresh()
    }

    func refresh() {
        switch service.status {
        case .enabled:
            isEnabled = true
            statusDescription = nil
        case .requiresApproval:
            isEnabled = true
            statusDescription = "Approval is required in System Settings."
        case .notRegistered:
            isEnabled = false
            statusDescription = nil
        case .notFound:
            isEnabled = false
            statusDescription = "The login item is unavailable for this app bundle."
        @unknown default:
            isEnabled = false
            statusDescription = "The login item status is unavailable."
        }
    }
}
