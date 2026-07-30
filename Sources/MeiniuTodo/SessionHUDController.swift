import AppKit
import Combine
import MeiniuTodoCore
import QuartzCore
import SwiftUI

private final class SessionHUDPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private struct SessionHUDView: View {
    let presentation: SessionHUDPresentation
    let text: AppLocalization

    @Environment(\.accessibilityReduceTransparency)
    private var reduceTransparency

    private let shape = RoundedRectangle(
        cornerRadius: 15,
        style: .continuous
    )

    var body: some View {
        surface
            .shadow(
                color: Color.black.opacity(0.08),
                radius: 14,
                x: 0,
                y: 3
            )
            .padding(8)
            .frame(width: 280, height: 72)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(localized.title)
            .accessibilityValue(localized.detail)
    }

    private var chrome: some View {
        content
            .frame(width: 264, height: 56)
    }

    @ViewBuilder
    private var surface: some View {
        if reduceTransparency {
            chrome
                .background {
                    ZStack {
                        shape.fill(Color(nsColor: .windowBackgroundColor))
                        shape.fill(semanticTint)
                    }
                }
                .overlay {
                    shape.strokeBorder(
                        Color.primary.opacity(0.14),
                        lineWidth: 0.75
                    )
                }
        } else if #available(macOS 26.0, *) {
            chrome
                .glassEffect(
                    .regular.tint(semanticTint),
                    in: shape
                )
        } else {
            chrome
                .background {
                    ZStack {
                        shape.fill(.regularMaterial)
                        shape.fill(semanticTint)
                    }
                }
                .overlay {
                    shape.strokeBorder(
                        Color.primary.opacity(0.10),
                        lineWidth: 0.75
                    )
                }
        }
    }

    private var content: some View {
        HStack(spacing: 10) {
            statusIcon

            Text(localized.title)
                .font(.system(size: 15.5, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .padding(.horizontal, 16)
    }

    private var localized: LocalizedSessionHUD {
        text.sessionHUD(
            presentation.kind,
            actualDuration: presentation.event?.actualDuration
                ?? presentation.returnReceipt?.actualDuration,
            continuity: presentation.event?.continuity,
            copySeed: presentation.event?.id
        )
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch presentation.kind {
        case .started:
            baseIcon("timer")
        case .completed:
            baseIcon("checkmark")
        case .away:
            baseIcon("figure.walk")
        case .returnedAfterAway:
            baseIcon("arrow.uturn.backward")
        case .cancelled:
            ZStack(alignment: .bottomTrailing) {
                baseIcon("timer")

                Image(systemName: "xmark")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(
                        Color(nsColor: .systemRed).opacity(0.78)
                    )
                    .offset(x: 5, y: 5)
            }
            .frame(width: 28, height: 28)
        }
    }

    private func baseIcon(_ symbolName: String) -> some View {
        Image(systemName: symbolName)
            .font(.system(size: 23, weight: .semibold))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.primary)
            .frame(width: 28, height: 28)
    }

    private var semanticTint: Color {
        let intensityMultiplier: Double
        switch presentation.intensity {
        case .strongest:
            intensityMultiplier = 1
        case .medium:
            intensityMultiplier = 0.68
        case .muted:
            intensityMultiplier = 0.45
        case .neutral:
            intensityMultiplier = 0.85
        }

        switch presentation.kind {
        case .started:
            return Color(nsColor: .systemGreen)
                .opacity(0.14 * intensityMultiplier)
        case .completed:
            return Color(nsColor: .systemBlue)
                .opacity(0.13 * intensityMultiplier)
        case .away:
            return Color(nsColor: .systemOrange)
                .opacity(0.15 * intensityMultiplier)
        case .returnedAfterAway:
            return Color(nsColor: .systemTeal)
                .opacity(0.13 * intensityMultiplier)
        case .cancelled:
            return Color(nsColor: .systemRed)
                .opacity(0.16 * intensityMultiplier)
        }
    }
}

@MainActor
final class SessionHUDController {
    private static let hudSize = NSSize(width: 280, height: 72)
    private static let initialRevealDelay: TimeInterval = 0.08

    private let sessionModel: SessionModel
    private let languageModel: AppLanguageModel

    private var coordinator: SessionHUDCoordinator
    private var panel: SessionHUDPanel?
    private var dismissTimer: Timer?
    private var revealTimer: Timer?
    private var sessionObservation: AnyCancellable?
    private var returnReceiptObservation: AnyCancellable?
    private var settingsObservation: AnyCancellable?
    private var languageObservation: AnyCancellable?
    private var visibleSequence: UInt?
    private weak var interactionScreen: NSScreen?
    private var interactionScreenRecordedAt: Date?

    init(
        sessionModel: SessionModel,
        languageModel: AppLanguageModel
    ) {
        self.sessionModel = sessionModel
        self.languageModel = languageModel
        self.coordinator = SessionHUDCoordinator(
            initialUpdate: sessionModel.update
        )

        observeSession()
        observeReturnReceipt()
        observeSettings()
        observeLanguage()
    }

    deinit {
        dismissTimer?.invalidate()
        revealTimer?.invalidate()
    }

    func noteMenuBarInteraction(on screen: NSScreen?) {
        interactionScreen = screen
        interactionScreenRecordedAt = Date()
    }

    private func observeSession() {
        sessionObservation = sessionModel.$update
            .dropFirst()
            .sink { [weak self] update in
                DispatchQueue.main.async {
                    self?.receive(update)
                }
            }
    }

    private func observeReturnReceipt() {
        returnReceiptObservation = sessionModel.$returnReceiptPresentation
            .compactMap { $0 }
            .sink { [weak self] receipt in
                DispatchQueue.main.async {
                    self?.receiveReturnReceipt(receipt)
                }
            }
    }

    private func receiveReturnReceipt(_ receipt: AwayReturnReceipt) {
        guard let presentation = coordinator.presentReturnReceipt(
            receipt,
            enabled: sessionModel.configuration.showsSessionHUD,
            at: Date(),
            configuration: sessionModel.configuration
        ) else {
            return
        }
        show(presentation)
    }

    private func observeSettings() {
        settingsObservation = sessionModel.$configuration
            .map(\.showsSessionHUD)
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] enabled in
                DispatchQueue.main.async {
                    self?.settingsChanged(enabled: enabled)
                }
            }
    }

    private func observeLanguage() {
        languageObservation = languageModel.$language
            .dropFirst()
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.refreshVisibleCopy()
                }
            }
    }

    private func receive(_ update: SessionUpdate) {
        let presentation = coordinator.observe(
            update,
            enabled: sessionModel.configuration.showsSessionHUD,
            at: Date(),
            configuration: sessionModel.configuration
        )

        guard let presentation else {
            dismissImmediately()
            return
        }

        guard presentation.sequence != visibleSequence else { return }
        show(presentation)
    }

    private func settingsChanged(enabled: Bool) {
        guard !enabled else { return }

        _ = coordinator.observe(
            sessionModel.update,
            enabled: false,
            at: Date(),
            configuration: sessionModel.configuration
        )
        dismissImmediately()
    }

    private func show(_ presentation: SessionHUDPresentation) {
        let panel = panel ?? makePanel(kind: presentation.kind)
        syncAppearance(of: panel)
        updateContent(of: panel, presentation: presentation)
        panel.setContentSize(Self.hudSize)
        panel.contentView?.layoutSubtreeIfNeeded()

        let screen = targetScreen()
        let finalFrame = SessionHUDPlacement.frame(
            for: Self.hudSize,
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame,
            position: sessionModel.configuration.hudPosition
        )
        let reduceMotion =
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let wasVisible = panel.isVisible
        let motion = SessionHUDMotion.frames(
            around: finalFrame,
            position: sessionModel.configuration.hudPosition
        )

        visibleSequence = presentation.sequence
        dismissTimer?.invalidate()
        revealTimer?.invalidate()
        revealTimer = nil

        if !wasVisible {
            panel.alphaValue = 0
            panel.setFrame(
                reduceMotion ? finalFrame : motion.initial,
                display: false
            )
            panel.orderFrontRegardless()
            panel.contentView?.displayIfNeeded()
        }

        let revealDelay = wasVisible || reduceMotion
            ? 0
            : Self.initialRevealDelay
        let sequence = presentation.sequence
        let animationDuration = reduceMotion
            ? 0
            : (wasVisible ? 0.12 : 0.22)
        let revealTimer = Timer(
            timeInterval: revealDelay,
            repeats: false
        ) { [weak self, weak panel] _ in
            Task { @MainActor [weak self, weak panel] in
                guard let self, let panel else { return }
                self.reveal(
                    panel,
                    to: finalFrame,
                    via: motion.overshoot,
                    duration: animationDuration,
                    sequence: sequence
                )
            }
        }
        RunLoop.main.add(revealTimer, forMode: .common)
        self.revealTimer = revealTimer

        scheduleDismissal(for: presentation)
        self.panel = panel
    }

    private func reveal(
        _ panel: SessionHUDPanel,
        to finalFrame: NSRect,
        via overshootFrame: NSRect,
        duration: TimeInterval,
        sequence: UInt
    ) {
        guard visibleSequence == sequence else { return }

        revealTimer = nil
        guard duration > 0 else {
            panel.alphaValue = 1
            panel.setFrame(finalFrame, display: true)
            return
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration * 0.68
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(overshootFrame, display: true)
        } completionHandler: { [weak self, weak panel] in
            Task { @MainActor [weak self, weak panel] in
                guard let self,
                      let panel,
                      self.visibleSequence == sequence else {
                    return
                }
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = duration * 0.32
                    context.timingFunction = CAMediaTimingFunction(
                        name: .easeInEaseOut
                    )
                    panel.animator().setFrame(finalFrame, display: true)
                }
            }
        }
    }

    private func scheduleDismissal(
        for presentation: SessionHUDPresentation
    ) {
        let delay = max(0, presentation.dismissAt.timeIntervalSinceNow)
        let timer = Timer(timeInterval: delay, repeats: false) {
            [weak self] _ in
            Task { @MainActor [weak self] in
                self?.dismiss(sequence: presentation.sequence)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        dismissTimer = timer
    }

    private func dismiss(sequence: UInt) {
        guard visibleSequence == sequence else { return }
        _ = coordinator.advance(to: Date())

        guard let panel else {
            visibleSequence = nil
            return
        }

        let reduceMotion =
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let finalFrame = panel.frame
        let motion = SessionHUDMotion.frames(
            around: finalFrame,
            position: sessionModel.configuration.hudPosition
        )
        let dismissedFrame = reduceMotion
            ? finalFrame
            : motion.exit

        NSAnimationContext.runAnimationGroup { context in
            context.duration = reduceMotion ? 0 : 0.20
            context.timingFunction = CAMediaTimingFunction(
                name: .easeIn
            )
            panel.animator().alphaValue = 0
            panel.animator().setFrame(dismissedFrame, display: true)
        } completionHandler: { [weak self, weak panel] in
            Task { @MainActor [weak self, weak panel] in
                guard self?.visibleSequence == sequence else { return }
                panel?.orderOut(nil)
                self?.visibleSequence = nil
            }
        }
    }

    private func dismissImmediately() {
        dismissTimer?.invalidate()
        dismissTimer = nil
        revealTimer?.invalidate()
        revealTimer = nil
        panel?.orderOut(nil)
        panel?.alphaValue = 0
        visibleSequence = nil
    }

    private func refreshVisibleCopy() {
        guard let presentation = coordinator.presentation,
              let panel,
              panel.isVisible else {
            return
        }
        updateContent(of: panel, presentation: presentation)
    }

    private func makePanel(kind: SessionHUDKind) -> SessionHUDPanel {
        let panel = SessionHUDPanel(
            contentRect: NSRect(origin: .zero, size: Self.hudSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.appearance = NSApp.effectiveAppearance
        panel.contentViewController = NSHostingController(
            rootView: SessionHUDView(
                presentation: SessionHUDPresentation(
                    sequence: 0,
                    kind: kind,
                    dismissAt: .distantFuture
                ),
                text: languageModel.text
            )
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.animationBehavior = .none
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
        return panel
    }

    private func syncAppearance(of panel: SessionHUDPanel) {
        let appearance = NSApp.effectiveAppearance
        panel.appearance = appearance
        panel.contentView?.appearance = appearance
    }

    private func updateContent(
        of panel: SessionHUDPanel,
        presentation: SessionHUDPresentation
    ) {
        let view = SessionHUDView(
            presentation: presentation,
            text: languageModel.text
        )
        if let hostingController =
            panel.contentViewController as? NSHostingController<SessionHUDView> {
            hostingController.rootView = view
        } else {
            panel.contentViewController = NSHostingController(rootView: view)
        }
    }

    private func targetScreen() -> NSScreen {
        if let interactionScreen,
           let recordedAt = interactionScreenRecordedAt,
           Date().timeIntervalSince(recordedAt) <= 15 {
            return interactionScreen
        }

        let pointerLocation = NSEvent.mouseLocation
        if let pointerScreen = NSScreen.screens.first(
            where: { NSMouseInRect(pointerLocation, $0.frame, false) }
        ) {
            return pointerScreen
        }

        return NSScreen.main ?? NSScreen.screens[0]
    }
}
