import AppKit
import MeiniuTodoCore
import SwiftUI

enum MenuBarPanelLayout {
    static let width: CGFloat = 340
    static let scrollContentHeight: CGFloat = 300
}

struct MenuBarPanelView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel
    @ObservedObject var panelModel: MenuBarPanelModel
    @ObservedObject var languageModel: AppLanguageModel

    @StateObject private var launchAtLoginModel = LaunchAtLoginModel()
    @State private var primaryButtonHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                if sessionModel.isRunning {
                    sessionModel.stop()
                } else {
                    sessionModel.start()
                }
            } label: {
                Text(primaryButtonTitle)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .frame(maxWidth: .infinity)
            }
            .modifier(SessionPrimaryButtonStyle())
            .onHover { primaryButtonHovered = $0 }

            if sessionModel.isRunning {
                HStack(spacing: 8) {
                    Button {
                        sessionModel.extend(by: 5 * 60)
                    } label: {
                        Label(
                            languageModel.text.extendSession(minutes: 5),
                            systemImage: "clock.badge.plus"
                        )
                        .frame(maxWidth: .infinity)
                    }

                    Button {
                        sessionModel.extend(by: 10 * 60)
                    } label: {
                        Label(
                            languageModel.text.extendSession(minutes: 10),
                            systemImage: "clock.badge.plus"
                        )
                        .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .contain)
            }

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
        .frame(width: MenuBarPanelLayout.width)
        .fixedSize(horizontal: false, vertical: true)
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

private struct SessionPrimaryButtonStyle: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content
                .buttonStyle(.glassProminent)
                .controlSize(.large)
        } else {
            content
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var prepareForExplicitQuit: (() -> Void)?
    var handleExternalCommand: ((ExternalSessionCommand) -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSAppleEventManager.shared().removeEventHandler(
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func applicationShouldTerminate(
        _ sender: NSApplication
    ) -> NSApplication.TerminateReply {
        prepareForExplicitQuit?()
        return .terminateNow
    }

    @objc
    private func handleGetURLEvent(
        _ event: NSAppleEventDescriptor,
        withReplyEvent replyEvent: NSAppleEventDescriptor
    ) {
        guard let value = event.paramDescriptor(
            forKeyword: AEKeyword(keyDirectObject)
        )?.stringValue,
        let url = URL(string: value),
        let command = ExternalSessionCommand(url: url) else {
            return
        }
        handleExternalCommand?(command)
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
        let statusItemController = StatusItemController(
            sessionModel: sessionModel,
            activityModel: activityModel,
            languageModel: languageModel
        )

        _sessionModel = StateObject(wrappedValue: sessionModel)
        _activityModel = StateObject(wrappedValue: activityModel)
        _languageModel = StateObject(wrappedValue: languageModel)
        _statusItemController = StateObject(
            wrappedValue: statusItemController
        )
        appDelegate.prepareForExplicitQuit = {
            sessionModel.prepareForExplicitQuit()
        }
        appDelegate.handleExternalCommand = { command in
            if sessionModel.handle(command) {
                statusItemController.showPopover()
            }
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
