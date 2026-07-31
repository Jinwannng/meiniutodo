import AppKit
import Combine
import SwiftUI

@MainActor
final class MenuBarPanelModel: ObservableObject {
    @Published var selectedTab = MenuBarPanelTab.timing
}

@MainActor
final class StatusItemController: NSObject, ObservableObject, NSPopoverDelegate {
    private static let countdownFont =
        NSFont(
            name: "JetBrainsMono-Regular",
            size: NSFont.systemFontSize
        )
        ?? NSFont.monospacedDigitSystemFont(
            ofSize: NSFont.systemFontSize,
            weight: .regular
        )

    private static let menuBarIconResourceName = "MeiniuTodo-MenuBarIcon"

    private let sessionModel: SessionModel
    private let activityModel: ActivityModel
    private let languageModel: AppLanguageModel
    private let statusItem: NSStatusItem
    private let popover = NSPopover()
    private let panelModel = MenuBarPanelModel()
    private var hudController: SessionHUDController?

    private var sessionObservation: AnyCancellable?
    private var activityObservation: AnyCancellable?
    private var languageObservation: AnyCancellable?
    private var panelObservation: AnyCancellable?
    private var statusItemUpdatePending = false
    private var hasReservedCountdownWidth = false
    private var appliedPopoverSize: CGSize?

    init(
        sessionModel: SessionModel,
        activityModel: ActivityModel,
        languageModel: AppLanguageModel
    ) {
        self.sessionModel = sessionModel
        self.activityModel = activityModel
        self.languageModel = languageModel
        self.statusItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )

        super.init()

