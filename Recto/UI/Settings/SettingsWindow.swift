import SwiftUI

struct SettingsWindow: View {
    @ObservedObject var viewModel: SettingsViewModel
    let onRecalibrate: () -> Void
    let onOpenPrivacySettings: () -> Void
    let onCheckForUpdates: () -> Void

    var body: some View {
        Form {
            Toggle("Launch RECTO at login", isOn: $viewModel.launchAtLogin)

            Section("Updates") {
                Toggle("Automatically check for updates", isOn: $viewModel.automaticUpdateChecks)
                Button("Check for updates", action: onCheckForUpdates)
            }

            Picker("Auto-resume after", selection: $viewModel.autoResumeMinutes) {
                Text("15 min").tag(15)
                Text("30 min").tag(30)
                Text("60 min").tag(60)
                Text("Never").tag(0)
            }

            Picker("Drift sensitivity", selection: $viewModel.driftSensitivity) {
                Text("Low").tag(DriftSensitivity.low)
                Text("Default").tag(DriftSensitivity.default)
                Text("High").tag(DriftSensitivity.high)
            }

            Button("RECALIBRATE...", action: onRecalibrate)
            Button("Open Privacy & Security settings", action: onOpenPrivacySettings)
        }
        .padding(24)
        .frame(width: 520, height: 440)
        .onDisappear {
            viewModel.save()
        }
    }
}
