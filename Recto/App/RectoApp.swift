import AppKit
import OSLog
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
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.recto.app", category: "RectoApp")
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
            .onAppear {
                logger.info("Settings scene appeared")
            }
            .onDisappear {
                logger.info("Settings scene disappeared")
            }
        }
    }
}
