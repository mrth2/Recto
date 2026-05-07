import AppKit
import Sparkle
import SwiftUI

@MainActor
enum AppServices {
    static let settingsStore = SettingsStore()
    static let updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
}

@main
struct RectoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settingsViewModel = SettingsViewModel(
        store: AppServices.settingsStore,
        updaterController: AppServices.updaterController
    )

    var body: some Scene {
        Settings {
            SettingsWindow(
                viewModel: settingsViewModel,
                onRecalibrate: {},
                onOpenPrivacySettings: { NSWorkspace.shared.open(CameraPermission.systemSettingsURL) },
                onCheckForUpdates: { AppServices.updaterController.checkForUpdates(nil) }
            )
        }
    }
}
