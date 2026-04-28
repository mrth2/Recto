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
}
