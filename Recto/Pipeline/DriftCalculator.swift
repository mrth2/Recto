import Foundation
import simd

struct RawDrift: Sendable, Equatable {
    let driftPercent: Double
    let headAngleDegrees: Double
}

enum DriftCalculator {
    static func drift(current: NormalizedLandmarks, baseline: BaselineProfile) -> RawDrift {
        let driftPercent = driftPercent(current: current, baseline: baseline)
        let headAngleDegrees = headAngleDegrees(from: current)
        return RawDrift(driftPercent: driftPercent, headAngleDegrees: headAngleDegrees)
    }

    private static func driftPercent(current: NormalizedLandmarks, baseline: BaselineProfile) -> Double {
        let commonKeys = Set(current.points.keys).intersection(baseline.normalizedLandmarks.keys)
        guard !commonKeys.isEmpty else { return 0 }

        var sum: Double = 0
        for key in commonKeys {
            let delta = current.points[key]! - baseline.normalizedLandmarks[key]!
            sum += simd_length(delta)
        }

        return (sum / Double(commonKeys.count)) * 100.0
    }

    private static func headAngleDegrees(from landmarks: NormalizedLandmarks) -> Double {
        guard
            let leftShoulder = landmarks.points[.leftShoulder],
            let rightShoulder = landmarks.points[.rightShoulder]
        else {
            return 0
        }

        let shoulderLine = rightShoulder - leftShoulder
        return atan2(shoulderLine.y, shoulderLine.x) * 180.0 / .pi
    }
}
