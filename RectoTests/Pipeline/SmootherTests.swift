import XCTest
@testable import Recto

final class SmootherTests: XCTestCase {
    func testApplyUsesDefaultAlphaOfPointThirtyFive() {
        var smoother = Smoother()

        let smoothed = smoother.apply(driftPercent: 10.0)

        XCTAssertEqual(smoothed, 3.5, accuracy: 1e-9)
    }

    func testApplyUsesConfiguredAlphaWhenProvided() {
        var smoother = Smoother(alpha: 0.5)

        let first = smoother.apply(driftPercent: 10.0)
        let second = smoother.apply(driftPercent: 10.0)

        XCTAssertEqual(first, 5.0, accuracy: 1e-9)
        XCTAssertEqual(second, 7.5, accuracy: 1e-9)
    }

    func testResetClearsState() {
        var smoother = Smoother(alpha: 0.3)

        _ = smoother.apply(driftPercent: 10.0)
        smoother.reset()
        let valueAfterReset = smoother.apply(driftPercent: 10.0)

        XCTAssertEqual(valueAfterReset, 3.0, accuracy: 1e-9)
    }
}
