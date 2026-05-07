import XCTest
@testable import Recto

final class ConfidenceScorerTests: XCTestCase {
    func testScoreIncrementsConsecutiveCountWhenConfidenceIsStable() {
        let landmarkSet = makeLandmarkSet(frameConfidence: 0.85)

        let result = ConfidenceScorer.score(
            landmarkSet: landmarkSet,
            recentDriftPercentages: [2, 3, 4],
            previous: .high,
            consecutiveCount: 2
        )

        XCTAssertEqual(result.confidence, .high)
        XCTAssertEqual(result.consecutiveCount, 3)
    }

    func testScoreResetsConsecutiveCountWhenConfidenceChanges() {
        let landmarkSet = makeLandmarkSet(frameConfidence: 0.55)

        let result = ConfidenceScorer.score(
            landmarkSet: landmarkSet,
            recentDriftPercentages: [2, 3, 4],
            previous: .high,
            consecutiveCount: 4
        )

        XCTAssertEqual(result.confidence, .medium)
        XCTAssertEqual(result.consecutiveCount, 1)
    }

    func testScoreDropsToLowForLargeRecentDrift() {
        let landmarkSet = makeLandmarkSet(frameConfidence: 0.95)

        let result = ConfidenceScorer.score(
            landmarkSet: landmarkSet,
            recentDriftPercentages: [40, 42, 38],
            previous: .high,
            consecutiveCount: 2
        )

        XCTAssertEqual(result.confidence, .low)
        XCTAssertEqual(result.consecutiveCount, 1)
    }

    private func makeLandmarkSet(frameConfidence: Double) -> LandmarkSet {
        LandmarkSet(timestamp: 0, points: [:], frameConfidence: frameConfidence)
    }
}
