import AppKit
import MeiniuTodoCore
import SwiftUI

private struct MenuBarActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        MenuBarActionButtonBody(configuration: configuration)
    }
}

private struct MenuBarActionButtonBody: View {
    let configuration: ButtonStyleConfiguration

    @State private var isHovering = false

    var body: some View {
        configuration.label
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .background {
                RoundedRectangle(cornerRadius: 7)
                    .fill(backgroundColor)
            }
            .opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.12), value: isHovering)
            .onHover { isHovering = $0 }
    }

    private var backgroundColor: Color {
        if configuration.isPressed {
            return Color.accentColor.opacity(0.28)
        }

        if isHovering {
            return Color.primary.opacity(0.09)
        }

        return .clear
    }
}

struct MenuBarPanelView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel
    @ObservedObject var panelModel: MenuBarPanelModel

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
                selectedTab: $panelModel.selectedTab
            )

            if let lastOutcome = sessionModel.lastOutcome {
                Text("Last Session: \(lastOutcome.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                HStack {
                    Text("Quit")
                    Spacer()
                    Text("⌘ Q")
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(MenuBarActionButtonStyle())
            .keyboardShortcut("q")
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
                return "Stop Session"
            }
            return sessionModel.remainingDescription ?? sessionModel.stateTitle
        }

        return "Start Session"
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
    @StateObject private var statusItemController: StatusItemController

    init() {
        let sessionModel = SessionModel()
        let activityModel = ActivityModel { observation in
            sessionModel.receive(observation)
        }

        _sessionModel = StateObject(wrappedValue: sessionModel)
        _activityModel = StateObject(wrappedValue: activityModel)
        _statusItemController = StateObject(
            wrappedValue: StatusItemController(
                sessionModel: sessionModel,
                activityModel: activityModel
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
                activityModel: activityModel
            )
        }
        .defaultSize(width: 360, height: 240)
        .windowResizability(.contentSize)
    }
}
