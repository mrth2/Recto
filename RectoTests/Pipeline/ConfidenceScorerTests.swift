import XCTest
@testable import Recto

final class ConfidenceScorerTests: XCTestCase {
    func testBandingMapsConfidenceIntoHighMediumLow() {
        var highScorer = ConfidenceScorer()
        var mediumScorer = ConfidenceScorer()
        var lowScorer = ConfidenceScorer()

        XCTAssertEqual(highScorer.score(frameConfidence: 0.80), .high)
        XCTAssertEqual(mediumScorer.score(frameConfidence: 0.60), .medium)
        XCTAssertEqual(lowScorer.score(frameConfidence: 0.20), .low)
    }

    func testThreeFrameSmoothingKeepsSingleFrameDropFromFlippingBand() {
        var scorer = ConfidenceScorer()

        _ = scorer.score(frameConfidence: 0.90)
        _ = scorer.score(frameConfidence: 0.90)
        _ = scorer.score(frameConfidence: 0.90)

        let smoothed = scorer.score(frameConfidence: 0.20)

        XCTAssertEqual(smoothed, .high)
    }

    func testThreeFrameSmoothingUsesRecentMajorityBand() {
        var scorer = ConfidenceScorer()

        _ = scorer.score(frameConfidence: 0.20)
        _ = scorer.score(frameConfidence: 0.80)
        let smoothed = scorer.score(frameConfidence: 0.80)

        XCTAssertEqual(smoothed, .high)
    }
}
