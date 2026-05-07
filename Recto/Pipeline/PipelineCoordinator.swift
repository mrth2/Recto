import Foundation
import simd

enum PipelineCoordinatorError: Error, Equatable {
    case emptyBaselineSamples
    case baselineSampleMissingLandmarks
}

actor PipelineCoordinator {
    private let baseline: BaselineProfile
    private let sensitivity: DriftSensitivity

    private var smoother = Smoother()
    private var lastSmoothedDrift: Double = 0.0
    private var recentSmoothedDrift: [Double] = []
    private var previousConfidence: Confidence = .medium
    private var confidenceConsecutiveCount = 0
    private var previousTier: DriftTier = .neutral
    private var currentCandidateTier: DriftTier = .neutral
    private var candidateTierStartedAt: TimeInterval?

    init(baseline: BaselineProfile, sensitivity: DriftSensitivity) {
        self.baseline = baseline
        self.sensitivity = sensitivity
    }

    static func buildBaseline(from samples: [LandmarkSet]) throws -> BaselineProfile {
        guard !samples.isEmpty else {
            throw PipelineCoordinatorError.emptyBaselineSamples
        }

        var normalizedSamples: [NormalizedLandmarks] = []
        normalizedSamples.reserveCapacity(samples.count)

        for sample in samples {
            let normalized = Normalizer.normalize(sample)
            guard normalized.shoulderWidth > 0, !normalized.points.isEmpty else {
                throw PipelineCoordinatorError.baselineSampleMissingLandmarks
            }
            normalizedSamples.append(normalized)
        }

        let grouped = Dictionary(grouping: normalizedSamples.flatMap { $0.points }) { $0.key }
        let averagedLandmarks = grouped.mapValues { entries -> SIMD2<Double> in
            let total = entries.reduce(SIMD2<Double>(0, 0)) { partial, entry in
                partial + entry.value
            }
            return total / Double(entries.count)
        }

        let quality = samples.reduce(0.0) { partial, sample in
            partial + sample.frameConfidence
        } / Double(samples.count)

        let shoulderWidth = normalizedSamples.reduce(0.0) { partial, sample in
            partial + sample.shoulderWidth
        } / Double(normalizedSamples.count)

        return BaselineProfile(
            id: UUID(),
            createdAt: Date(),
            normalizedLandmarks: averagedLandmarks,
            captureQuality: quality,
            referenceShoulderWidth: shoulderWidth
        )
    }

    func process(landmarks: LandmarkSet) async throws -> DriftMetrics {
        let normalized = Normalizer.normalize(landmarks)
        let rawDrift = DriftCalculator.drift(current: normalized, baseline: baseline)

        let isValidFrame = rawDrift.isValid
        let headAngle = rawDrift.headAngleDegrees ?? 0.0
        let smoothedDrift: Double
        let confidenceResult: ConfidenceResult

        if isValidFrame {
            let driftValue = rawDrift.driftPercent ?? 0.0
            smoothedDrift = smoother.apply(driftPercent: driftValue)
            lastSmoothedDrift = smoothedDrift

            recentSmoothedDrift.append(smoothedDrift)
            if recentSmoothedDrift.count > 10 {
                recentSmoothedDrift.removeFirst(recentSmoothedDrift.count - 10)
            }

            confidenceResult = ConfidenceScorer.score(
                landmarkSet: landmarks,
                recentDriftPercentages: recentSmoothedDrift,
                previous: previousConfidence,
                consecutiveCount: confidenceConsecutiveCount
            )
        } else {
            smoothedDrift = lastSmoothedDrift
            let nextConsecutiveCount = previousConfidence == .low ? (confidenceConsecutiveCount + 1) : 1
            confidenceResult = ConfidenceResult(confidence: .low, consecutiveCount: nextConsecutiveCount)
        }

        previousConfidence = confidenceResult.confidence
        confidenceConsecutiveCount = confidenceResult.consecutiveCount

        let now = landmarks.timestamp
        let candidateTier = ThresholdEngine.tier(
            .init(
                smoothedDrift: smoothedDrift,
                confidence: confidenceResult.confidence,
                previousTier: previousTier,
                timeInCandidateTier: elapsedCandidateDuration(at: now)
            ),
            sensitivity: sensitivity
        )

        if candidateTier != previousTier {
            if candidateTier != currentCandidateTier {
                currentCandidateTier = candidateTier
                candidateTierStartedAt = now
            }

            let startedAt = candidateTierStartedAt ?? now
            if now - startedAt >= 3.0 {
                previousTier = candidateTier
                currentCandidateTier = previousTier
                candidateTierStartedAt = nil
            }
        } else {
            currentCandidateTier = previousTier
            candidateTierStartedAt = nil
        }

        return DriftMetrics(
            timestamp: landmarks.timestamp,
            driftPercent: smoothedDrift,
            headAngleDegrees: headAngle,
            confidence: confidenceResult.confidence,
            tier: previousTier
        )
    }

    private func elapsedCandidateDuration(at now: TimeInterval) -> TimeInterval {
        guard let candidateTierStartedAt else { return 0.0 }
        return max(0.0, now - candidateTierStartedAt)
    }
}
