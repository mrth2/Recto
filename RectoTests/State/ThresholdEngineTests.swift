import XCTest
@testable import Recto

final class ThresholdEngineTests: XCTestCase {
    func testDefaultSensitivityMatchesPRDThresholds() {
        XCTAssertEqual(
            ThresholdEngine.tier(
                .init(smoothedDrift: 5.9, confidence: .high, previousTier: .neutral, timeInCandidateTier: 0),
                sensitivity: .default
            ),
            .neutral
        )
        XCTAssertEqual(
            ThresholdEngine.tier(
                .init(smoothedDrift: 6.0, confidence: .high, previousTier: .neutral, timeInCandidateTier: 0),
                sensitivity: .default
            ),
            .subtle
        )
        XCTAssertEqual(
            ThresholdEngine.tier(
                .init(smoothedDrift: 16.0, confidence: .high, previousTier: .subtle, timeInCandidateTier: 0),
                sensitivity: .default
            ),
            .amber
        )
        XCTAssertEqual(
            ThresholdEngine.tier(
                .init(smoothedDrift: 30.0, confidence: .high, previousTier: .amber, timeInCandidateTier: 0),
                sensitivity: .default
            ),
            .strong
        )
    }

    func testStrongToAmberUsesStrongBoundaryHysteresis() {
        let holdStrong = ThresholdEngine.tier(
            .init(smoothedDrift: 28.5, confidence: .high, previousTier: .strong, timeInCandidateTier: 0),
            sensitivity: .default
        )
        let downgrade = ThresholdEngine.tier(
            .init(smoothedDrift: 27.9, confidence: .high, previousTier: .strong, timeInCandidateTier: 0),
            sensitivity: .default
        )

        XCTAssertEqual(holdStrong, .strong)
        XCTAssertEqual(downgrade, .amber)
    }

    func testLowConfidenceFreezesExistingTier() {
        let tier = ThresholdEngine.tier(
            .init(smoothedDrift: 2.0, confidence: .low, previousTier: .amber, timeInCandidateTier: 0),
            sensitivity: .default
        )

        XCTAssertEqual(tier, .amber)
    }

    func testSensitivityLowDefaultHighEscalatesInOrder() {
        let lowTier = ThresholdEngine.tier(
            .init(smoothedDrift: 8.0, confidence: .high, previousTier: .neutral, timeInCandidateTier: 0),
            sensitivity: .low
        )
        let defaultTier = ThresholdEngine.tier(
            .init(smoothedDrift: 8.0, confidence: .high, previousTier: .neutral, timeInCandidateTier: 0),
            sensitivity: .default
        )
        let highTier = ThresholdEngine.tier(
            .init(smoothedDrift: 8.0, confidence: .high, previousTier: .neutral, timeInCandidateTier: 0),
            sensitivity: .high
        )

        XCTAssertEqual(lowTier, .neutral)
        XCTAssertEqual(defaultTier, .subtle)
        XCTAssertEqual(highTier, .amber)
    }
}
