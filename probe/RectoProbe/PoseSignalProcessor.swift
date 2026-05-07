import CoreGraphics
import Foundation
import Vision

enum ConfidenceBand: String {
    case high = "HIGH"
    case medium = "MED"
    case low = "LOW"
}

struct LandmarkSample: Identifiable, Sendable {
    let joint: VNHumanBodyPoseObservation.JointName
    let point: CGPoint
    let confidence: Float

    var id: String { joint.rawValue.rawValue }
}

struct NormalizedLandmark: Sendable {
    let point: CGPoint
    let confidence: Float
}

struct BaselineLandmark: Sendable {
    let point: CGPoint
    let confidence: Float
}

struct BaselineProfile: Sendable {
    let capturedAt: Date
    let landmarks: [VNHumanBodyPoseObservation.JointName: BaselineLandmark]
    let quality: Float
}

struct ProbeMetrics: Sendable {
    let smoothedDrift: Float?
    let confidence: ConfidenceBand
    let rawLandmarks: [LandmarkSample]
    let statusMessage: String?
}

struct PoseSignalProcessor: Sendable {
    struct GuardedFrame: Sendable {
        let normalizedLandmarks: [VNHumanBodyPoseObservation.JointName: NormalizedLandmark]
        let averageConfidence: Float
        let confidenceBand: ConfidenceBand
    }

    struct DriftState: Sendable {
        var smoothedDrift: Float?

        mutating func reset() {
            smoothedDrift = nil
        }
    }

    private let shoulderConfidenceMinimum: Float = 0.5
    private let baselineAverageConfidenceMinimum: Float = 0.6
    private let eligibleLandmarkConfidenceMinimum: Float = 0.5
    private let minimumShoulderDistance: CGFloat = 0.05
    private let minimumEligibleJointCount = 3
    private let smoothingAlpha: Float = 0.15
    private let outlierThreshold: Float = 40
    private let driftScale: Float = 1.0

    func guardAndNormalize(_ rawLandmarks: [LandmarkSample]) -> GuardedFrame? {
        let samplesByJoint = Dictionary(uniqueKeysWithValues: rawLandmarks.map { ($0.joint, $0) })
        guard let leftShoulder = samplesByJoint[.leftShoulder], leftShoulder.confidence >= shoulderConfidenceMinimum,
              let rightShoulder = samplesByJoint[.rightShoulder], rightShoulder.confidence >= shoulderConfidenceMinimum else {
            return nil
        }

        let shoulderDistance = distance(leftShoulder.point, rightShoulder.point)
        guard shoulderDistance >= minimumShoulderDistance else {
            return nil
        }

        let midpoint = CGPoint(
            x: (leftShoulder.point.x + rightShoulder.point.x) / 2,
            y: (leftShoulder.point.y + rightShoulder.point.y) / 2
        )

        var normalized: [VNHumanBodyPoseObservation.JointName: NormalizedLandmark] = [:]
        for sample in rawLandmarks {
            let isShoulder = sample.joint == .leftShoulder || sample.joint == .rightShoulder
            guard isShoulder || sample.confidence > eligibleLandmarkConfidenceMinimum else { continue }
            normalized[sample.joint] = NormalizedLandmark(
                point: CGPoint(
                    x: (sample.point.x - midpoint.x) / shoulderDistance,
                    y: (sample.point.y - midpoint.y) / shoulderDistance
                ),
                confidence: sample.confidence
            )
        }

        guard !normalized.isEmpty else { return nil }
        let averageConfidence = normalized.values.map(\.confidence).reduce(0, +) / Float(normalized.count)
        return GuardedFrame(
            normalizedLandmarks: normalized,
            averageConfidence: averageConfidence,
            confidenceBand: confidenceBand(for: averageConfidence)
        )
    }

    func makeBaseline(from frame: GuardedFrame) -> BaselineProfile? {
        guard frame.averageConfidence >= baselineAverageConfidenceMinimum else { return nil }
        let baselineLandmarks = frame.normalizedLandmarks.mapValues { landmark in
            BaselineLandmark(point: landmark.point, confidence: landmark.confidence)
        }
        return BaselineProfile(capturedAt: Date(), landmarks: baselineLandmarks, quality: frame.averageConfidence)
    }

    func metricsWithoutBaseline(rawLandmarks: [LandmarkSample], guardedFrame: GuardedFrame?) -> ProbeMetrics {
        ProbeMetrics(
            smoothedDrift: nil,
            confidence: guardedFrame?.confidenceBand ?? .low,
            rawLandmarks: rawLandmarks,
            statusMessage: nil
        )
    }

    func metricsWithBaseline(
        rawLandmarks: [LandmarkSample],
        guardedFrame: GuardedFrame?,
        baseline: BaselineProfile,
        driftState: inout DriftState
    ) -> ProbeMetrics {
        guard let guardedFrame else {
            return ProbeMetrics(smoothedDrift: driftState.smoothedDrift, confidence: .low, rawLandmarks: rawLandmarks, statusMessage: nil)
        }

        let eligibleJoints = guardedFrame.normalizedLandmarks.keys.filter { joint in
            guard let current = guardedFrame.normalizedLandmarks[joint],
                  let baselineLandmark = baseline.landmarks[joint] else { return false }
            return current.confidence > eligibleLandmarkConfidenceMinimum && baselineLandmark.confidence > eligibleLandmarkConfidenceMinimum
        }

        guard eligibleJoints.count >= minimumEligibleJointCount else {
            return ProbeMetrics(smoothedDrift: driftState.smoothedDrift, confidence: .low, rawLandmarks: rawLandmarks, statusMessage: nil)
        }

        let totalDistance = eligibleJoints.reduce(Float(0)) { partial, joint in
            guard let current = guardedFrame.normalizedLandmarks[joint], let baselineLandmark = baseline.landmarks[joint] else { return partial }
            return partial + Float(distance(current.point, baselineLandmark.point))
        }
        let rawDrift = (totalDistance / Float(eligibleJoints.count)) * driftScale * 100

        if let previous = driftState.smoothedDrift, abs(rawDrift - previous) > outlierThreshold {
            return ProbeMetrics(smoothedDrift: previous, confidence: guardedFrame.confidenceBand, rawLandmarks: rawLandmarks, statusMessage: nil)
        }

        let smoothed: Float
        if let previous = driftState.smoothedDrift {
            smoothed = smoothingAlpha * rawDrift + (1 - smoothingAlpha) * previous
        } else {
            smoothed = rawDrift
        }
        driftState.smoothedDrift = smoothed

        return ProbeMetrics(smoothedDrift: smoothed, confidence: guardedFrame.confidenceBand, rawLandmarks: rawLandmarks, statusMessage: nil)
    }

    private func confidenceBand(for averageConfidence: Float) -> ConfidenceBand {
        if averageConfidence >= 0.75 { return .high }
        if averageConfidence >= 0.5 { return .medium }
        return .low
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
