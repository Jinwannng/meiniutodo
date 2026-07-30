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
        cornerRadius: 28,
        style: .continuous
    )

    var body: some View {
        glassSurface
            .overlay {
                shape.strokeBorder(
                    Color.white.opacity(reduceTransparency ? 0.18 : 0.28),
                    lineWidth: 0.8
                )
            }
            .shadow(
                color: Color.black.opacity(0.24),
                radius: 24,
                x: 0,
                y: 12
            )
            .padding(18)
            .frame(width: 340, height: 126)
            .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var glassSurface: some View {
        if reduceTransparency {
            content
                .background(
                    Color(nsColor: .windowBackgroundColor),
                    in: shape
                )
        } else if #available(macOS 26.0, *) {
            content
                .glassEffect(
                    .regular.tint(tint.opacity(0.16)),
                    in: shape
                )
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
        }
    }

    private var content: some View {
        HStack(spacing: 16) {
            Image(systemName: symbolName)
                .font(.system(size: 31, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .background(tint.opacity(0.13), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(localized.title)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(localized.detail)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var localized: LocalizedSessionHUD {
        text.sessionHUD(
            presentation.kind,
            actualDuration: presentation.event?.actualDuration
        )
    }

    private var symbolName: String {
        switch presentation.kind {
        case .started:
            return "timer"
        case .completed:
            return "checkmark"
        case .away:
            return "figure.walk"
        case .cancelled:
            return "xmark"
        }
    }

    private var tint: Color {
        switch presentation.kind {
        case .started:
            return .green
        case .completed:
            return .blue
        case .away:
            return .orange
        case .cancelled:
            return .secondary
        }
    }
}

@MainActor
final class SessionHUDController {
    private let sessionModel: SessionModel
    private let languageModel: AppLanguageModel

    private var coordinator: SessionHUDCoordinator
    private var panel: SessionHUDPanel?
    private var dismissTimer: Timer?
    private var sessionObservation: AnyCancellable?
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
        observeSettings()
        observeLanguage()
    }

    deinit {
        dismissTimer?.invalidate()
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
            at: Date()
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
            at: Date()
        )
        dismissImmediately()
    }

    private func show(_ presentation: SessionHUDPresentation) {
        let panel = panel ?? makePanel(kind: presentation.kind)
        updateContent(of: panel, presentation: presentation)

        let finalFrame = frame(for: panel.frame.size, on: targetScreen())
        let reduceMotion =
            NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let wasVisible = panel.isVisible

        visibleSequence = presentation.sequence
        dismissTimer?.invalidate()

        if !wasVisible {
            panel.alphaValue = 0
            panel.setFrame(
                reduceMotion ? finalFrame : scaledFrame(finalFrame, scale: 0.96),
                display: false
            )
            panel.orderFrontRegardless()
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = wasVisible ? 0.12 : 0.22
            context.timingFunction = CAMediaTimingFunction(
                name: .easeOut
            )
            panel.animator().alphaValue = 1
            panel.animator().setFrame(finalFrame, display: true)
        }

        scheduleDismissal(for: presentation)
        self.panel = panel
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
        let dismissedFrame = reduceMotion
            ? finalFrame
            : scaledFrame(finalFrame.offsetBy(dx: 0, dy: -6), scale: 0.98)

        NSAnimationContext.runAnimationGroup { context in
            context.duration = reduceMotion ? 0.16 : 0.20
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
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 126),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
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

    private func frame(
        for size: NSSize,
        on screen: NSScreen
    ) -> NSRect {
        let bottomEdge = max(
            screen.frame.minY + 96,
            screen.visibleFrame.minY + 24
        )
        return NSRect(
            x: screen.frame.midX - size.width / 2,
            y: bottomEdge,
            width: size.width,
            height: size.height
        )
    }

    private func scaledFrame(
        _ frame: NSRect,
        scale: CGFloat
    ) -> NSRect {
        let width = frame.width * scale
        let height = frame.height * scale
        return NSRect(
            x: frame.midX - width / 2,
            y: frame.midY - height / 2,
            width: width,
            height: height
        )
    }
}
