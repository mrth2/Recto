import XCTest
@testable import Recto

final class SmootherTests: XCTestCase {
    func testEMAWithAlphaOneReturnsLatestValue() {
        var smoother = Smoother(alpha: 1.0)

        _ = smoother.update(with: 10.0)
        let next = smoother.update(with: 20.0)

        XCTAssertEqual(next, 20.0, accuracy: 1e-9)
    }

    func testEMAApproachesSteadyStateAcrossUpdates() {
        var smoother = Smoother(alpha: 0.5)

        let first = smoother.update(with: 10.0)
        let second = smoother.update(with: 10.0)

        XCTAssertEqual(first, 5.0, accuracy: 1e-9)
        XCTAssertEqual(second, 7.5, accuracy: 1e-9)
    }

    func testResetClearsState() {
        var smoother = Smoother(alpha: 0.3)

        _ = smoother.update(with: 10.0)
        smoother.reset()
        let valueAfterReset = smoother.update(with: 10.0)

        XCTAssertEqual(valueAfterReset, 3.0, accuracy: 1e-9)
    }
}
