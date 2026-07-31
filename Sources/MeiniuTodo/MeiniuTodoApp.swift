import AppKit
import MeiniuTodoCore
import SwiftUI

enum MenuBarPanelLayout {
    static let width: CGFloat = 300
    static let tabContentHeight: CGFloat = 300

    static func contentHeight(for _: MenuBarPanelTab) -> CGFloat {
        tabContentHeight
    }

    static func panelHeight(
        for tab: MenuBarPanelTab,
        isRunning: Bool,
        hasLastOutcome: Bool
    ) -> CGFloat {
        let verticalPadding: CGFloat = 24
        let primaryButtonHeight: CGFloat = 38
        let extensionButtonsHeight: CGFloat = isRunning ? 42 : 0
        let tabSelectorHeight: CGFloat = 40
        let layoutSpacing: CGFloat = 24
        let outcomeHeight: CGFloat = hasLastOutcome ? 22 : 0

        return verticalPadding
            + primaryButtonHeight
            + extensionButtonsHeight
            + tabSelectorHeight
            + layoutSpacing
            + contentHeight(for: tab)
            + outcomeHeight
    }

    static func size(
        for tab: MenuBarPanelTab,
        isRunning: Bool,
        hasLastOutcome: Bool
    ) -> CGSize {
        CGSize(
            width: width,
            height: panelHeight(
                for: tab,
                isRunning: isRunning,
                hasLastOutcome: hasLastOutcome
            )
        )
    }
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
            .buttonStyle(LiquidPrimaryButtonStyle())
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
                    }
                    .buttonStyle(
                        SessionExtensionButtonStyle(
                            tint: Color(nsColor: .controlAccentColor)
                        )
                    )

                    Button {
                        sessionModel.extend(by: 10 * 60)
                    } label: {
                        Label(
                            languageModel.text.extendSession(minutes: 10),
                            systemImage: "clock.badge.plus"
                        )
                    }
                    .buttonStyle(
                        SessionExtensionButtonStyle(
                            tint: Color(nsColor: .controlAccentColor)
                        )
                    )
                }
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
        .frame(
            width: MenuBarPanelLayout.width,
            height: MenuBarPanelLayout.panelHeight(
                for: panelModel.selectedTab,
                isRunning: sessionModel.isRunning,
                hasLastOutcome: sessionModel.lastOutcome != nil
            ),
            alignment: .topLeading
        )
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

private struct SessionExtensionButtonStyle: ButtonStyle {
    let tint: Color

    private let shape = RoundedRectangle(
        cornerRadius: 9,
        style: .continuous
    )

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.medium))
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(
                tint.opacity(configuration.isPressed ? 0.20 : 0.10),
                in: shape
            )
            .contentShape(shape)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(
                .easeOut(duration: 0.12),
                value: configuration.isPressed
            )
    }
}

private struct LiquidPrimaryButtonStyle: ButtonStyle {
    private let shape = RoundedRectangle(
        cornerRadius: 9,
        style: .continuous
    )

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if #available(macOS 26.0, *) {
            configuration.label
                .foregroundStyle(.white)
                .padding(.vertical, 8)
                .background(
                    Color(nsColor: .controlAccentColor).opacity(0.58),
                    in: shape
                )
                .glassEffect(
                    .regular.tint(
                        Color(nsColor: .controlAccentColor).opacity(0.78)
                    ),
                    in: shape
                )
                .overlay {
                    shape.strokeBorder(
                        Color.white.opacity(0.18),
                        lineWidth: 0.8
                    )
                }
                .opacity(configuration.isPressed ? 0.82 : 1)
                .scaleEffect(configuration.isPressed ? 0.985 : 1)
        } else {
            configuration.label
                .foregroundStyle(.white)
                .padding(.vertical, 8)
                .background(
                    LinearGradient(
                        colors: [
                            Color(nsColor: .controlAccentColor).opacity(0.90),
                            Color(nsColor: .controlAccentColor),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: shape
                )
                .overlay {
                    shape.strokeBorder(
                        Color.white.opacity(0.16),
                        lineWidth: 0.8
                    )
                }
                .opacity(configuration.isPressed ? 0.82 : 1)
                .scaleEffect(configuration.isPressed ? 0.985 : 1)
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
