import ServiceManagement
import SwiftUI

enum LaunchAtLoginStatusMessage {
    case approvalRequired
    case itemUnavailable
    case statusUnavailable
}

@MainActor
final class LaunchAtLoginModel: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var statusMessage: LaunchAtLoginStatusMessage?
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
            statusMessage = nil
        case .requiresApproval:
            isEnabled = true
            statusMessage = .approvalRequired
        case .notRegistered:
            isEnabled = false
            statusMessage = nil
        case .notFound:
            isEnabled = false
            statusMessage = .itemUnavailable
        @unknown default:
            isEnabled = false
            statusMessage = .statusUnavailable
        }
    }
}
