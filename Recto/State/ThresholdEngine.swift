import Foundation

enum DriftSensitivity: String, Sendable, Codable, Equatable {
    case relaxed
    case standard
    case strict
}

struct ThresholdEngine: Sendable {
    private struct Thresholds: Sendable {
        let subtleEnter: Double
        let amberEnter: Double
        let strongEnter: Double
        let hysteresisDelta: Double
    }

    private let thresholds: Thresholds
    private(set) var currentTier: DriftTier = .neutral

    init(sensitivity: DriftSensitivity = .standard) {
        thresholds = Self.thresholds(for: sensitivity)
    }

    mutating func updateTier(driftPercent: Double, confidence: Confidence) -> DriftTier {
        guard confidence != .low else {
            return currentTier
        }

        switch currentTier {
        case .neutral:
            if driftPercent >= thresholds.strongEnter {
                currentTier = .strong
            } else if driftPercent >= thresholds.amberEnter {
                currentTier = .amber
            } else if driftPercent >= thresholds.subtleEnter {
                currentTier = .subtle
            }
        case .subtle:
            if driftPercent >= thresholds.strongEnter {
                currentTier = .strong
            } else if driftPercent >= thresholds.amberEnter {
                currentTier = .amber
            } else if driftPercent < (thresholds.subtleEnter - thresholds.hysteresisDelta) {
                currentTier = .neutral
            }
        case .amber:
            if driftPercent >= thresholds.strongEnter {
                currentTier = .strong
            } else if driftPercent < (thresholds.amberEnter - thresholds.hysteresisDelta) {
                currentTier = subtleOrNeutral(for: driftPercent)
            }
        case .strong:
            if driftPercent < thresholds.strongEnter {
                if driftPercent >= thresholds.amberEnter {
                    currentTier = .amber
                } else {
                    currentTier = subtleOrNeutral(for: driftPercent)
                }
            }
        }

        return currentTier
    }

    private static func thresholds(for sensitivity: DriftSensitivity) -> Thresholds {
        switch sensitivity {
        case .relaxed:
            return Thresholds(subtleEnter: 12, amberEnter: 22, strongEnter: 32, hysteresisDelta: 2)
        case .standard:
            return Thresholds(subtleEnter: 8, amberEnter: 16, strongEnter: 26, hysteresisDelta: 2)
        case .strict:
            return Thresholds(subtleEnter: 6, amberEnter: 12, strongEnter: 22, hysteresisDelta: 2)
        }
    }

    private func subtleOrNeutral(for driftPercent: Double) -> DriftTier {
        if driftPercent >= thresholds.subtleEnter {
            return .subtle
        }

        if driftPercent < (thresholds.subtleEnter - thresholds.hysteresisDelta) {
            return .neutral
        }

        return .subtle
    }
}
