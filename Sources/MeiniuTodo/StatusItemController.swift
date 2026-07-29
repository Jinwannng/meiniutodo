import AppKit
import Combine
import SwiftUI

@MainActor
final class MenuBarPanelModel: ObservableObject {
    @Published var selectedTab = MenuBarPanelTab.timing
}

@MainActor
final class StatusItemController: NSObject, ObservableObject, NSPopoverDelegate {
    private let sessionModel: SessionModel
    private let activityModel: ActivityModel
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private let panelModel = MenuBarPanelModel()

    private var sessionObservation: AnyCancellable?
    private var statusItemUpdatePending = false

    init(sessionModel: SessionModel, activityModel: ActivityModel) {
        self.sessionModel = sessionModel
        self.activityModel = activityModel
        self.statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        super.init()

        configureStatusItem()
        configurePopover()
        observeSession()
        updateStatusItem()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleStatusItemClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageLeading
    }

    private func configurePopover() {
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        popover.contentViewController = NSHostingController(
            rootView: MenuBarPanelView(
                sessionModel: sessionModel,
                activityModel: activityModel,
                panelModel: panelModel
            )
        )
    }

    private func observeSession() {
        sessionObservation = sessionModel.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateStatusItem()
            }
        }
    }

    private func updateStatusItem() {
        guard !popover.isShown else {
            statusItemUpdatePending = true
            return
        }

        applyStatusItemUpdate()
    }

    private func applyStatusItemUpdate() {
        statusItemUpdatePending = false
        guard let button = statusItem.button else { return }

        let image = NSImage(
            systemSymbolName: sessionModel.stateSymbol,
            accessibilityDescription: sessionModel.stateTitle
        )
        image?.isTemplate = true
        button.image = image
        button.title = sessionModel.menuBarTitle == "MeiniuTodo"
            ? ""
            : " " + sessionModel.menuBarTitle
        button.toolTip = "MeiniuTodo — " + sessionModel.stateTitle
        button.setAccessibilityLabel(sessionModel.stateTitle)
    }

    func popoverDidClose(_ notification: Notification) {
        if statusItemUpdatePending {
            applyStatusItemUpdate()
        }
    }

    @objc
    private func handleStatusItemClick() {
        guard let event = NSApp.currentEvent else { return }

        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(
                relativeTo: button.bounds,
                of: button,
                preferredEdge: .minY
            )
        }
    }

    private func showContextMenu() {
        popover.performClose(nil)

        let menu = makeContextMenu()
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    private func makeContextMenu() -> NSMenu {
        let menu = NSMenu()

        let stateItem = NSMenuItem(
            title: sessionModel.stateTitle,
            action: nil,
            keyEquivalent: ""
        )
        stateItem.image = NSImage(
            systemSymbolName: sessionModel.stateSymbol,
            accessibilityDescription: sessionModel.stateTitle
        )
        menu.addItem(stateItem)
        menu.addItem(.separator())

        let sessionAction = NSMenuItem(
            title: sessionModel.isRunning ? "Stop" : "Start",
            action: #selector(toggleSession),
            keyEquivalent: ""
        )
        sessionAction.target = self
        menu.addItem(sessionAction)

        let settingsItem = NSMenuItem(
            title: "Settings",
            action: #selector(showSettingsFromMenu),
            keyEquivalent: ""
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit MeiniuTodo",
            action: #selector(quit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    @objc
    private func toggleSession() {
        if sessionModel.isRunning {
            sessionModel.stop()
        } else {
            sessionModel.start()
        }
    }

    @objc
    private func showSettingsFromMenu() {
        showSettings()
    }

    private func showSettings() {
        panelModel.selectedTab = .settings
        if !popover.isShown {
            togglePopover()
        }
    }

    @objc
    private func quit() {
        NSApp.terminate(nil)
    }
}
