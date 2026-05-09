import XCTest
@testable import Recto

final class SignalCoreTests: XCTestCase {
    func testGuardAndNormalizeRejectsMissingShoulders() {
        let processor = PoseSignalProcessor()

        let frame = processor.guardAndNormalize([
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.5, y: 0.8), confidence: 0.95)
        ])

        XCTAssertNil(frame)
    }

    func testGuardAndNormalizeCentersByShoulderMidpointAndScalesByShoulderDistance() throws {
        let processor = PoseSignalProcessor()

        let frame = try XCTUnwrap(processor.guardAndNormalize([
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.90),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.85),
            SignalLandmarkSample(id: .leftEye, point: CGPoint(x: 0.35, y: 0.68), confidence: 0.40)
        ]))

        XCTAssertEqual(frame.normalizedLandmarks[.leftShoulder]?.point.x ?? .nan, -0.5, accuracy: 0.0001)
        XCTAssertEqual(frame.normalizedLandmarks[.rightShoulder]?.point.x ?? .nan, 0.5, accuracy: 0.0001)
        XCTAssertEqual(frame.normalizedLandmarks[.nose]?.point.y ?? .nan, 1.0, accuracy: 0.0001)
        XCTAssertNil(frame.normalizedLandmarks[.leftEye])
        XCTAssertEqual(frame.confidenceBand, .high)
    }

    func testGuardAndNormalizeRotatesToShoulderAlignedFrame() throws {
        let processor = PoseSignalProcessor()

        let frame = try XCTUnwrap(processor.guardAndNormalize([
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.3, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.7, y: 0.3), confidence: 0.95),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.46, y: 0.62), confidence: 0.95)
        ]))

        XCTAssertEqual(frame.normalizedLandmarks[.leftShoulder]?.point.y ?? .nan, 0, accuracy: 0.0001)
        XCTAssertEqual(frame.normalizedLandmarks[.rightShoulder]?.point.y ?? .nan, 0, accuracy: 0.0001)
    }

    func testMakeBaselineRejectsWeakAverageConfidence() throws {
        let processor = PoseSignalProcessor()

        let frame = try XCTUnwrap(processor.guardAndNormalize([
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.50),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.50),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.55)
        ]))

        XCTAssertNil(processor.makeBaseline(from: frame))
    }

    func testMetricsWithBaselineSeedsSmoothingFromFirstAcceptedRawDrift() throws {
        let processor = PoseSignalProcessor()
        let baselineFrame = try XCTUnwrap(processor.guardAndNormalize(makeStillLandmarks()))
        let baseline = try XCTUnwrap(processor.makeBaseline(from: baselineFrame))
        let currentFrame = try XCTUnwrap(processor.guardAndNormalize(makeSlouchedLandmarks()))
        var driftState = PoseSignalProcessor.DriftState()

        let metrics = processor.metricsWithBaseline(
            rawLandmarks: makeSlouchedLandmarks(),
            guardedFrame: currentFrame,
            baseline: baseline,
            driftState: &driftState
        )

        XCTAssertEqual(metrics.status, .ready)
        XCTAssertEqual(metrics.confidence, .high)
        XCTAssertEqual(metrics.driftPercent ?? .nan, 12.0, accuracy: 0.001)
    }

    func testMetricsWithBaselineHoldsPreviousDriftOnWeakFrame() throws {
        let processor = PoseSignalProcessor()
        let baselineFrame = try XCTUnwrap(processor.guardAndNormalize(makeStillLandmarks()))
        let baseline = try XCTUnwrap(processor.makeBaseline(from: baselineFrame))
        let currentFrame = try XCTUnwrap(processor.guardAndNormalize(makeSlouchedLandmarks()))
        var driftState = PoseSignalProcessor.DriftState()

        let valid = processor.metricsWithBaseline(
            rawLandmarks: makeSlouchedLandmarks(),
            guardedFrame: currentFrame,
            baseline: baseline,
            driftState: &driftState
        )
        XCTAssertEqual(valid.status, .ready)
        XCTAssertNotNil(valid.driftPercent)

        let weak = processor.metricsWithBaseline(
            rawLandmarks: [SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.95)],
            guardedFrame: nil,
            baseline: baseline,
            driftState: &driftState
        )

        XCTAssertEqual(weak.status, .weakSignal)
        XCTAssertEqual(weak.confidence, .low)
        XCTAssertEqual(weak.driftPercent, valid.driftPercent)
    }

    func testPoseSignalCoreBaselineSuccessAndSnapshotShape() async throws {
        let core = PoseSignalCore()

        let preBaseline = await core.process(rawLandmarks: makeStillLandmarks())
        XCTAssertEqual(preBaseline.status, .ready)
        XCTAssertFalse(preBaseline.hasBaseline)
        XCTAssertNil(preBaseline.driftPercent)

        let result = await core.setBaseline()
        guard case .success(let profile) = result else {
            return XCTFail("Expected successful baseline capture")
        }
        XCTAssertGreaterThanOrEqual(profile.quality, 0.6)

        let drift = await core.process(rawLandmarks: makeSlouchedLandmarks())
        XCTAssertEqual(drift.status, .ready)
        XCTAssertTrue(drift.hasBaseline)
        XCTAssertEqual(drift.baselineQuality, profile.quality)
        XCTAssertEqual(drift.driftPercent ?? .nan, 12.0, accuracy: 0.001)
    }

    func testPoseSignalCoreRejectsBaselineWhenLatestFrameIsWeak() async {
        let core = PoseSignalCore()

        _ = await core.process(rawLandmarks: [
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.5, y: 0.8), confidence: 0.95)
        ])
        let result = await core.setBaseline()

        guard case .rejected(let snapshot) = result else {
            return XCTFail("Expected rejected baseline capture")
        }
        XCTAssertEqual(snapshot.status, .weakSignal)
        XCTAssertEqual(snapshot.message, "signal too weak, adjust framing")
        XCTAssertFalse(snapshot.hasBaseline)
    }

    private func makeStillLandmarks() -> [SignalLandmarkSample] {
        [
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.95),
            SignalLandmarkSample(id: .leftEye, point: CGPoint(x: 0.35, y: 0.68), confidence: 0.95),
            SignalLandmarkSample(id: .rightEye, point: CGPoint(x: 0.45, y: 0.68), confidence: 0.95)
        ]
    }

    private func makeSlouchedLandmarks() -> [SignalLandmarkSample] {
        [
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.68), confidence: 0.95),
            SignalLandmarkSample(id: .leftEye, point: CGPoint(x: 0.35, y: 0.76), confidence: 0.95),
            SignalLandmarkSample(id: .rightEye, point: CGPoint(x: 0.45, y: 0.76), confidence: 0.95)
        ]
    }
}
