import Foundation
import XCTest
@testable import Recto

final class CalibrationViewModelTests: XCTestCase {
    @MainActor
    func testTipsAppearAfterEightSecondsOfLowConfidence() {
        let clock = AdjustableClock(start: Date(timeIntervalSince1970: 0))
        let viewModel = CalibrationViewModel(now: { clock.now })

        viewModel.record(confidence: .low)
        XCTAssertFalse(viewModel.shouldShowTips)

        clock.advance(by: 8)
        viewModel.record(confidence: .low)

        XCTAssertTrue(viewModel.shouldShowTips)
    }

    @MainActor
    func testHighConfidenceClearsTipsAfterLowConfidencePeriod() {
        let clock = AdjustableClock(start: Date(timeIntervalSince1970: 0))
        let viewModel = CalibrationViewModel(now: { clock.now })

        viewModel.record(confidence: .low)
        clock.advance(by: 8)
        viewModel.record(confidence: .low)
        XCTAssertTrue(viewModel.shouldShowTips)

        viewModel.record(confidence: .high)

        XCTAssertFalse(viewModel.shouldShowTips)
    }
}

private final class AdjustableClock {
    private(set) var now: Date

    init(start: Date) {
        self.now = start
    }

    func advance(by seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}
