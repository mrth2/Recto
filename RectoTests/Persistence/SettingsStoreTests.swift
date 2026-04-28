import XCTest
@testable import Recto

final class SettingsStoreTests: XCTestCase {
    func testDefaultsMatchPRD() {
        let suiteName = UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Unable to create isolated defaults suite")
            return
        }
        defer {
            defaults.removePersistentDomain(forName: suiteName)
        }

        let store = SettingsStore(userDefaults: defaults)

        XCTAssertEqual(store.autoResumeMinutes, 30)
        XCTAssertEqual(store.driftSensitivity, .default)
        XCTAssertFalse(store.launchAtLogin)
        XCTAssertTrue(store.automaticUpdateChecks)
    }
}
