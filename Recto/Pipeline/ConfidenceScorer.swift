import Foundation

struct ConfidenceResult: Sendable, Equatable {
    let confidence: Confidence
    let consecutiveCount: Int
}

enum ConfidenceScorer {
    static func score(
        landmarkSet: LandmarkSet,
        recentDriftPercentages: [Double],
        previous: Confidence,
        consecutiveCount: Int
    ) -> ConfidenceResult {
        let frameConfidence = landmarkSet.frameConfidence
        let driftPenalty = recentDriftPercentages.max() ?? 0

        let nextConfidence: Confidence
        if frameConfidence >= 0.70 && driftPenalty < 35 {
            nextConfidence = .high
        } else if frameConfidence >= 0.40 && driftPenalty < 25 {
            nextConfidence = .medium
        } else {
            nextConfidence = .low
        }

        let nextCount = nextConfidence == previous ? (consecutiveCount + 1) : 1
        return ConfidenceResult(confidence: nextConfidence, consecutiveCount: nextCount)
    }
}
