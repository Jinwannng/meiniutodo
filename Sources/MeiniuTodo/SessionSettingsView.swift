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
            Picker(languageModel.text[.panel], selection: $selectedTab) {
                ForEach(MenuBarPanelTab.allCases) { tab in
                    Text(tab.title(using: languageModel.text)).tag(tab)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .frame(maxWidth: .infinity)

            GroupBox {
                Group {
                    switch selectedTab {
                    case .timing:
                        timingSettings
                    case .settings:
                        generalSettings
                    case .activity:
                        activityStatus
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(4)
            }
            .frame(height: 196)
        }
        .frame(maxWidth: .infinity)
    }

    private var timingSettings: some View {
        VStack(spacing: 10) {
            durationRow(
                title: languageModel.text[.sessionDuration],
                value: sessionModel.configuration.duration,
                range: SessionSettingRange.duration,
                step: 60
            ) { value in
                updateConfiguration { $0.duration = value }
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

            panelNote(languageModel.text[.timingNote])

            Spacer(minLength: 0)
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

            Toggle(
                languageModel.text[.showSessionHUD],
                isOn: boolBinding(\.showsSessionHUD)
            )

            Toggle(
                languageModel.text[.enableEndReminders],
                isOn: Binding(
                    get: { sessionModel.configuration.endRemindersEnabled },
                    set: { sessionModel.setEndRemindersEnabled($0) }
                )
            )
            .help(languageModel.text[.reminderHelp])

            if let reminderStatus = sessionModel.reminderStatus {
                Text(reminderStatusText(reminderStatus))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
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

            Spacer(minLength: 0)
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

            if let signal = activityModel.observation.systemSignal {
                Text(languageModel.text.lifecycle(signal))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            panelNote(languageModel.text[.activityPrivacyNote])

            Spacer(minLength: 0)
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
        Stepper(
            value: Binding(
                get: { value },
                set: onChange
            ),
            in: range,
            step: step
        ) {
            HStack(spacing: 10) {
                Text(title)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(languageModel.text.duration(value))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .accessibilityLabel(title)
        .accessibilityValue(languageModel.text.duration(value))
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

    private func updateConfiguration(
        _ mutation: (inout SessionConfiguration) -> Void
    ) {
        var configuration = sessionModel.configuration
        mutation(&configuration)
        sessionModel.updateSettings(configuration)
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
