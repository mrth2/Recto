import Foundation
import simd

enum LandmarkID: String, Sendable, CaseIterable, Codable {
    case nose
    case leftEar
    case rightEar
    case leftShoulder
    case rightShoulder
    case neck
}

struct Landmark: Sendable, Codable, Equatable {
    let position: SIMD2<Double>
    let confidence: Double
}

struct LandmarkSet: Sendable, Codable, Equatable {
    let timestamp: TimeInterval
    let points: [LandmarkID: Landmark]
    let frameConfidence: Double
}
