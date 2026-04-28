import XCTest
import simd
@testable import Recto

final class DriftCalculatorTests: XCTestCase {
    private let baseline = BaselineProfile(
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

    func testDriftReturnsZeroDriftAndZeroHeadAngleForMatchingBaseline() {
        let current = NormalizedLandmarks(
            points: [
                .leftShoulder: SIMD2(-0.5, 0.0),
                .rightShoulder: SIMD2(0.5, 0.0),
                .nose: SIMD2(0.0, 1.0)
            ],
            confidences: [
                .leftShoulder: 1.0,
                .rightShoulder: 1.0,
                .nose: 1.0
            ],
            shoulderWidth: 1.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertTrue(drift.isValid)
        XCTAssertEqual(drift.driftPercent ?? .nan, 0.0, accuracy: 1e-9)
        XCTAssertEqual(drift.headAngleDegrees ?? .nan, 0.0, accuracy: 1e-9)
    }

    func testDriftIsInvalidWhenLandmarksDoNotOverlapBaseline() {
        let current = NormalizedLandmarks(
            points: [.neck: SIMD2(0.0, 0.0)],
            confidences: [.neck: 1.0],
            shoulderWidth: 1.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertFalse(drift.isValid)
        XCTAssertNil(drift.driftPercent)
        XCTAssertNil(drift.headAngleDegrees)
    }

    func testDriftUsesConfidenceWeightedMedianAndDownweightsLowConfidenceOutlier() {
        let current = NormalizedLandmarks(
            points: [
                .leftShoulder: SIMD2(-0.4, 0.0),
                .rightShoulder: SIMD2(0.6, 0.0),
                .nose: SIMD2(8.0, 8.0)
            ],
            confidences: [
                .leftShoulder: 1.0,
                .rightShoulder: 1.0,
                .nose: 0.01
            ],
            shoulderWidth: 1.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertTrue(drift.isValid)
        XCTAssertEqual(drift.driftPercent ?? .nan, 10.0, accuracy: 1e-6)
    }

    func testDriftIsInvalidWhenShouldersAreMissingForHeadAngle() {
        let current = NormalizedLandmarks(
            points: [.nose: SIMD2(0.0, 1.0)],
            confidences: [.nose: 1.0],
            shoulderWidth: 1.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertFalse(drift.isValid)
        XCTAssertNil(drift.headAngleDegrees)
    }

    func testDriftIsInvalidWhenShoulderWidthIsZero() {
        let current = NormalizedLandmarks(
            points: [
                .leftShoulder: SIMD2(-0.5, 0.0),
                .rightShoulder: SIMD2(0.5, 0.0)
            ],
            confidences: [
                .leftShoulder: 1.0,
                .rightShoulder: 1.0
            ],
            shoulderWidth: 0.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertFalse(drift.isValid)
        XCTAssertNil(drift.driftPercent)
        XCTAssertNil(drift.headAngleDegrees)
    }

    func testHeadAngleSignIsPositiveForCounterClockwiseTilt() {
        let current = NormalizedLandmarks(
            points: [
                .leftShoulder: SIMD2(-0.5, 0.0),
                .rightShoulder: SIMD2(0.5, 0.5),
                .nose: SIMD2(0.0, 1.0)
            ],
            confidences: [
                .leftShoulder: 1.0,
                .rightShoulder: 1.0,
                .nose: 1.0
            ],
            shoulderWidth: 1.0
        )

        let drift = DriftCalculator.drift(current: current, baseline: baseline)

        XCTAssertTrue(drift.isValid)
        XCTAssertEqual(drift.headAngleDegrees ?? .nan, 26.565051, accuracy: 1e-6)
    }
}
