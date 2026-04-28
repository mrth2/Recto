import Foundation
import XCTest
@testable import Recto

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
}
