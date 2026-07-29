import AppKit
import MeiniuTodoCore
import SwiftUI

struct SettingsMenuButton: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button("Settings") {
            NSApplication.shared.activate(ignoringOtherApps: true)
            openSettings()
        }
    }
}

struct SessionSettingsView: View {
    @ObservedObject var sessionModel: SessionModel

    @AppStorage(SessionSettingsKey.activationWindow)
    private var activationWindow: Double = SessionConfiguration.default.activationWindow

    @AppStorage(SessionSettingsKey.awayGracePeriod)
    private var awayGracePeriod: Double = SessionConfiguration.default.awayGracePeriod

    @AppStorage(SessionSettingsKey.autoStartEnabled)
    private var autoStartEnabled: Bool = SessionConfiguration.default.autoStartEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Automatic Start")
                .font(.title2)

            Toggle("Start Sessions automatically", isOn: $autoStartEnabled)

            HStack(spacing: 12) {
                Text("Activation Window")

                Spacer(minLength: 16)

                Stepper(
                    "",
                    value: $activationWindow,
                    in: 10...1_800,
                    step: 10
                )
                .labelsHidden()
                .accessibilityLabel("Activation Window")
            }

            Text("Current value: " + Self.format(seconds: activationWindow))
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            HStack(spacing: 12) {
                Text("Away Grace Period")

                Spacer(minLength: 16)

                Stepper(
                    "",
                    value: $awayGracePeriod,
                    in: 10...1_800,
                    step: 10
                )
                .labelsHidden()
                .accessibilityLabel("Away Grace Period")
            }

            Text("Current value: " + Self.format(seconds: awayGracePeriod))
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Divider()

            Text("Automatic start stays quiet while the window is qualifying.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 360, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: activationWindow) { _, value in
            sessionModel.updateSettings(activationWindow: value)
        }
        .onChange(of: awayGracePeriod) { _, value in
            sessionModel.updateSettings(awayGracePeriod: value)
        }
        .onChange(of: autoStartEnabled) { _, value in
            sessionModel.updateSettings(autoStartEnabled: value)
        }
    }

    private static func format(seconds: Double) -> String {
        let totalSeconds = max(0, Int(seconds.rounded()))
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60

        if remainingSeconds == 0 {
            return String(minutes) + " minute" + (minutes == 1 ? "" : "s")
        }

        return String(totalSeconds) + " seconds"
    }
}
