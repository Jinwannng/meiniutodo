import AppKit
import Combine
import BorderBeamKit
import MeiniuTodoCore
import SwiftUI

private final class SessionHUDPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
private final class SessionHUDViewModel: ObservableObject {
    @Published var presentation: SessionHUDPresentation
    @Published var text: AppLocalization
    @Published var isPresented = false

    init(
        presentation: SessionHUDPresentation,
        text: AppLocalization
    ) {
        self.presentation = presentation
        self.text = text
    }
}

private struct SessionHUDView: View {
    @ObservedObject var model: SessionHUDViewModel

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    private let shape = RoundedRectangle(
        cornerRadius: 24,
        style: .continuous
    )

    var body: some View {
        surface
            .opacity(model.isPresented ? 1 : 0)
            .offset(y: model.isPresented ? 0 : 10)
            .scaleEffect(model.isPresented ? 1 : 0.97)
            .blur(radius: model.isPresented ? 0 : 4)
            .animation(
                reduceMotion ? nil : .easeOut(duration: 0.32),
                value: model.isPresented
            )
            .padding(8)
            .frame(width: 280, height: 72)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(localized.title)
            .accessibilityValue(localized.detail)
    }

    private var surface: some View {
        BorderBeam(
            size: .md,
            colorVariant: beamVariant,
            direction: beamDirection,
            theme: .dark,
            duration: 2.0,
            active: true,
            borderRadius: 24,
            strength: 0.55
        ) {
            content
                .frame(width: 264, height: 56)
                .background {
                    shape.fill(Color(red: 0.105, green: 0.11, blue: 0.12))
                }
                .overlay {
                    shape.strokeBorder(
                        Color.white.opacity(0.08),
                        lineWidth: 0.75
                    )
                }
                .clipShape(shape)
        }
        .shadow(
            color: Color.black.opacity(0.28),
            radius: 12,
            x: 0,
            y: 4
        )
    }

    private var beamVariant: BeamColorVariant {
        switch model.presentation.kind {
        case .started, .completed, .away, .returnedAfterAway:
            return .ocean
        case .cancelled:
            return .sunset
        }
    }

    private var beamDirection: BeamDirection {
        switch model.presentation.kind {
        case .started, .completed, .away, .returnedAfterAway:
            return .clockwise
        case .cancelled:
            return .counterClockwise
        }
    }

    private var content: some View {
        Text(localized.title)
            .font(.system(size: 15.5, weight: .semibold))
            .foregroundStyle(Color.white.opacity(0.92))
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(.horizontal, 16)
    }

    private var localized: LocalizedSessionHUD {
        model.text.sessionHUD(
            model.presentation.kind,
            actualDuration: model.presentation.event?.actualDuration
                ?? model.presentation.returnReceipt?.actualDuration,
            continuity: model.presentation.event?.continuity,
            copySeed: model.presentation.event?.id
        )
    }
}

@MainActor
final class SessionHUDController {
    private static let hudSize = NSSize(width: 280, height: 72)

    private let sessionModel: SessionModel
    private let languageModel: AppLanguageModel

    private var coordinator: SessionHUDCoordinator
    private var panel: SessionHUDPanel?
    private var viewModel: SessionHUDViewModel?
    private var dismissTimer: Timer?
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

        if sessionModel.configuration.showsSessionHUD {
            preparePanelIfNeeded()
        }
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
        guard !enabled else {
            preparePanelIfNeeded()
            return
        }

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
        let wasVisible = panel.isVisible

        visibleSequence = presentation.sequence
        dismissTimer?.invalidate()
        panel.alphaValue = 1
        panel.setFrame(finalFrame, display: false)

        if !wasVisible {
            panel.orderFrontRegardless()
            panel.contentView?.displayIfNeeded()
        }

        viewModel?.isPresented = true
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
        viewModel?.isPresented = false
        let duration = reduceMotion ? 0 : 0.22
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            [weak self, weak panel] in
            guard let self, self.visibleSequence == sequence else { return }
            panel?.orderOut(nil)
            panel?.alphaValue = 0
            self.visibleSequence = nil
        }
    }

    private func dismissImmediately() {
        dismissTimer?.invalidate()
        dismissTimer = nil
        viewModel?.isPresented = false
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

    private func preparePanelIfNeeded() {
        guard panel == nil else { return }

        let preparedPanel = makePanel(kind: .started)
        preparedPanel.alphaValue = 0
        preparedPanel.setContentSize(Self.hudSize)
        preparedPanel.contentView?.layoutSubtreeIfNeeded()
        panel = preparedPanel
    }

    private func makePanel(kind: SessionHUDKind) -> SessionHUDPanel {
        let panel = SessionHUDPanel(
            contentRect: NSRect(origin: .zero, size: Self.hudSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.appearance = NSApp.effectiveAppearance
        let viewModel = SessionHUDViewModel(
            presentation: SessionHUDPresentation(
                sequence: 0,
                kind: kind,
                dismissAt: .distantFuture
            ),
            text: languageModel.text
        )
        self.viewModel = viewModel
        panel.contentViewController = NSHostingController(
            rootView: SessionHUDView(model: viewModel)
        )
        panel.contentView?.wantsLayer = true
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
        of _: SessionHUDPanel,
        presentation: SessionHUDPresentation
    ) {
        viewModel?.presentation = presentation
        viewModel?.text = languageModel.text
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
