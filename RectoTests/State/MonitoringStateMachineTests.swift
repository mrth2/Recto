import Foundation
import XCTest
@testable import Recto

private final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date

    init(_ value: Date) {
        self.value = value
    }

    func now() -> Date {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func advance(by seconds: TimeInterval) {
        lock.lock()
        value = value.addingTimeInterval(seconds)
        lock.unlock()
    }
}

final class MonitoringStateMachineTests: XCTestCase {
    func testPauseSetsAutoResumeDate() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        await machine.pause(forMinutes: 30)
        let snapshot = await machine.currentSnapshot()

        guard case let .paused(autoResumeAt) = snapshot.state else {
            return XCTFail("Expected paused state")
        }

        XCTAssertEqual(autoResumeAt, Date(timeIntervalSince1970: 1_713_913_800))
    }

    func testPauseClampsNegativeMinutesToNoAutoResume() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        await machine.pause(forMinutes: -5)
        let snapshot = await machine.currentSnapshot()

        guard case let .paused(autoResumeAt) = snapshot.state else {
            return XCTFail("Expected paused state")
        }

        XCTAssertNil(autoResumeAt)
        XCTAssertNil(snapshot.pauseRemaining)
    }

    func testPauseRemainingIsClampedToZeroWhenResumeDateHasPassed() async {
        let clock = TestClock(Date(timeIntervalSince1970: 1_713_912_000))
        let machine = MonitoringStateMachine(now: { clock.now() })

        await machine.pause(forMinutes: 1)
        clock.advance(by: 120)
        let snapshot = await machine.currentSnapshot()

        guard case .paused = snapshot.state else {
            return XCTFail("Expected paused state")
        }

        XCTAssertEqual(snapshot.pauseRemaining, 0)
    }

    func testStreamBroadcastsUpdatesToMultipleSubscribers() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        let streamA = await machine.stream()
        let streamB = await machine.stream()
        var iteratorA = streamA.makeAsyncIterator()
        var iteratorB = streamB.makeAsyncIterator()

        _ = await iteratorA.next()
        _ = await iteratorB.next()

        await machine.startMonitoring()

        let updateA = await iteratorA.next()
        let updateB = await iteratorB.next()

        XCTAssertEqual(updateA?.state, .monitoring)
        XCTAssertEqual(updateB?.state, .monitoring)
    }

    func testFailPermissionTransitionsStateAndClearsMetrics() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        await machine.startMonitoring()
        await machine.update(metrics: DriftMetrics(timestamp: 1_713_912_010, driftPercent: 7.5, headAngleDegrees: 3.2, confidence: .high, tier: .amber))
        await machine.failPermission()
        let snapshot = await machine.currentSnapshot()

        XCTAssertEqual(snapshot.state, .permissionFailed)
        XCTAssertNil(snapshot.metrics)
    }

    func testStartMonitoringResumesFromPausedStateAndClearsPauseRemaining() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        await machine.pause(forMinutes: 30)
        await machine.startMonitoring()
        let snapshot = await machine.currentSnapshot()

        XCTAssertEqual(snapshot.state, .monitoring)
        XCTAssertNil(snapshot.pauseRemaining)
    }

    func testStartMonitoringRecoversFromPermissionFailedState() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        await machine.failPermission()
        await machine.startMonitoring()
        let snapshot = await machine.currentSnapshot()

        XCTAssertEqual(snapshot.state, .monitoring)
    }

    func testFailPermissionPublishesPermissionFailedSnapshotToStream() async {
        let machine = MonitoringStateMachine(now: { Date(timeIntervalSince1970: 1_713_912_000) })

        let stream = await machine.stream()
        var iterator = stream.makeAsyncIterator()

        _ = await iterator.next()
        await machine.failPermission()
        let update = await iterator.next()

        XCTAssertEqual(update?.state, .permissionFailed)
    }
}
