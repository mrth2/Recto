import Foundation
import simd

struct RawDrift: Sendable, Equatable {
    let driftPercent: Double?
    let headAngleDegrees: Double?
    let isValid: Bool
}

enum DriftCalculator {
    static func drift(current: NormalizedLandmarks, baseline: BaselineProfile) -> RawDrift {
        guard current.shoulderWidth > 0 else {
            return RawDrift(driftPercent: nil, headAngleDegrees: nil, isValid: false)
        }

        let driftPercent = driftPercent(current: current, baseline: baseline)
        let headAngleDegrees = headAngleDegrees(from: current)
        let isValid = driftPercent != nil && headAngleDegrees != nil
        return RawDrift(driftPercent: driftPercent, headAngleDegrees: headAngleDegrees, isValid: isValid)
    }

    private static func driftPercent(current: NormalizedLandmarks, baseline: BaselineProfile) -> Double? {
        let commonKeys = Set(current.points.keys).intersection(baseline.normalizedLandmarks.keys)
        guard !commonKeys.isEmpty else { return nil }

        var weightedDistances: [(distance: Double, weight: Double)] = []

        for key in commonKeys {
            guard let confidence = current.confidences[key], confidence > 0 else {
                continue
            }

            let delta = current.points[key]! - baseline.normalizedLandmarks[key]!
            weightedDistances.append((distance: simd_length(delta), weight: confidence))
        }

        guard let medianDistance = weightedMedian(weightedDistances) else {
            return nil
        }

        return medianDistance * 100.0
    }

    private static func headAngleDegrees(from landmarks: NormalizedLandmarks) -> Double? {
        guard
            let leftShoulder = landmarks.points[.leftShoulder],
            let rightShoulder = landmarks.points[.rightShoulder],
            let leftConfidence = landmarks.confidences[.leftShoulder],
            let rightConfidence = landmarks.confidences[.rightShoulder],
            leftConfidence > 0,
            rightConfidence > 0
        else {
            return nil
        }

        let shoulderLine = rightShoulder - leftShoulder
        return atan2(shoulderLine.y, shoulderLine.x) * 180.0 / .pi
    }

    private static func weightedMedian(_ values: [(distance: Double, weight: Double)]) -> Double? {
        guard !values.isEmpty else { return nil }

        let sorted = values.sorted { lhs, rhs in
            lhs.distance < rhs.distance
        }
        let totalWeight = sorted.reduce(0.0) { partialResult, value in
            partialResult + value.weight
        }

        guard totalWeight > 0 else { return nil }

        let midpoint = totalWeight / 2.0
        var cumulativeWeight = 0.0

        for value in sorted {
            cumulativeWeight += value.weight
            if cumulativeWeight >= midpoint {
                return value.distance
            }
        }

        return sorted.last?.distance
    }
}
