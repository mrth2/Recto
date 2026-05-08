import CoreGraphics
import Foundation

enum SignalConfidenceBand: String, Sendable, Equatable, CaseIterable {
    case high = "HIGH"
    case medium = "MED"
    case low = "LOW"
}

enum SignalStatus: String, Sendable, Equatable, CaseIterable {
    case ready
    case weakSignal
    case permissionDenied
    case cameraUnavailable
    case processing
}

enum SignalLandmarkID: String, Sendable, Equatable, CaseIterable, Identifiable {
    case nose
    case leftEye
    case rightEye
    case leftShoulder
    case rightShoulder
    case neck

    var id: String { rawValue }
}

struct SignalLandmarkSample: Identifiable, Sendable, Equatable {
    let id: SignalLandmarkID
    let point: CGPoint
    let confidence: Float
}

struct SignalNormalizedLandmark: Sendable, Equatable {
    let point: CGPoint
    let confidence: Float
}

struct SignalBaselineLandmark: Sendable, Equatable {
    let point: CGPoint
    let confidence: Float
}

struct SignalBaselineProfile: Sendable, Equatable {
    let capturedAt: Date
    let landmarks: [SignalLandmarkID: SignalBaselineLandmark]
    let quality: Float
}

struct SignalSnapshot: Sendable, Equatable {
    let driftPercent: Float?
    let confidence: SignalConfidenceBand
    let hasBaseline: Bool
    let baselineQuality: Float?
    let status: SignalStatus
    let debugLandmarks: [SignalLandmarkSample]
    let message: String?
}
