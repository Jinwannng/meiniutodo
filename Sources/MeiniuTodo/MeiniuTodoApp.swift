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

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}

@main
struct MeiniuTodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var activityModel = ActivityModel()
    @StateObject private var sessionModel = SessionModel()

    init() {
        let sessionModel = SessionModel()
        _sessionModel = StateObject(wrappedValue: sessionModel)
        _activityModel = StateObject(
            wrappedValue: ActivityModel { observation in
                sessionModel.receive(observation)
            }
        )
    }

    var body: some Scene {
        MenuBarExtra {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("MeiniuTodo")
                        .font(.headline)

                    Label(
                        sessionModel.stateTitle,
                        systemImage: sessionModel.stateSymbol
                    )

                    if let remainingDescription = sessionModel.remainingDescription {
                        Text("Remaining: " + remainingDescription)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let lastOutcome = sessionModel.lastOutcome {
                        Text("Last Session: \(lastOutcome.title)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 4) {
                    Label(
                        activityModel.statusTitle,
                        systemImage: activityModel.statusSymbol
                    )

                    Text(activityModel.inputAgeDescription)
                        .font(.caption)

                    if let lifecycleDescription = activityModel.lifecycleDescription {
                        Text(lifecycleDescription)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 2) {
                    if sessionModel.isRunning {
                        Button("Stop") {
                            sessionModel.stop()
                        }
                    } else {
                        Button("Start") {
                            sessionModel.start()
                        }
                    }

                    SettingsMenuButton()

                    Button("Quit") {
                        NSApplication.shared.terminate(nil)
                    }
                }
                .buttonStyle(MenuBarActionButtonStyle())
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .frame(width: 280, alignment: .leading)
        } label: {
            Label(sessionModel.menuBarTitle, systemImage: sessionModel.stateSymbol)
                .accessibilityLabel(sessionModel.stateTitle)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SessionSettingsView(sessionModel: sessionModel)
        }
        .defaultSize(width: 360, height: 340)
        .windowResizability(.contentSize)
    }
}
