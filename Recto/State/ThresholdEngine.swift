import Foundation

enum DriftSensitivity: String, CaseIterable, Sendable, Codable {
    case low
    case `default`
    case high
}

enum ThresholdEngine {
    struct Input {
        let smoothedDrift: Double
        let confidence: Confidence
        let previousTier: DriftTier
        let timeInCandidateTier: TimeInterval
    }

    private struct Thresholds: Sendable {
        let subtleEnter: Double
        let amberEnter: Double
        let strongEnter: Double
        let hysteresisDelta: Double
    }

    static func tier(_ input: Input, sensitivity: DriftSensitivity) -> DriftTier {
        guard input.confidence != .low else {
            return input.previousTier
        }

        let thresholds = self.thresholds(for: sensitivity)
        let drift = input.smoothedDrift

        switch input.previousTier {
        case .neutral:
            if drift >= thresholds.strongEnter { return .strong }
            if drift >= thresholds.amberEnter { return .amber }
            if drift >= thresholds.subtleEnter { return .subtle }
            return .neutral

        case .subtle:
            if drift >= thresholds.strongEnter { return .strong }
            if drift >= thresholds.amberEnter { return .amber }
            if drift < (thresholds.subtleEnter - thresholds.hysteresisDelta) { return .neutral }
            return .subtle

        case .amber:
            if drift >= thresholds.strongEnter { return .strong }
            if drift < (thresholds.amberEnter - thresholds.hysteresisDelta) {
                return lowerTier(from: drift, thresholds: thresholds)
            }
            return .amber

        case .strong:
            if drift < (thresholds.strongEnter - thresholds.hysteresisDelta) {
                if drift >= thresholds.amberEnter {
                    return .amber
                }
                return lowerTier(from: drift, thresholds: thresholds)
            }
            return .strong
        }
    }

    private static func thresholds(for sensitivity: DriftSensitivity) -> Thresholds {
        switch sensitivity {
        case .low:
            return Thresholds(subtleEnter: 10, amberEnter: 20, strongEnter: 34, hysteresisDelta: 2)
        case .default:
            return Thresholds(subtleEnter: 6, amberEnter: 16, strongEnter: 30, hysteresisDelta: 2)
        case .high:
            return Thresholds(subtleEnter: 4, amberEnter: 8, strongEnter: 20, hysteresisDelta: 2)
        }
    }

    private static func lowerTier(from drift: Double, thresholds: Thresholds) -> DriftTier {
        if drift >= thresholds.subtleEnter {
            return .subtle
        }

        if drift < (thresholds.subtleEnter - thresholds.hysteresisDelta) {
            return .neutral
        }

        return .subtle
    }
}
