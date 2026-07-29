import AppKit
import MeiniuTodoCore
import SwiftUI

struct MenuBarPanelView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel
    @ObservedObject var panelModel: MenuBarPanelModel
    @ObservedObject var languageModel: AppLanguageModel

    @StateObject private var launchAtLoginModel = LaunchAtLoginModel()
    @State private var primaryButtonHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                if sessionModel.isRunning {
                    sessionModel.stop()
                } else {
                    sessionModel.start()
                }
            } label: {
                Text(primaryButtonTitle)
                    .font(.body.monospacedDigit())
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .onHover { primaryButtonHovered = $0 }

            SessionSettingsTabsView(
                sessionModel: sessionModel,
                activityModel: activityModel,
                launchAtLoginModel: launchAtLoginModel,
                languageModel: languageModel,
                selectedTab: $panelModel.selectedTab
            )

            if let lastOutcome = sessionModel.lastOutcome {
                Text(languageModel.text.lastSession(lastOutcome))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(width: 300, alignment: .leading)
        .onAppear {
            launchAtLoginModel.refresh()
        }
    }

    private var primaryButtonTitle: String {
        if sessionModel.isRunning {
            if primaryButtonHovered {
                return languageModel.text[.stopSession]
            }
            return sessionModel.remainingDescription
                ?? languageModel.text.sessionState(sessionModel.update.state)
        }

        return languageModel.text[.startSession]
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var prepareForExplicitQuit: (() -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    func applicationShouldTerminate(
        _ sender: NSApplication
    ) -> NSApplication.TerminateReply {
        prepareForExplicitQuit?()
        return .terminateNow
    }
}

@main
struct MeiniuTodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var activityModel: ActivityModel
    @StateObject private var sessionModel: SessionModel
    @StateObject private var languageModel: AppLanguageModel
    @StateObject private var statusItemController: StatusItemController

    init() {
        let sessionModel = SessionModel()
        let languageModel = AppLanguageModel()
        let activityModel = ActivityModel { observation in
            sessionModel.receive(observation)
        }

        _sessionModel = StateObject(wrappedValue: sessionModel)
        _activityModel = StateObject(wrappedValue: activityModel)
        _languageModel = StateObject(wrappedValue: languageModel)
        _statusItemController = StateObject(
            wrappedValue: StatusItemController(
                sessionModel: sessionModel,
                activityModel: activityModel,
                languageModel: languageModel
            )
        )
        appDelegate.prepareForExplicitQuit = {
            sessionModel.prepareForExplicitQuit()
        }
    }

    var body: some Scene {
        Settings {
            SessionSettingsView(
                sessionModel: sessionModel,
                activityModel: activityModel,
                languageModel: languageModel
            )
        }
        .defaultSize(width: 360, height: 240)
        .windowResizability(.contentSize)
    }
}
