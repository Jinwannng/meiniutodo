import AppKit
import MeiniuTodoCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}

@main
struct MeiniuTodoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var activityModel = ActivityModel()

    var body: some Scene {
        MenuBarExtra {
            Text("MeiniuTodo")
                .font(.headline)

            Label(activityModel.statusTitle, systemImage: activityModel.statusSymbol)

            Text(activityModel.inputAgeDescription)
                .font(.caption)

            if let lifecycleDescription = activityModel.lifecycleDescription {
                Text(lifecycleDescription)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        } label: {
            Image(systemName: activityModel.statusSymbol)
                .accessibilityLabel(activityModel.statusTitle)
        }
        .menuBarExtraStyle(.menu)
    }
}
