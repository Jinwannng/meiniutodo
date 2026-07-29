import MeiniuTodoCore
import SwiftUI

enum MenuBarPanelTab: String, CaseIterable, Identifiable {
    case timing
    case settings
    case activity

    var id: Self { self }

    var title: String {
        switch self {
        case .timing: return "Timing"
        case .settings: return "Settings"
        case .activity: return "Activity"
        }
    }
}

struct SessionSettingsTabsView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel
    @ObservedObject var launchAtLoginModel: LaunchAtLoginModel

    @Binding var selectedTab: MenuBarPanelTab

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Panel", selection: $selectedTab) {
                ForEach(MenuBarPanelTab.allCases) { tab in
                    Text(tab.title).tag(tab)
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
            .frame(height: 174)
        }
        .frame(maxWidth: .infinity)
    }

    private var timingSettings: some View {
        VStack(spacing: 10) {
            durationRow(
                title: "Session Duration",
                value: sessionModel.configuration.duration,
                range: SessionSettingRange.duration,
                step: 60
            ) { value in
                updateConfiguration { $0.duration = value }
            }

            durationRow(
                title: "Activation Window",
                value: sessionModel.configuration.activationWindow,
                range: SessionSettingRange.activationWindow,
                step: 10
            ) { value in
                updateConfiguration { $0.activationWindow = value }
            }

            durationRow(
                title: "Away Grace Period",
                value: sessionModel.configuration.awayGracePeriod,
                range: SessionSettingRange.awayGracePeriod,
                step: 10
            ) { value in
                updateConfiguration { $0.awayGracePeriod = value }
            }

            panelNote(
                "Activity for the Activation Window starts a Session. "
                    + "Return within Away Grace to keep it; otherwise it ends as Away."
            )

            Spacer(minLength: 0)
        }
    }

    private var generalSettings: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(
                "Start Sessions automatically",
                isOn: boolBinding(\.autoStartEnabled)
            )

            Toggle(
                "Show remaining time in menu bar",
                isOn: boolBinding(\.showsRemainingTime)
            )

            Toggle(
                "Enable end reminders",
                isOn: Binding(
                    get: { sessionModel.configuration.endRemindersEnabled },
                    set: { sessionModel.setEndRemindersEnabled($0) }
                )
            )
            .help("Notification permission is requested only after reminders are enabled.")

            if let reminderStatusDescription = sessionModel.reminderStatusDescription {
                Text(reminderStatusDescription)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Toggle(
                "Launch at login",
                isOn: Binding(
                    get: { launchAtLoginModel.isEnabled },
                    set: { launchAtLoginModel.setEnabled($0) }
                )
            )

            if let message = launchAtLoginModel.errorDescription
                ?? launchAtLoginModel.statusDescription {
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
                activityModel.statusTitle,
                systemImage: activityModel.statusSymbol
            )
            .font(.headline)

            Text(activityModel.inputAgeDescription)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let lifecycleDescription = activityModel.lifecycleDescription {
                Text(lifecycleDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            panelNote(
                "Activity means recent keyboard, mouse, or scroll input. "
                    + "Only elapsed time is checked; input content is never recorded."
            )

            Spacer(minLength: 0)
        }
    }

    private func panelNote(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel("How MeiniuTodo works")
            .accessibilityValue(text)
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

                Text(Self.format(seconds: value))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .accessibilityLabel(title)
        .accessibilityValue(Self.format(seconds: value))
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

    private static func format(seconds: Double) -> String {
        let totalSeconds = max(0, Int(seconds.rounded()))
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60

        if remainingSeconds == 0 {
            return "\(minutes) min"
        }

        return "\(totalSeconds) sec"
    }
}

struct SessionSettingsView: View {
    @ObservedObject var sessionModel: SessionModel
    @ObservedObject var activityModel: ActivityModel

    @StateObject private var launchAtLoginModel = LaunchAtLoginModel()
    @State private var selectedTab = MenuBarPanelTab.timing

    var body: some View {
        SessionSettingsTabsView(
            sessionModel: sessionModel,
            activityModel: activityModel,
            launchAtLoginModel: launchAtLoginModel,
            selectedTab: $selectedTab
        )
        .padding(16)
        .frame(width: 360)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            launchAtLoginModel.refresh()
        }
    }
}
