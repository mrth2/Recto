import Foundation

final class SettingsStore {
    private enum Keys {
        static let launchAtLogin = "launchAtLogin"
        static let autoResumeMinutes = "autoResumeMinutes"
        static let driftSensitivity = "driftSensitivity"
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        userDefaults.register(defaults: [
            Keys.launchAtLogin: false,
            Keys.autoResumeMinutes: 30,
            Keys.driftSensitivity: DriftSensitivity.default.rawValue
        ])
    }

    var launchAtLogin: Bool {
        get { userDefaults.bool(forKey: Keys.launchAtLogin) }
        set { userDefaults.set(newValue, forKey: Keys.launchAtLogin) }
    }

    var autoResumeMinutes: Int {
        get { userDefaults.integer(forKey: Keys.autoResumeMinutes) }
        set { userDefaults.set(newValue, forKey: Keys.autoResumeMinutes) }
    }

    var driftSensitivity: DriftSensitivity {
        get {
            guard let raw = userDefaults.string(forKey: Keys.driftSensitivity) else {
                return .default
            }
            return DriftSensitivity(rawValue: raw) ?? .default
        }
        set { userDefaults.set(newValue.rawValue, forKey: Keys.driftSensitivity) }
    }
}
