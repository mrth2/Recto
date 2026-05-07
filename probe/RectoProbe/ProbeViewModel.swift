import AVFoundation
import Combine
import Foundation

@MainActor
final class ProbeViewModel: ObservableObject {
    @Published var previewSession: AVCaptureSession?
    @Published var smoothedDrift: Float?
    @Published var confidence: ConfidenceBand = .low
    @Published var hasBaseline = false
    @Published var baselineQuality: Float = 0
    @Published var rawLandmarks: [LandmarkSample] = []
    @Published var statusMessage: String?
    @Published var errorMessage: String?

    var canSetBaseline: Bool {
        confidence != .low
    }

    var driftText: String {
        guard let smoothedDrift else { return "--" }
        return String(format: "%.1f%%", smoothedDrift)
    }

    var confidenceText: String {
        "SIGNAL: \(confidence.rawValue)"
    }

    private let captureSession = CaptureSession()
    private let pipeline = ProbeProcessingPipeline()

    func start() {
        Task {
            errorMessage = nil
            let granted = await requestCameraAccess()
            guard granted else {
                errorMessage = "Camera access is required for the probe"
                return
            }

            do {
                let configuredSession = try await captureSession.configure { [weak self] sampleBuffer, finish in
                    Task.detached(priority: .userInitiated) { [weak self] in
                        guard let self else {
                            finish()
                            return
                        }
                        let metrics = await self.pipeline.process(sampleBuffer: sampleBuffer)
                        await self.apply(metrics)
                        finish()
                    }
                }
                previewSession = configuredSession
                await captureSession.start()
            } catch {
                let message = (error as? LocalizedError)?.errorDescription ?? "Camera setup failed"
                errorMessage = message
                print("Camera setup failed: \(error)")
            }
        }
    }

    func setBaseline() {
        Task {
            let result = await pipeline.captureBaseline()
            switch result {
            case .success(let profile):
                hasBaseline = true
                baselineQuality = profile.quality
                smoothedDrift = nil
                statusMessage = String(format: "baseline set (quality %.2f)", profile.quality)
            case .failure:
                // Do not clear hasBaseline — an existing baseline in the pipeline remains valid.
                statusMessage = "signal too weak, adjust framing"
            }
        }
    }

    private func apply(_ metrics: ProbeMetrics) {
        smoothedDrift = metrics.smoothedDrift
        confidence = metrics.confidence
        rawLandmarks = metrics.rawLandmarks
        statusMessage = metrics.statusMessage
    }

    private func requestCameraAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .video) { granted in
                    continuation.resume(returning: granted)
                }
            }
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }
}

actor ProbeProcessingPipeline {
    enum BaselineCaptureResult: Sendable {
        case success(BaselineProfile)
        case failure
    }

    private let visionProcessor = VisionProcessor()
    private let signalProcessor = PoseSignalProcessor()
    private var latestGuardedFrame: PoseSignalProcessor.GuardedFrame?
    private var baseline: BaselineProfile?
    private var driftState = PoseSignalProcessor.DriftState()

    func process(sampleBuffer: CMSampleBuffer) async -> ProbeMetrics {
        let rawLandmarks = await visionProcessor.process(sampleBuffer: sampleBuffer)
        let guardedFrame = signalProcessor.guardAndNormalize(rawLandmarks)
        latestGuardedFrame = guardedFrame

        guard let baseline else {
            return signalProcessor.metricsWithoutBaseline(rawLandmarks: rawLandmarks, guardedFrame: guardedFrame)
        }

        return signalProcessor.metricsWithBaseline(
            rawLandmarks: rawLandmarks,
            guardedFrame: guardedFrame,
            baseline: baseline,
            driftState: &driftState
        )
    }

    func captureBaseline() -> BaselineCaptureResult {
        guard let latestGuardedFrame, let profile = signalProcessor.makeBaseline(from: latestGuardedFrame) else {
            return .failure
        }
        baseline = profile
        driftState.reset()
        return .success(profile)
    }
}
