import AVFoundation
import Combine
import Foundation

@MainActor
final class ProbeViewModel: ObservableObject {
    @Published var previewSession: AVCaptureSession?
    @Published var smoothedDrift: Float?
    @Published var confidence: SignalConfidenceBand = .low
    @Published var hasBaseline = false
    @Published var baselineQuality: Float = 0
    @Published var rawLandmarks: [SignalLandmarkSample] = []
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
    private let visionProcessor = VisionProcessor()
    private let signalCore = PoseSignalCore()
    private var hasReceivedFrame = false
    private var noFrameWatchdog: Task<Void, Never>?

    func start() {
        Task {
            noFrameWatchdog?.cancel()
            hasReceivedFrame = false
            errorMessage = nil
            let granted = await requestCameraAccess()
            guard granted else {
                errorMessage = "Camera access is required for the probe"
                apply(SignalSnapshot(
                    driftPercent: smoothedDrift,
                    confidence: .low,
                    hasBaseline: hasBaseline,
                    baselineQuality: hasBaseline ? baselineQuality : nil,
                    status: .permissionDenied,
                    debugLandmarks: rawLandmarks,
                    message: nil
                ))
                return
            }

            do {
                let configuredSession = try await captureSession.configure { [weak self] sampleBuffer, finish in
                    Task.detached(priority: .userInitiated) { [weak self] in
                        guard let self else {
                            finish()
                            return
                        }
                        await self.markFrameReceivedIfNeeded()
                        let rawLandmarks = await self.visionProcessor.process(sampleBuffer: sampleBuffer)
                        let snapshot = await self.signalCore.process(rawLandmarks: rawLandmarks)
                        await self.apply(snapshot)
                        finish()
                    }
                }
                previewSession = configuredSession
                await captureSession.start()
                statusMessage = "camera started, waiting for frames"
                startNoFrameWatchdog()
            } catch {
                let message = (error as? LocalizedError)?.errorDescription ?? "Camera setup failed"
                errorMessage = message
                let status: SignalStatus = message == "Front camera unavailable" ? .cameraUnavailable : .cameraUnavailable
                apply(SignalSnapshot(
                    driftPercent: smoothedDrift,
                    confidence: .low,
                    hasBaseline: hasBaseline,
                    baselineQuality: hasBaseline ? baselineQuality : nil,
                    status: status,
                    debugLandmarks: rawLandmarks,
                    message: message
                ))
                print("Camera setup failed: \(error)")
            }
        }
    }

    private func startNoFrameWatchdog() {
        noFrameWatchdog?.cancel()
        noFrameWatchdog = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard let self else { return }
            guard !Task.isCancelled else { return }
            if !hasReceivedFrame {
                errorMessage = "camera opened but no frames received"
                statusMessage = "camera stream stalled"
            }
        }
    }

    private func markFrameReceivedIfNeeded() {
        if !hasReceivedFrame {
            hasReceivedFrame = true
            noFrameWatchdog?.cancel()
            errorMessage = nil
            statusMessage = "camera live"
        }
    }

    func setBaseline() {
        Task {
            let result = await signalCore.setBaseline()
            switch result {
            case .success(let profile):
                hasBaseline = true
                baselineQuality = profile.quality
                smoothedDrift = nil
                statusMessage = String(format: "baseline set (quality %.2f)", profile.quality)
            case .rejected(let snapshot):
                apply(snapshot)
            }
        }
    }

    private func apply(_ snapshot: SignalSnapshot) {
        smoothedDrift = snapshot.driftPercent
        confidence = snapshot.confidence
        hasBaseline = snapshot.hasBaseline
        baselineQuality = snapshot.baselineQuality ?? 0
        rawLandmarks = snapshot.debugLandmarks
        if let message = snapshot.message {
            statusMessage = message
        } else if snapshot.status == .weakSignal && !snapshot.hasBaseline {
            statusMessage = "waiting for shoulders"
        } else if snapshot.status == .ready {
            statusMessage = nil
        }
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
