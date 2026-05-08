import Foundation

enum SignalBaselineResult: Sendable, Equatable {
    case success(SignalBaselineProfile)
    case rejected(SignalSnapshot)
}

protocol SignalCore: Sendable {
    func process(rawLandmarks: [SignalLandmarkSample]) async -> SignalSnapshot
    func setBaseline() async -> SignalBaselineResult
    func resetBaseline() async
}

actor PoseSignalCore: SignalCore {
    private let signalProcessor = PoseSignalProcessor()
    private var latestGuardedFrame: PoseSignalProcessor.GuardedFrame?
    private var baseline: SignalBaselineProfile?
    private var driftState = PoseSignalProcessor.DriftState()
    private var lastSnapshot = SignalSnapshot(
        driftPercent: nil,
        confidence: .low,
        hasBaseline: false,
        baselineQuality: nil,
        status: .processing,
        debugLandmarks: [],
        message: nil
    )

    func process(rawLandmarks: [SignalLandmarkSample]) async -> SignalSnapshot {
        let guardedFrame = signalProcessor.guardAndNormalize(rawLandmarks)
        latestGuardedFrame = guardedFrame

        let snapshot: SignalSnapshot
        if let baseline {
            snapshot = signalProcessor.metricsWithBaseline(
                rawLandmarks: rawLandmarks,
                guardedFrame: guardedFrame,
                baseline: baseline,
                driftState: &driftState
            )
        } else {
            snapshot = signalProcessor.metricsWithoutBaseline(rawLandmarks: rawLandmarks, guardedFrame: guardedFrame)
        }

        lastSnapshot = snapshot
        return snapshot
    }

    func setBaseline() async -> SignalBaselineResult {
        guard let latestGuardedFrame, let profile = signalProcessor.makeBaseline(from: latestGuardedFrame) else {
            let rejected = SignalSnapshot(
                driftPercent: lastSnapshot.driftPercent,
                confidence: .low,
                hasBaseline: baseline != nil,
                baselineQuality: baseline?.quality,
                status: .weakSignal,
                debugLandmarks: lastSnapshot.debugLandmarks,
                message: "signal too weak, adjust framing"
            )
            lastSnapshot = rejected
            return .rejected(rejected)
        }

        baseline = profile
        driftState.reset()
        let accepted = SignalSnapshot(
            driftPercent: nil,
            confidence: latestGuardedFrame.confidenceBand,
            hasBaseline: true,
            baselineQuality: profile.quality,
            status: .ready,
            debugLandmarks: lastSnapshot.debugLandmarks,
            message: String(format: "baseline set (quality %.2f)", profile.quality)
        )
        lastSnapshot = accepted
        return .success(profile)
    }

    func resetBaseline() async {
        baseline = nil
        driftState.reset()
        lastSnapshot = SignalSnapshot(
            driftPercent: nil,
            confidence: lastSnapshot.confidence,
            hasBaseline: false,
            baselineQuality: nil,
            status: lastSnapshot.status,
            debugLandmarks: lastSnapshot.debugLandmarks,
            message: nil
        )
    }
}
