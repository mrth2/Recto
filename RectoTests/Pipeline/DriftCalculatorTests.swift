import XCTest
import simd
@testable import Recto

final class DriftCalculatorTests: XCTestCase {
    func testDriftReturnsZeroDriftAndZeroHeadAngleForMatchingBaseline() {
        let baseline = BaselineProfile(
            id: UUID(uuidString: "12345678-1234-1234-1234-1234567890AB")!,
            createdAt: Date(timeIntervalSince1970: 1_713_912_000),
            normalizedLandmarks: [
                .leftShoulder: SIMD2(-0.5, 0.0),
                .rightShoulder: SIMD2(0.5, 0.0),
                .nose: SIMD2(0.0, 1.0)
            ],
            captureQuality: 1.0,
            referenceShoulderWidth: 1.0
        )

        let current = NormalizedLandmarks(
            points: [
                .leftShoulder: SIMD2(-0.5, 0.0),
                .rightShoulder: SIMD2(0.5, 0.0),
                .nose: SIMD2(0.0, 1.0)
            ],
            shoulderWidth: 1.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertEqual(drift.driftPercent, 0.0, accuracy: 1e-9)
        XCTAssertEqual(drift.headAngleDegrees, 0.0, accuracy: 1e-9)
    }
}
