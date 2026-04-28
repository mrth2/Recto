import XCTest
@testable import Recto

final class ThresholdEngineTests: XCTestCase {
    func testDefaultSensitivityThresholdsAndTransitions() {
        var engine = ThresholdEngine(sensitivity: .standard)

        XCTAssertEqual(engine.updateTier(driftPercent: 4.0, confidence: .high), .neutral)
        XCTAssertEqual(engine.updateTier(driftPercent: 10.0, confidence: .high), .subtle)
        XCTAssertEqual(engine.updateTier(driftPercent: 20.0, confidence: .high), .amber)
        XCTAssertEqual(engine.updateTier(driftPercent: 30.0, confidence: .high), .strong)
    }

    func testHysteresisRequiresCrossingLowerBoundaryToDowngradeTier() {
        var engine = ThresholdEngine(sensitivity: .standard)

        XCTAssertEqual(engine.updateTier(driftPercent: 30.0, confidence: .high), .strong)
        XCTAssertEqual(engine.updateTier(driftPercent: 26.0, confidence: .high), .strong)
        XCTAssertEqual(engine.updateTier(driftPercent: 24.0, confidence: .high), .amber)
    }

    func testLowConfidenceFreezesExistingTier() {
        var engine = ThresholdEngine(sensitivity: .standard)

        XCTAssertEqual(engine.updateTier(driftPercent: 18.0, confidence: .high), .amber)
        XCTAssertEqual(engine.updateTier(driftPercent: 2.0, confidence: .low), .amber)
        XCTAssertEqual(engine.updateTier(driftPercent: 2.0, confidence: .medium), .neutral)
    }

    func testStrictSensitivityEscalatesEarlierThanRelaxed() {
        var strict = ThresholdEngine(sensitivity: .strict)
        var relaxed = ThresholdEngine(sensitivity: .relaxed)

        let strictTier = strict.updateTier(driftPercent: 9.0, confidence: .high)
        let relaxedTier = relaxed.updateTier(driftPercent: 9.0, confidence: .high)

        XCTAssertEqual(strictTier, .subtle)
        XCTAssertEqual(relaxedTier, .neutral)
    }
}
