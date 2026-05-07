import Foundation
import Sparkle

@MainActor
final class SettingsViewModel: ObservableObject {
    private let store: SettingsStore
    private let updaterController: SPUStandardUpdaterController

    @Published var launchAtLogin: Bool
    @Published var autoResumeMinutes: Int
    @Published var driftSensitivity: DriftSensitivity
    @Published var automaticUpdateChecks: Bool

    init(store: SettingsStore, updaterController: SPUStandardUpdaterController) {
        self.store = store
        self.updaterController = updaterController
        self.launchAtLogin = store.launchAtLogin
        self.autoResumeMinutes = store.autoResumeMinutes
        self.driftSensitivity = store.driftSensitivity
        self.automaticUpdateChecks = updaterController.updater.automaticallyChecksForUpdates
    }

    func save() {
        store.launchAtLogin = launchAtLogin
        store.autoResumeMinutes = autoResumeMinutes
        store.driftSensitivity = driftSensitivity
        updaterController.updater.automaticallyChecksForUpdates = automaticUpdateChecks
    }
}
