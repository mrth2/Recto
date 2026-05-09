import CoreGraphics
import Foundation

struct PoseSignalProcessor: Sendable {
    struct GuardedFrame: Sendable, Equatable {
        let normalizedLandmarks: [SignalLandmarkID: SignalNormalizedLandmark]
        let averageConfidence: Float
        let confidenceBand: SignalConfidenceBand
    }

    struct DriftState: Sendable, Equatable {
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

    func guardAndNormalize(_ rawLandmarks: [SignalLandmarkSample]) -> GuardedFrame? {
        let samplesByID = Dictionary(uniqueKeysWithValues: rawLandmarks.map { ($0.id, $0) })
        guard let leftShoulder = samplesByID[.leftShoulder], leftShoulder.confidence >= shoulderConfidenceMinimum,
              let rightShoulder = samplesByID[.rightShoulder], rightShoulder.confidence >= shoulderConfidenceMinimum else {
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

        let shoulderAngle = atan2(rightShoulder.point.y - leftShoulder.point.y, rightShoulder.point.x - leftShoulder.point.x)

        var normalized: [SignalLandmarkID: SignalNormalizedLandmark] = [:]
        for sample in rawLandmarks {
            let isShoulder = sample.id == .leftShoulder || sample.id == .rightShoulder
            guard isShoulder || sample.confidence > eligibleLandmarkConfidenceMinimum else { continue }

            let translated = CGPoint(
                x: (sample.point.x - midpoint.x) / shoulderDistance,
                y: (sample.point.y - midpoint.y) / shoulderDistance
            )
            let aligned = rotate(translated, by: -shoulderAngle)

            normalized[sample.id] = SignalNormalizedLandmark(
                point: aligned,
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

    func makeBaseline(from frame: GuardedFrame) -> SignalBaselineProfile? {
        guard frame.averageConfidence >= baselineAverageConfidenceMinimum else { return nil }
        let baselineLandmarks = frame.normalizedLandmarks.mapValues { landmark in
            SignalBaselineLandmark(point: landmark.point, confidence: landmark.confidence)
        }
        return SignalBaselineProfile(capturedAt: Date(), landmarks: baselineLandmarks, quality: frame.averageConfidence)
    }

    func metricsWithoutBaseline(rawLandmarks: [SignalLandmarkSample], guardedFrame: GuardedFrame?) -> SignalSnapshot {
        SignalSnapshot(
            driftPercent: nil,
            confidence: guardedFrame?.confidenceBand ?? .low,
            hasBaseline: false,
            baselineQuality: nil,
            status: guardedFrame == nil ? .weakSignal : .ready,
            debugLandmarks: rawLandmarks,
            message: nil
        )
    }

    func metricsWithBaseline(
        rawLandmarks: [SignalLandmarkSample],
        guardedFrame: GuardedFrame?,
        baseline: SignalBaselineProfile,
        driftState: inout DriftState
    ) -> SignalSnapshot {
        guard let guardedFrame else {
            return SignalSnapshot(
                driftPercent: driftState.smoothedDrift,
                confidence: .low,
                hasBaseline: true,
                baselineQuality: baseline.quality,
                status: .weakSignal,
                debugLandmarks: rawLandmarks,
                message: nil
            )
        }

        let eligibleIDs = guardedFrame.normalizedLandmarks.keys.filter { id in
            guard let current = guardedFrame.normalizedLandmarks[id],
                  let baselineLandmark = baseline.landmarks[id] else { return false }
            return current.confidence > eligibleLandmarkConfidenceMinimum && baselineLandmark.confidence > eligibleLandmarkConfidenceMinimum
        }

        guard eligibleIDs.count >= minimumEligibleJointCount else {
            return SignalSnapshot(
                driftPercent: driftState.smoothedDrift,
                confidence: .low,
                hasBaseline: true,
                baselineQuality: baseline.quality,
                status: .weakSignal,
                debugLandmarks: rawLandmarks,
                message: nil
            )
        }

        let totalDistance = eligibleIDs.reduce(Float(0)) { partial, id in
            guard let current = guardedFrame.normalizedLandmarks[id], let baselineLandmark = baseline.landmarks[id] else { return partial }
            return partial + Float(distance(current.point, baselineLandmark.point))
        }
        let rawDrift = (totalDistance / Float(eligibleIDs.count)) * driftScale * 100

        if let previous = driftState.smoothedDrift, abs(rawDrift - previous) > outlierThreshold {
            return SignalSnapshot(
                driftPercent: previous,
                confidence: guardedFrame.confidenceBand,
                hasBaseline: true,
                baselineQuality: baseline.quality,
                status: .ready,
                debugLandmarks: rawLandmarks,
                message: nil
            )
        }

        let smoothed: Float
        if let previous = driftState.smoothedDrift {
            smoothed = smoothingAlpha * rawDrift + (1 - smoothingAlpha) * previous
        } else {
            smoothed = rawDrift
        }
        driftState.smoothedDrift = smoothed

        return SignalSnapshot(
            driftPercent: smoothed,
            confidence: guardedFrame.confidenceBand,
            hasBaseline: true,
            baselineQuality: baseline.quality,
            status: .ready,
            debugLandmarks: rawLandmarks,
            message: nil
        )
    }

    private func confidenceBand(for averageConfidence: Float) -> SignalConfidenceBand {
        if averageConfidence >= 0.75 { return .high }
        if averageConfidence >= 0.5 { return .medium }
        return .low
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    private func rotate(_ point: CGPoint, by angle: CGFloat) -> CGPoint {
        let cosAngle = cos(angle)
        let sinAngle = sin(angle)
        return CGPoint(
            x: point.x * cosAngle - point.y * sinAngle,
            y: point.x * sinAngle + point.y * cosAngle
        )
    }
}
