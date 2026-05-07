import XCTest
@testable import Recto

final class PipelineCoordinatorTests: XCTestCase {
    func testProcessLandmarksProducesNeutralMetricsForStillFixture() async throws {
        let fixture = try LandmarkFixtureLoader.load(named: "stillness")
        let baselineSet = LandmarkSet(
            timestamp: fixture.frames[0].timestamp,
            points: fixture.frames[0].points.mapValues { point in
                Landmark(position: SIMD2(point.x, point.y), confidence: point.confidence)
            },
            frameConfidence: fixture.frames[0].frameConfidence
        )

        let baseline = try PipelineCoordinator.buildBaseline(from: [baselineSet])
        let coordinator = PipelineCoordinator(baseline: baseline, sensitivity: .default)
        let metrics = try await coordinator.process(landmarks: baselineSet)

        XCTAssertEqual(metrics.tier, .neutral)
        XCTAssertLessThan(metrics.driftPercent, 1.0)
    }

    func testInvalidFramesDoNotDecaySmoothingBeforeSubsequentValidHighDrift() async throws {
        let baselineSample = makeBaselineSample()
        let baseline = try PipelineCoordinator.buildBaseline(from: [baselineSample])
        let coordinator = PipelineCoordinator(baseline: baseline, sensitivity: .default)
        let rawDrift = try XCTUnwrap(
            DriftCalculator.drift(
                current: Normalizer.normalize(makeHighDriftLandmarks(timestamp: 1, frameConfidence: 0.95)),
                baseline: baseline
            ).driftPercent
        )

        let firstValid = try await coordinator.process(landmarks: makeHighDriftLandmarks(timestamp: 1, frameConfidence: 0.95))
        XCTAssertEqual(firstValid.driftPercent, rawDrift * 0.35, accuracy: 0.0001)

        let invalid1 = try await coordinator.process(landmarks: makeInvalidLandmarks(timestamp: 2, frameConfidence: 0.95))
        let invalid2 = try await coordinator.process(landmarks: makeInvalidLandmarks(timestamp: 3, frameConfidence: 0.95))
        XCTAssertEqual(invalid1.driftPercent, firstValid.driftPercent, accuracy: 0.0001)
        XCTAssertEqual(invalid2.driftPercent, firstValid.driftPercent, accuracy: 0.0001)

        let secondValid = try await coordinator.process(landmarks: makeHighDriftLandmarks(timestamp: 4, frameConfidence: 0.95))
        XCTAssertEqual(secondValid.driftPercent, rawDrift * 0.5775, accuracy: 0.0001)
    }

    func testInvalidFramesForceLowConfidenceWhilePreservingSmoothedState() async throws {
        let baselineSample = makeBaselineSample()
        let baseline = try PipelineCoordinator.buildBaseline(from: [baselineSample])
        let coordinator = PipelineCoordinator(baseline: baseline, sensitivity: .default)

        let valid = try await coordinator.process(landmarks: makeHighDriftLandmarks(timestamp: 1, frameConfidence: 0.95))
        XCTAssertEqual(valid.confidence, .high)

        let invalid = try await coordinator.process(landmarks: makeInvalidLandmarks(timestamp: 2, frameConfidence: 0.95))
        XCTAssertEqual(invalid.confidence, .low)
        XCTAssertEqual(invalid.driftPercent, valid.driftPercent, accuracy: 0.0001)
    }

    private func makeBaselineSample() -> LandmarkSet {
        LandmarkSet(
            timestamp: 0,
            points: [
                .leftShoulder: Landmark(position: SIMD2(-1.0, 0.0), confidence: 1.0),
                .rightShoulder: Landmark(position: SIMD2(1.0, 0.0), confidence: 1.0),
                .nose: Landmark(position: SIMD2(0.0, 2.0), confidence: 1.0)
            ],
            frameConfidence: 0.95
        )
    }

    private func makeHighDriftLandmarks(timestamp: TimeInterval, frameConfidence: Double) -> LandmarkSet {
        LandmarkSet(
            timestamp: timestamp,
            points: [
                .leftShoulder: Landmark(position: SIMD2(-1.0, 0.4), confidence: 1.0),
                .rightShoulder: Landmark(position: SIMD2(1.0, -0.4), confidence: 1.0),
                .nose: Landmark(position: SIMD2(0.0, 3.4), confidence: 1.0)
            ],
            frameConfidence: frameConfidence
        )
    }

    private func makeInvalidLandmarks(timestamp: TimeInterval, frameConfidence: Double) -> LandmarkSet {
        LandmarkSet(
            timestamp: timestamp,
            points: [
                .nose: Landmark(position: SIMD2(0.0, 3.4), confidence: 1.0)
            ],
            frameConfidence: frameConfidence
        )
    }
}
