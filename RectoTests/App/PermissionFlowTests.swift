import XCTest
@testable import Recto

final class PermissionFlowTests: XCTestCase {
    func testDeniedPermissionMovesStateMachineToPermissionFailed() async {
        let machine = MonitoringStateMachine()

        await machine.failPermission()
        let snapshot = await machine.currentSnapshot()

        XCTAssertEqual(snapshot.state, .permissionFailed)
    }

    func testCameraPermissionDeepLinkMatchesSystemSettingsURL() {
        XCTAssertEqual(
            CameraPermission.systemSettingsURL.absoluteString,
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"
        )
    }
}
