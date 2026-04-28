import XCTest
@testable import Recto

private final class TrackingNotificationCenter: NotificationCenter, @unchecked Sendable {
    private(set) var scopedRemovals = 0
    private(set) var blanketRemovals = 0

    override func removeObserver(_ observer: Any, name aName: NSNotification.Name?, object anObject: Any?) {
        scopedRemovals += 1
        super.removeObserver(observer, name: aName, object: anObject)
    }

    override func removeObserver(_ observer: Any) {
        blanketRemovals += 1
        super.removeObserver(observer)
    }
}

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

    func testRecoverPermissionFromPermissionFailedMovesStateToInactive() async {
        let machine = MonitoringStateMachine()

        await machine.failPermission()
        await machine.recoverPermissionFailureIfNeeded()
        let snapshot = await machine.currentSnapshot()

        XCTAssertEqual(snapshot.state, .inactive)
    }

    func testRecoverPermissionPublishesInactiveSnapshot() async {
        let machine = MonitoringStateMachine()

        let stream = await machine.stream()
        var iterator = stream.makeAsyncIterator()

        _ = await iterator.next()
        await machine.failPermission()
        _ = await iterator.next()

        await machine.recoverPermissionFailureIfNeeded()
        let recovered = await iterator.next()

        XCTAssertEqual(recovered?.state, .inactive)
    }

    @MainActor
    func testLifecycleRemovesObserverFromProvidedCenterOnDeinit() {
        let center = TrackingNotificationCenter()
        var lifecycle: Lifecycle? = Lifecycle()

        lifecycle?.start(notificationCenter: center)
        XCTAssertEqual(center.scopedRemovals, 1)

        lifecycle = nil
        XCTAssertEqual(center.blanketRemovals, 1)
    }
}
