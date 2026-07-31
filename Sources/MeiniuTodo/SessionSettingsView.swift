import AppKit
import MeiniuTodoCore
import SwiftUI

enum MenuBarPanelTab: String, CaseIterable, Identifiable {
    case timing
    case settings
    case activity

    var id: Self { self }

    func title(using text: AppLocalization) -> String {
        switch self {
        case .timing: return text[.timing]
        case .settings: return text[.settings]
        case .activity: return text[.activity]
        }
    }
}

struct SessionSettingsTabsView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel
    @ObservedObject var launchAtLoginModel: LaunchAtLoginModel
    @ObservedObject var languageModel: AppLanguageModel

    @Binding var selectedTab: MenuBarPanelTab

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                ForEach(MenuBarPanelTab.allCases) { tab in
                    Button {
                        var transaction = Transaction()
                        transaction.animation = nil
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            selectedTab = tab
                        }
                    } label: {
                        Text(tab.title(using: languageModel.text))
                            .font(.body)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(MenuBarTabButtonStyle(isSelected: selectedTab == tab))
                    .accessibilityAddTraits(
                        selectedTab == tab ? .isSelected : []
                    )
                }
            }
            .padding(3)
            .background(
                Color.primary.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )
            .frame(maxWidth: .infinity)

            Group {
                switch selectedTab {
                case .timing:
                    timingSettings
                        .frame(
                            maxWidth: .infinity,
                            alignment: .topLeading
                        )
                        .padding(10)

                case .settings:
                    ScrollView(.vertical) {
                        generalSettings
                            .frame(
                                maxWidth: .infinity,
                                alignment: .topLeading
                            )
                            .padding(10)
                    }
                    .frame(
                        height: MenuBarPanelLayout.contentHeight(
                            for: .settings
                        )
                    )

                case .activity:
                    ScrollView(.vertical) {
                        activityStatus
                            .frame(
                                maxWidth: .infinity,
                                alignment: .topLeading
                            )
                            .padding(10)
                    }
                    .frame(
                        height: MenuBarPanelLayout.contentHeight(
                            for: .activity
                        )
                    )
                }
            }
            .background(
                Color.primary.opacity(0.025),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        Color.primary.opacity(0.09),
                        lineWidth: 0.8
                    )
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var timingSettings: some View {
        VStack(spacing: 10) {
            HStack {
                Spacer()
                HoverHelpIcon(
                    label: languageModel.text[.timingHelp],
                    message: languageModel.text[.timingNote]
                )
            }

            durationRow(
                title: languageModel.text[.sessionDuration],
                value: sessionModel.configuration.duration,
                range: SessionSettingRange.duration,
                step: 60
            ) { value in
                updateConfiguration { $0.duration = value }
            }

            HStack(spacing: 6) {
                Text(languageModel.text[.quickPresets])
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                ForEach([20, 40, 60], id: \.self) { minutes in
                    Button("\(minutes)m") {
                        updateConfiguration {
                            $0.duration = TimeInterval(minutes * 60)
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityLabel(
                        "\(languageModel.text[.sessionDuration]) "
                            + languageModel.text.duration(
                                TimeInterval(minutes * 60)
                            )
                    )
                }
            }

            durationRow(
                title: languageModel.text[.activationWindow],
                value: sessionModel.configuration.activationWindow,
                range: SessionSettingRange.activationWindow,
                step: 10
            ) { value in
                updateConfiguration { $0.activationWindow = value }
            }

            durationRow(
                title: languageModel.text[.awayGracePeriod],
                value: sessionModel.configuration.awayGracePeriod,
                range: SessionSettingRange.awayGracePeriod,
                step: 10
            ) { value in
                updateConfiguration { $0.awayGracePeriod = value }
            }
        }
    }

    private var generalSettings: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(
                languageModel.text[.autoStart],
                isOn: boolBinding(\.autoStartEnabled)
            )

            Toggle(
                languageModel.text[.showRemainingTime],
                isOn: boolBinding(\.showsRemainingTime)
            )

            enumPicker(
                title: languageModel.text[.notificationDelivery],
                selection: Binding(
                    get: { sessionModel.configuration.notificationDelivery },
                    set: { sessionModel.setNotificationDelivery($0) }
                ),
                values: SessionNotificationDelivery.allCases,
                label: languageModel.text.notificationDelivery
            )

            if sessionModel.configuration.notificationDelivery == .hud {
                Toggle(
                    languageModel.text[.showAutomaticStartHUD],
                    isOn: boolBinding(\.showsAutomaticStartHUD)
                )

                enumPicker(
                    title: languageModel.text[.hudPosition],
                    selection: Binding(
                        get: { sessionModel.configuration.hudPosition },
                        set: { position in
                            updateConfiguration { $0.hudPosition = position }
                        }
                    ),
                    values: SessionHUDPosition.allCases,
                    label: languageModel.text.hudPosition
                )

                enumPicker(
                    title: languageModel.text[.hudDuration],
                    selection: Binding(
                        get: { sessionModel.configuration.hudDuration },
                        set: { duration in
                            updateConfiguration { $0.hudDuration = duration }
                        }
                    ),
                    values: SessionHUDDuration.allCases,
                    label: languageModel.text.hudDuration
                )
            }

            if let reminderStatus = sessionModel.reminderStatus {
                Text(reminderStatusText(reminderStatus))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } else if sessionModel.configuration.notificationDelivery
                        == .notificationCenter {
                Text(languageModel.text[.reminderHelp])
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Toggle(
                languageModel.text[.recentOutcomeMarker],
                isOn: boolBinding(\.showsRecentOutcomeMarker)
            )

            Toggle(
                languageModel.text[.finalWarning],
                isOn: boolBinding(\.showsFinalWarning)
            )

            HStack {
                Text(languageModel.text[.soundMode])
                Spacer()
                Picker(
                    languageModel.text[.soundMode],
                    selection: Binding(
                        get: { sessionModel.configuration.soundMode },
                        set: { mode in
                            updateConfiguration { $0.soundMode = mode }
                        }
                    )
                ) {
                    ForEach(SessionSoundMode.allCases, id: \.self) { mode in
                        Text(languageModel.text.soundMode(mode)).tag(mode)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 120)
            }

            if sessionModel.configuration.soundMode != .off {
                HStack(spacing: 8) {
                    Text(languageModel.text[.soundVolume])
                    Slider(
                        value: Binding(
                            get: { sessionModel.configuration.soundVolume },
                            set: { volume in
                                updateConfiguration { $0.soundVolume = volume }
                            }
                        ),
                        in: SessionSettingRange.soundVolume
                    )
                    Text(
                        "\(Int((sessionModel.configuration.soundVolume * 100).rounded()))%"
                    )
                    .monospacedDigit()
                    .frame(width: 38, alignment: .trailing)
                }

                if sessionModel.configuration.soundMode == .meiniuSignature {
                    HStack {
                        Spacer()
                        Button(languageModel.text[.previewSound]) {
                            sessionModel.previewSound()
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }

            HStack {
                Text(languageModel.text[.language])
                Spacer()
                Picker(
                    languageModel.text[.language],
                    selection: Binding(
                        get: { languageModel.language },
                        set: { languageModel.select($0) }
                    )
                ) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 120)
            }

            Toggle(
                languageModel.text[.launchAtLogin],
                isOn: Binding(
                    get: { launchAtLoginModel.isEnabled },
                    set: { launchAtLoginModel.setEnabled($0) }
                )
            )

            if let message = launchAtLoginMessage {
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(
                        launchAtLoginModel.errorDescription == nil
                            ? Color.secondary
                            : Color.red
                    )
                    .lineLimit(2)
            }
        }
        .toggleStyle(.checkbox)
    }

    private var activityStatus: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(
                languageModel.text.activityStatus(
                    isActive: activityModel.observation.isActive
                ),
                systemImage: activityModel.statusSymbol
            )
            .font(.title3.weight(.semibold))
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(
                activityModel.observation.isActive
                    ? Color.green
                    : Color.orange
            )

            Text(
                languageModel.text.inputAge(
                    activityModel.observation.secondsSinceLastInput
                )
            )
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(
                languageModel.text.sessionExplanation(
                    state: sessionModel.update.state,
                    startMode: sessionModel.update.startMode
                )
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)

            if let streak = sessionModel.activityStreak {
                Text(
                    languageModel.text.activityStreak(
                        streak.duration(at: activityModel.observation.observedAt)
                    )
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Text(languageModel.text.dailySummary(sessionModel.dailySummary))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let recentOutcome = sessionModel.recentOutcome {
                Text(languageModel.text.recentOutcomeDetail(recentOutcome))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let signal = activityModel.observation.systemSignal {
                Text(languageModel.text.lifecycle(signal))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            panelNote(languageModel.text[.activityPrivacyNote])

            Divider()

            Toggle(
                languageModel.text[.passiveMediaAssistance],
                isOn: boolBinding(\.passiveMediaAssistanceEnabled)
            )
            .toggleStyle(.checkbox)

            if sessionModel.passiveEngagementIsSupportingSession {
                Label(
                    languageModel.text[.passiveMediaSupporting],
                    systemImage: "play.display"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            panelNote(languageModel.text[.passiveMediaAssistanceNote])
        }
    }

    private func panelNote(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(languageModel.text[.howItWorks])
            .accessibilityValue(text)
    }

    private func reminderStatusText(_ status: ReminderStatus) -> String {
        switch status {
        case .requestingPermission:
            return languageModel.text[.requestingNotificationPermission]
        case .notificationsDisabled:
            return languageModel.text[.notificationsDisabled]
        }
    }

    private func launchStatusText(
        _ message: LaunchAtLoginStatusMessage?
    ) -> String? {
        guard let message else { return nil }
        switch message {
        case .approvalRequired:
            return languageModel.text[.loginApprovalRequired]
        case .itemUnavailable:
            return languageModel.text[.loginItemUnavailable]
        case .statusUnavailable:
            return languageModel.text[.loginItemStatusUnavailable]
        }
    }

    private var launchAtLoginMessage: String? {
        if launchAtLoginModel.errorDescription != nil {
            return languageModel.text[.loginItemUpdateFailed]
        }
        return launchStatusText(launchAtLoginModel.statusMessage)
    }

    private func durationRow(
        title: String,
        value: TimeInterval,
        range: ClosedRange<TimeInterval>,
        step: TimeInterval,
        onChange: @escaping (TimeInterval) -> Void
    ) -> some View {
        DurationSettingRow(
            title: title,
            value: value,
            range: range,
            step: step,
            text: languageModel.text,
            onChange: onChange
        )
    }

    private func boolBinding(
        _ keyPath: WritableKeyPath<SessionConfiguration, Bool>
    ) -> Binding<Bool> {
        Binding(
            get: { sessionModel.configuration[keyPath: keyPath] },
            set: { value in
                updateConfiguration { $0[keyPath: keyPath] = value }
            }
        )
    }

    private func enumPicker<Value: Hashable>(
        title: String,
        selection: Binding<Value>,
        values: [Value],
        label: @escaping (Value) -> String
    ) -> some View {
        HStack {
            Text(title)
            Spacer()
            Picker(title, selection: selection) {
                ForEach(values, id: \.self) { value in
                    Text(label(value)).tag(value)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(width: 120)
        }
        .accessibilityElement(children: .contain)
    }

    private func updateConfiguration(
        _ mutation: (inout SessionConfiguration) -> Void
    ) {
        var configuration = sessionModel.configuration
        mutation(&configuration)
        sessionModel.updateSettings(configuration)
    }

}

private struct MenuBarTabButtonStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isSelected ? Color.primary : Color.secondary)
            .padding(.vertical, 6)
            .background(
                (isSelected ? Color.primary.opacity(0.20) : Color.clear)
                    .opacity(configuration.isPressed ? 0.72 : 1),
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .contentShape(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
    }
}

private struct HoverHelpIcon: View {
    let label: String
    let message: String

    @State private var isHovered = false

    var body: some View {
        Image(systemName: "questionmark.circle")
            .font(.caption)
            .foregroundStyle(.secondary)
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
            .popover(
                isPresented: $isHovered,
                attachmentAnchor: .rect(.bounds),
                arrowEdge: .top
            ) {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .frame(width: 260, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(message)
    }
}

private struct DurationSettingRow: View {
    let title: String
    let value: TimeInterval
    let range: ClosedRange<TimeInterval>
    let step: TimeInterval
    let text: AppLocalization
    let onChange: (TimeInterval) -> Void

    @State private var editor: DurationSettingEditor
    @FocusState private var isFocused: Bool

    init(
        title: String,
        value: TimeInterval,
        range: ClosedRange<TimeInterval>,
        step: TimeInterval,
        text: AppLocalization,
        onChange: @escaping (TimeInterval) -> Void
    ) {
        self.title = title
        self.value = value
        self.range = range
        self.step = step
        self.text = text
        self.onChange = onChange
        _editor = State(
            initialValue: DurationSettingEditor(
                value: value,
                range: range
            )
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                Text(title)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextField(
                    "",
                    text: Binding(
                        get: { editor.draft },
                        set: { editor.updateDraft($0) }
                    )
                )
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .frame(width: 74)
                .focused($isFocused)
                .onSubmit {
                    commit()
                }
                .onExitCommand {
                    revert()
                }
                .onKeyPress(.escape) {
                    revert()
                    return .handled
                }
                .onKeyPress(
                    keys: [.upArrow, .downArrow],
                    phases: [.down, .repeat]
                ) { keyPress in
                    applyKeyboardStep(
                        direction: keyPress.key == .upArrow ? 1 : -1
                    )
                    return .handled
                }

                Text(text.durationUnit(editor.displayedUnit))
                    .foregroundStyle(.secondary)
                    .frame(width: 42, alignment: .leading)

                Stepper(
                    "",
                    value: Binding(
                        get: { value },
                        set: { newValue in
                            editor.revert()
                            isFocused = false
                            editor.syncCommittedValue(newValue)
                            onChange(newValue)
                        }
                    ),
                    in: range,
                    step: step
                )
                .labelsHidden()
                .fixedSize()
            }

            if let error = editor.validationError {
                Text(text.durationInputError(error, range: range))
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
        .accessibilityValue(text.duration(value))
        .onAppear {
            editor.syncCommittedValue(value)
        }
        .onChange(of: value) { _, newValue in
            guard !isFocused else { return }
            editor.syncCommittedValue(newValue)
        }
        .onChange(of: isFocused) { _, focused in
            if focused {
                editor.beginEditing()
            } else {
                commit()
            }
        }
    }

    private func commit() {
        guard editor.isEditing else { return }

        switch editor.commit() {
        case .committed(let newValue):
            onChange(newValue)
        case .rejected:
            break
        }
    }

    private func revert() {
        editor.revert()
        isFocused = false
    }

    private func applyKeyboardStep(direction: TimeInterval) {
        let nextValue = min(
            max(editor.value + direction * step, range.lowerBound),
            range.upperBound
        )
        editor.revert()
        isFocused = false
        editor.syncCommittedValue(nextValue)
        onChange(nextValue)
    }
}

struct SessionSettingsView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel
    @ObservedObject var languageModel: AppLanguageModel

    @StateObject private var launchAtLoginModel = LaunchAtLoginModel()
    @State private var selectedTab = MenuBarPanelTab.timing

    var body: some View {
        SessionSettingsTabsView(
            sessionModel: sessionModel,
            activityModel: activityModel,
            launchAtLoginModel: launchAtLoginModel,
            languageModel: languageModel,
            selectedTab: $selectedTab
        )
        .padding(16)
        .frame(width: 360)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            launchAtLoginModel.refresh()
        }
        .navigationTitle(languageModel.text[.settings])
    }
}
