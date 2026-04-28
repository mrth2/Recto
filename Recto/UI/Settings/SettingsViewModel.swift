import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    private let store: SettingsStore

    @Published var launchAtLogin: Bool
    @Published var autoResumeMinutes: Int
    @Published var driftSensitivity: DriftSensitivity
    @Published var automaticUpdateChecks: Bool

    init(store: SettingsStore) {
        self.store = store
        self.launchAtLogin = store.launchAtLogin
        self.autoResumeMinutes = store.autoResumeMinutes
        self.driftSensitivity = store.driftSensitivity
        self.automaticUpdateChecks = store.automaticUpdateChecks
    }

    func save() {
        store.launchAtLogin = launchAtLogin
        store.autoResumeMinutes = autoResumeMinutes
        store.driftSensitivity = driftSensitivity
        store.automaticUpdateChecks = automaticUpdateChecks
    }
}
