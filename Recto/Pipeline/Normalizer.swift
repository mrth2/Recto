import Foundation
import simd

struct NormalizedLandmarks: Sendable, Equatable {
    let points: [LandmarkID: SIMD2<Double>]
    let confidences: [LandmarkID: Double]
    let shoulderWidth: Double
}

enum Normalizer {
    static func normalize(_ landmarks: LandmarkSet) -> NormalizedLandmarks {
        guard
            let leftShoulder = landmarks.points[.leftShoulder]?.position,
            let rightShoulder = landmarks.points[.rightShoulder]?.position
        else {
            return NormalizedLandmarks(points: [:], confidences: [:], shoulderWidth: 0)
        }

        let shoulderMidpoint = (leftShoulder + rightShoulder) / 2.0
        let shoulderWidth = simd_length(rightShoulder - leftShoulder)

        guard shoulderWidth > 0 else {
            return NormalizedLandmarks(points: [:], confidences: [:], shoulderWidth: 0)
        }

        var normalizedPoints: [LandmarkID: SIMD2<Double>] = [:]
        var normalizedConfidences: [LandmarkID: Double] = [:]
        for (landmarkID, landmark) in landmarks.points {
            normalizedPoints[landmarkID] = (landmark.position - shoulderMidpoint) / shoulderWidth
            normalizedConfidences[landmarkID] = landmark.confidence
        }

        return NormalizedLandmarks(
            points: normalizedPoints,
            confidences: normalizedConfidences,
            shoulderWidth: shoulderWidth
        )
    }
}
