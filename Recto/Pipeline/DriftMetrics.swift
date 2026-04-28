import Foundation

enum Confidence: String, Sendable, Codable, Equatable {
    case high
    case medium
    case low
}

enum DriftTier: String, Sendable, Codable, Equatable {
    case neutral
    case subtle
    case amber
    case strong
}

struct DriftMetrics: Sendable, Equatable {
    let timestamp: TimeInterval
    let driftPercent: Double
    let headAngleDegrees: Double
    let confidence: Confidence
    let tier: DriftTier
}