        hudController = SessionHUDController(
            sessionModel: sessionModel,
            languageModel: languageModel
        )
        configureStatusItem()
        configurePopover()
        observeSession()
        observeActivity()
        observeLanguage()
        observePanel()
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
        let hostingController = NSHostingController(
            rootView: MenuBarPanelView(
                sessionModel: sessionModel,
                activityModel: activityModel,
                panelModel: panelModel,
                languageModel: languageModel
            )
        )
        // The panel owns a stable frame. Avoid intermediate SwiftUI intrinsic
        // measurements being applied to the visible AppKit popover while tabs
        // are switching between pages of different heights.
        hostingController.sizingOptions = []
        popover.contentViewController = hostingController
        updatePopoverSize()
    }

    private func observeSession() {
        sessionObservation = sessionModel.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.updatePopoverSize()
                self?.updateStatusItem()
            }
        }
    }

    private func observeLanguage() {
        languageObservation = languageModel.$language.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.updatePopoverSize()
                self?.updateStatusItem()
            }
        }
    }

    private func observePanel() {
        panelObservation = panelModel.$selectedTab.sink {
            [weak self] selectedTab in
            self?.updatePopoverSize(for: selectedTab)
        }
    }

    private func observeActivity() {
        activityObservation = activityModel.$observation.sink { [weak self] _ in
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

    private func updatePopoverSize(for tab: MenuBarPanelTab? = nil) {
        let size = MenuBarPanelLayout.size(
            for: tab ?? panelModel.selectedTab,
            isRunning: sessionModel.isRunning,
            hasLastOutcome: sessionModel.lastOutcome != nil
        )
        guard appliedPopoverSize != size else { return }

        popover.contentViewController?.preferredContentSize = size
        popover.contentSize = size
        appliedPopoverSize = size
    }

    private func applyStatusItemUpdate() {
        statusItemUpdatePending = false
        guard let button = statusItem.button else { return }

        let stateTitle = displayedStateTitle
        let finalWarning = sessionModel.isInFinalWarning
        let image = menuBarIcon(
            accessibilityDescription: stateTitle
        )
            ?? NSImage(
                systemSymbolName: displayedStateSymbol,
                accessibilityDescription: stateTitle
            )
        image?.isTemplate = true
        image?.size = NSSize(width: 18, height: 18)
        button.image = image
        button.contentTintColor = finalWarning ? .systemOrange : nil
        if sessionModel.configuration.showsRemainingTime,
           let remaining = sessionModel.remainingDescription {
            let title = languageModel.text.menuBarCountdown(
                remaining: remaining
            )
            reserveCountdownWidthIfNeeded(for: button)
            button.attributedTitle = countdownTitle(
                title,
                warning: finalWarning
            )
        } else {
            button.attributedTitle = NSAttributedString(string: "")
            if hasReservedCountdownWidth {
                statusItem.length = NSStatusItem.variableLength
                hasReservedCountdownWidth = false
            }
        }
        button.toolTip = "MeiniuTodo — " + stateTitle
        button.setAccessibilityLabel(stateTitle)
    }

    private func reserveCountdownWidthIfNeeded(
        for button: NSStatusBarButton
    ) {
        guard !hasReservedCountdownWidth else { return }

        // Measure the real button, including its current SF Symbol and AppKit
        // padding, instead of guessing the status item width from font metrics.
        button.attributedTitle = countdownTitle(
            "000:00",
            warning: false
        )
        button.sizeToFit()
        statusItem.length = max(
            button.fittingSize.width,
            NSStatusItem.squareLength
        )
        hasReservedCountdownWidth = true
    }

    private func countdownTitle(
        _ text: String,
        warning: Bool
    ) -> NSAttributedString {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: Self.countdownFont
        ]
        if warning {
            attributes[.foregroundColor] = NSColor.systemOrange
        }

        return NSAttributedString(
            string: " " + text,
            attributes: attributes
        )
    }

    func popoverDidClose(_ notification: Notification) {
        if statusItemUpdatePending {
            applyStatusItemUpdate()
        }
    }

    @objc
    private func handleStatusItemClick() {
        guard let event = NSApp.currentEvent else { return }
        hudController?.noteMenuBarInteraction(
            on: statusItem.button?.window?.screen
        )

        if event.type == .rightMouseUp {
            sessionModel.clearAwayMarkerOnMenuOpen()
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    func showPopover() {
        guard let button = statusItem.button else { return }

        guard !popover.isShown else {
            popover.contentViewController?.view.window?.makeKey()
            return
        }
        sessionModel.clearAwayMarkerOnMenuOpen()
        updatePopoverSize()
        NSApp.activate(ignoringOtherApps: true)
        popover.show(
            relativeTo: button.bounds,
            of: button,
            preferredEdge: .minY
        )
        popover.contentViewController?.view.window?.makeKey()
    }

    private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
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
        let text = languageModel.text
        let stateTitle = displayedStateTitle

        let stateItem = NSMenuItem(
            title: stateTitle,
            action: nil,
            keyEquivalent: ""
        )
        let stateImage = menuBarIcon(
            accessibilityDescription: stateTitle
        )
            ?? NSImage(
                systemSymbolName: displayedStateSymbol,
                accessibilityDescription: stateTitle
            )
        stateImage?.isTemplate = true
        stateImage?.size = NSSize(width: 16, height: 16)
        stateItem.image = stateImage
        menu.addItem(stateItem)
        menu.addItem(.separator())

        let aboutItem = NSMenuItem(
            title: text[.about],
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: text[.quit],
            action: #selector(quit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    private var displayedStateTitle: String {
        let stateTitle: String
        if sessionModel.update.state == .waiting {
            stateTitle = languageModel.text.activityStatus(
                isActive: activityModel.observation.isActive
            )
        } else {
            stateTitle = languageModel.text.sessionState(sessionModel.update.state)
        }

        guard sessionModel.configuration.showsRecentOutcomeMarker,
              sessionModel.update.state == .waiting,
              let recentOutcome = sessionModel.recentOutcome else {
            return stateTitle
        }
        return languageModel.text.recentOutcome(
            stateTitle,
            outcome: recentOutcome.outcome
        )
    }

    private var displayedStateSymbol: String {
        switch sessionModel.update.state {
        case .waiting:
            if sessionModel.configuration.showsRecentOutcomeMarker,
               let outcome = sessionModel.recentOutcome?.outcome {
                return outcome == .completed
                    ? "checkmark.circle.fill"
                    : "figure.walk.circle.fill"
            }
            return activityModel.statusSymbol
        case .qualifying:
            return "hourglass.circle.fill"
        case .running:
            return "timer"
        case .awayGrace:
            return "figure.walk.motion"
        }
    }

    private func menuBarIcon(
        accessibilityDescription: String
    ) -> NSImage? {
        guard let url = Bundle.main.url(
            forResource: Self.menuBarIconResourceName,
            withExtension: "png"
        ),
        let image = NSImage(contentsOf: url) else {
            return nil
        }

        image.accessibilityDescription = accessibilityDescription
        return image
    }

    @objc
    private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel()
    }

    @objc
    private func quit() {
        NSApp.terminate(nil)
    }
}
