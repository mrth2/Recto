import Foundation
import simd

struct BaselineProfile: Codable, Sendable, Equatable {
    let id: UUID
    let createdAt: Date
    let normalizedLandmarks: [LandmarkID: SIMD2<Double>]
    let captureQuality: Double
    let referenceShoulderWidth: Double
}
