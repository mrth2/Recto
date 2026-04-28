import Foundation

struct ConfidenceScorer: Sendable {
    private var recentBands: [Confidence] = []

    mutating func score(frameConfidence: Double) -> Confidence {
        let band = band(for: frameConfidence)
        recentBands.append(band)

        if recentBands.count > 3 {
            recentBands.removeFirst()
        }

        return smoothedBand()
    }

    private func band(for value: Double) -> Confidence {
        if value >= 0.70 {
            return .high
        }

        if value >= 0.40 {
            return .medium
        }

        return .low
    }

    private func smoothedBand() -> Confidence {
        var counts: [Confidence: Int] = [.high: 0, .medium: 0, .low: 0]

        for band in recentBands {
            counts[band, default: 0] += 1
        }

        let highCount = counts[.high, default: 0]
        let mediumCount = counts[.medium, default: 0]
        let lowCount = counts[.low, default: 0]

        if highCount >= mediumCount && highCount >= lowCount {
            return .high
        }

        if mediumCount >= lowCount {
            return .medium
        }

        return .low
    }
}
