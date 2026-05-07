# RECTO Technical Probe Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers-subagent-driven-development (recommended) or superpowers-executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a disposable single-window macOS SwiftUI technical probe that shows front-camera Vision body-pose landmarks, captures an in-memory shoulder-normalized baseline, and displays live smoothed Drift % plus Confidence.

**Architecture:** Keep the probe as a separate `probe/RectoProbe.xcodeproj` macOS app with no production MVP files. AVFoundation capture throttles and drops frames before a small processing pipeline actor runs Vision and deterministic signal math off the main actor, then publishes UI state to one SwiftUI window. Baseline, smoothing state, status messages, and overlay landmarks live only in process memory.

**Tech Stack:** Swift, SwiftUI, AppKit bridge, AVFoundation, Vision, CoreGraphics, macOS Xcode app target

---

## File Map

- Create: `probe/RectoProbe.xcodeproj` — standalone macOS SwiftUI app project named `RectoProbe`; no test target, packages, CI, signing workflow, menu bar scene, persistence, or MVP target.
- Create/Modify: `probe/RectoProbe/Info.plist` — camera usage description only.
- Create/Modify: `probe/RectoProbe/RectoProbe.entitlements` — camera sandbox entitlement only.
- Create/Modify: `probe/RectoProbe/RectoProbeApp.swift` — app entry point with one `WindowGroup` sized to 800x600.
- Create/Modify: `probe/RectoProbe/ContentView.swift` — single-window UI with camera preview, DEBUG overlay, Drift %, Confidence, Set Baseline button, and process-local status/error text.
- Create/Modify: `probe/RectoProbe/ProbeViewModel.swift` — `@MainActor` UI state plus private processing pipeline actor that coordinates Vision, signal math, baseline capture, smoothing reset, and capture callbacks.
- Create/Modify: `probe/RectoProbe/CaptureSession.swift` — actor-owned AVFoundation setup for the front camera at `vga640x480`, sample-buffer delegate bridge, 12 Hz throttle, and frame dropping while Vision is busy.
- Create/Modify: `probe/RectoProbe/VisionProcessor.swift` — actor wrapping `VNDetectHumanBodyPoseRequest`, extracting `nose`, `leftEye`, `rightEye`, `leftShoulder`, `rightShoulder`, and `neck` landmarks with confidences.
- Create/Modify: `probe/RectoProbe/PoseSignalProcessor.swift` — pure signal math: shoulder guards, normalization, baseline validation, confidence bands, eligible-joint drift, outlier rejection, and EMA smoothing.
- Create/Modify: `probe/RectoProbe/CameraPreviewView.swift` — `NSViewRepresentable` for `AVCaptureVideoPreviewLayer`.
- Create/Modify: `probe/RectoProbe/DebugOverlayView.swift` — DEBUG-only SwiftUI landmark dot overlay converting Vision-normalized points to preview coordinates.

No files are added for tests, persistence, onboarding, settings, menu bar UI, CSV logging, reports, signing, notarization, installers, or production MVP architecture.

---

### Task 1: Create the Standalone macOS Probe Project

**Files:**
- Create: `probe/RectoProbe.xcodeproj`
- Create: `probe/RectoProbe/Info.plist`
- Create: `probe/RectoProbe/RectoProbe.entitlements`
- Create: `probe/RectoProbe/RectoProbeApp.swift`
- Create: `probe/RectoProbe/ContentView.swift`

- [ ] **Step 1: Create the probe parent directory**

Run from repository root:

```bash
mkdir -p probe
```

Expected: command exits with status `0`; `probe/` exists.

- [ ] **Step 2: Create the Xcode app project with exact options**

Open Xcode and choose **File > New > Project > macOS > App**. Use these values exactly:

```text
Product Name: RectoProbe
Team: None
Organization Identifier: com.recto
Interface: SwiftUI
Language: Swift
Use Core Data: unchecked
Include Tests: unchecked
Location: /Users/kyle/Workspace/Recto/probe
Create Git repository on my Mac: unchecked
```

Expected: Xcode creates `probe/RectoProbe.xcodeproj` and `probe/RectoProbe/` with a single macOS app target named `RectoProbe`. If Xcode asks whether to create a folder named `RectoProbe`, accept the default project layout.

- [ ] **Step 3: Verify that no test target was created**

Run from repository root:

```bash
xcodebuild -list -project probe/RectoProbe.xcodeproj
```

Expected key output lines include:

```text
Targets:
    RectoProbe

Schemes:
    RectoProbe
```

Expected: there is no `RectoProbeTests` target and no `RectoProbeUITests` target.

- [ ] **Step 4: Replace `Info.plist` with camera-only metadata**

Write exactly this content to `probe/RectoProbe/Info.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSCameraUsageDescription</key>
    <string>RECTO technical probe uses the front camera to estimate posture drift with on-device Vision. Frames are processed in memory only.</string>
</dict>
</plist>
```

- [ ] **Step 5: Replace `RectoProbe.entitlements` with the camera entitlement only**

Write exactly this content to `probe/RectoProbe/RectoProbe.entitlements`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.app-sandbox</key>
    <true/>
    <key>com.apple.security.device.camera</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 6: Ensure the target uses the plist and entitlements files**

In Xcode, select the `RectoProbe` target and set these build settings exactly if Xcode did not set them automatically:

```text
Info.plist File: RectoProbe/Info.plist
Code Signing Entitlements: RectoProbe/RectoProbe.entitlements
```

Expected: the target builds with camera usage metadata and camera sandbox entitlement. Do not add signing, notarization, hardened runtime changes, or distribution settings.

- [ ] **Step 7: Build the empty generated app once**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 8: Commit the project bootstrap**

Run from repository root:

```bash
git add probe/RectoProbe.xcodeproj probe/RectoProbe
git commit -m "chore: bootstrap recto technical probe"
```

Expected: commit succeeds. Do not add any `.xcuserdata` files if Xcode created user-specific files.

---

### Task 2: Add Shared Pose Signal Models and Math

**Files:**
- Create/Modify: `probe/RectoProbe/PoseSignalProcessor.swift`

- [ ] **Step 1: Add the deterministic signal processor file**

Write exactly this content to `probe/RectoProbe/PoseSignalProcessor.swift`:

```swift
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

    var id: String { joint.rawValue }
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
```

- [ ] **Step 2: Build to validate type names and Vision imports**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 3: Commit signal models and math**

Run from repository root:

```bash
git add probe/RectoProbe/PoseSignalProcessor.swift
git commit -m "feat: add probe signal processor"
```

---

### Task 3: Add Vision Body Pose Processing

**Files:**
- Create/Modify: `probe/RectoProbe/VisionProcessor.swift`

- [ ] **Step 1: Add the Vision processor actor**

Write exactly this content to `probe/RectoProbe/VisionProcessor.swift`:

```swift
import AVFoundation
import CoreImage
import Foundation
import Vision

actor VisionProcessor {
    private let joints: [VNHumanBodyPoseObservation.JointName] = [
        .nose,
        .leftEye,
        .rightEye,
        .leftShoulder,
        .rightShoulder,
        .neck
    ]

    func process(sampleBuffer: CMSampleBuffer) async -> [LandmarkSample] {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .leftMirrored, options: [:])

        do {
            try handler.perform([request])
            guard let observation = request.results?.first else { return [] }
            let recognizedPoints = try observation.recognizedPoints(.all)
            let samples = joints.compactMap { joint -> LandmarkSample? in
                guard let recognizedPoint = recognizedPoints[joint] else { return nil }
                return LandmarkSample(
                    joint: joint,
                    point: CGPoint(x: recognizedPoint.location.x, y: recognizedPoint.location.y),
                    confidence: recognizedPoint.confidence
                )
            }

            #if DEBUG
            let summary = samples.map { "\($0.joint.rawValue)=\(String(format: \"%.2f\", $0.confidence))" }.joined(separator: " ")
            if !summary.isEmpty {
                print("Vision landmarks: \(summary)")
            }
            #endif

            return samples
        } catch {
            #if DEBUG
            print("Vision request failed: \(error.localizedDescription)")
            #endif
            return []
        }
    }
}
```

- [ ] **Step 2: Build to verify Vision body-pose symbols compile**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 3: Commit Vision processing**

Run from repository root:

```bash
git add probe/RectoProbe/VisionProcessor.swift
git commit -m "feat: add body pose vision processor"
```

---

### Task 4: Add AVFoundation Front Camera Capture

**Files:**
- Create/Modify: `probe/RectoProbe/CaptureSession.swift`

- [ ] **Step 1: Add the capture session actor and delegate bridge**

Write exactly this content to `probe/RectoProbe/CaptureSession.swift`:

```swift
import AVFoundation
import Foundation
import QuartzCore

enum CaptureSessionError: LocalizedError {
    case frontCameraUnavailable
    case cameraInputUnavailable
    case videoOutputUnavailable
    case configurationFailed

    var errorDescription: String? {
        switch self {
        case .frontCameraUnavailable:
            return "Front camera unavailable"
        case .cameraInputUnavailable, .videoOutputUnavailable, .configurationFailed:
            return "Camera setup failed"
        }
    }
}

actor CaptureSession {
    private let session = AVCaptureSession()
    private var sampleDelegate: SampleBufferDelegate?
    private var isConfigured = false

    func configure(frameHandler: @escaping @Sendable (CMSampleBuffer, @escaping @Sendable () -> Void) -> Void) throws -> AVCaptureSession {
        if isConfigured { return session }

        session.beginConfiguration()
        session.sessionPreset = .vga640x480

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            session.commitConfiguration()
            throw CaptureSessionError.frontCameraUnavailable
        }

        guard let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else {
            session.commitConfiguration()
            throw CaptureSessionError.cameraInputUnavailable
        }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]

        guard session.canAddOutput(output) else {
            session.commitConfiguration()
            throw CaptureSessionError.videoOutputUnavailable
        }

        let delegate = SampleBufferDelegate(frameHandler: frameHandler)
        output.setSampleBufferDelegate(delegate, queue: delegate.queue)
        session.addOutput(output)
        sampleDelegate = delegate

        session.commitConfiguration()
        isConfigured = true
        return session
    }

    func start() {
        guard isConfigured, !session.isRunning else { return }
        session.startRunning()
    }

    func stop() {
        guard session.isRunning else { return }
        session.stopRunning()
    }
}

final class SampleBufferDelegate: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let queue = DispatchQueue(label: "com.recto.probe.capture-samples")
    private let minimumInterval: TimeInterval = 1.0 / 12.0
    private let frameHandler: @Sendable (CMSampleBuffer, @escaping @Sendable () -> Void) -> Void
    private var lastAcceptedAt: CFTimeInterval = 0
    private var isVisionBusy = false

    init(frameHandler: @escaping @Sendable (CMSampleBuffer, @escaping @Sendable () -> Void) -> Void) {
        self.frameHandler = frameHandler
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastAcceptedAt >= minimumInterval else { return }
        guard !isVisionBusy else { return }

        lastAcceptedAt = now
        isVisionBusy = true
        frameHandler(sampleBuffer) { [weak self] in
            self?.queue.async {
                self?.isVisionBusy = false
            }
        }
    }
}
```

- [ ] **Step 2: Build to validate AVFoundation setup code**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 3: Commit camera capture**

Run from repository root:

```bash
git add probe/RectoProbe/CaptureSession.swift
git commit -m "feat: add front camera capture session"
```

---

### Task 5: Add the AppKit Camera Preview Bridge

**Files:**
- Create/Modify: `probe/RectoProbe/CameraPreviewView.swift`

- [ ] **Step 1: Add the preview layer view**

Write exactly this content to `probe/RectoProbe/CameraPreviewView.swift`:

```swift
import AVFoundation
import SwiftUI

struct CameraPreviewView: NSViewRepresentable {
    let session: AVCaptureSession?

    func makeNSView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        view.previewLayer.videoGravity = .resizeAspectFill
        view.previewLayer.session = session
        return view
    }

    func updateNSView(_ nsView: PreviewContainerView, context: Context) {
        nsView.previewLayer.session = session
    }
}

final class PreviewContainerView: NSView {
    override var wantsUpdateLayer: Bool { true }
    let previewLayer = AVCaptureVideoPreviewLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = CALayer()
        layer?.addSublayer(previewLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        previewLayer.frame = bounds
    }
}
```

- [ ] **Step 2: Build to verify the SwiftUI/AppKit bridge compiles**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 3: Commit camera preview bridge**

Run from repository root:

```bash
git add probe/RectoProbe/CameraPreviewView.swift
git commit -m "feat: add camera preview view"
```

---

### Task 6: Add DEBUG Landmark Overlay

**Files:**
- Create/Modify: `probe/RectoProbe/DebugOverlayView.swift`

- [ ] **Step 1: Add the DEBUG-only overlay view**

Write exactly this content to `probe/RectoProbe/DebugOverlayView.swift`:

```swift
import SwiftUI

#if DEBUG
struct DebugOverlayView: View {
    let landmarks: [LandmarkSample]

    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                for landmark in landmarks {
                    let point = CGPoint(
                        x: landmark.point.x * size.width,
                        y: (1 - landmark.point.y) * size.height
                    )
                    let radius: CGFloat = landmark.confidence >= 0.75 ? 5 : 3
                    let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(.green))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
#endif
```

- [ ] **Step 2: Build Debug to verify the overlay compiles**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -configuration Debug -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 3: Build Release to verify the DEBUG overlay is excluded cleanly**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -configuration Release -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 4: Commit debug overlay**

Run from repository root:

```bash
git add probe/RectoProbe/DebugOverlayView.swift
git commit -m "feat: add debug landmark overlay"
```

---

### Task 7: Wire Processing Pipeline and UI State

**Files:**
- Create/Modify: `probe/RectoProbe/ProbeViewModel.swift`

- [ ] **Step 1: Add the main actor view model and private pipeline actor**

Write exactly this content to `probe/RectoProbe/ProbeViewModel.swift`:

```swift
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
                hasBaseline = false
                statusMessage = "signal too weak, adjust framing"
            }
        }
    }

    private func apply(_ metrics: ProbeMetrics) {
        smoothedDrift = metrics.smoothedDrift
        confidence = metrics.confidence
        rawLandmarks = metrics.rawLandmarks
        if let statusMessage = metrics.statusMessage {
            self.statusMessage = statusMessage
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
```

- [ ] **Step 2: Build to verify actor and main-actor signatures**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 3: Commit pipeline wiring**

Run from repository root:

```bash
git add probe/RectoProbe/ProbeViewModel.swift
git commit -m "feat: wire probe processing pipeline"
```

---

### Task 8: Build the Single-Window Probe UI

**Files:**
- Create/Modify: `probe/RectoProbe/RectoProbeApp.swift`
- Create/Modify: `probe/RectoProbe/ContentView.swift`

- [ ] **Step 1: Replace the app entry point with one 800x600 window**

Write exactly this content to `probe/RectoProbe/RectoProbeApp.swift`:

```swift
import SwiftUI

@main
struct RectoProbeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(width: 800, height: 600)
        }
        .windowResizability(.contentSize)
    }
}
```

- [ ] **Step 2: Replace the content view with the probe UI**

Write exactly this content to `probe/RectoProbe/ContentView.swift`:

```swift
import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ProbeViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            CameraPreviewView(session: viewModel.previewSession)
                .frame(width: 800, height: 600)
                .background(Color.black)

            #if DEBUG
            DebugOverlayView(landmarks: viewModel.rawLandmarks)
                .frame(width: 800, height: 600)
            #endif

            VStack(spacing: 10) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.red.opacity(0.85), in: RoundedRectangle(cornerRadius: 10))
                }

                HStack(alignment: .bottom, spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Drift %")
                            .font(.caption.monospaced())
                            .foregroundStyle(.white.opacity(0.75))
                        Text(viewModel.driftText)
                            .font(.system(size: 48, weight: .bold, design: .monospaced))
                            .foregroundStyle(viewModel.hasBaseline ? .white : .white.opacity(0.45))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(viewModel.confidenceText)
                            .font(.system(size: 18, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.white)
                        if let statusMessage = viewModel.statusMessage {
                            Text(statusMessage)
                                .font(.caption.monospaced())
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }

                    Spacer()

                    Button("Set Baseline") {
                        viewModel.setBaseline()
                    }
                    .disabled(!viewModel.canSetBaseline)
                    .keyboardShortcut(.defaultAction)
                }
                .padding(18)
                .background(.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
                .padding(18)
            }
        }
        .frame(width: 800, height: 600)
        .task {
            viewModel.start()
        }
    }
}
```

- [ ] **Step 3: Build to validate the complete probe app compiles**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 4: Commit single-window UI wiring**

Run from repository root:

```bash
git add probe/RectoProbe/RectoProbeApp.swift probe/RectoProbe/ContentView.swift
git commit -m "feat: add single window probe UI"
```

---

### Task 9: Manual Day 1 Verification

**Files:**
- Verify: `probe/RectoProbe.xcodeproj`
- Verify: `probe/RectoProbe/CaptureSession.swift`
- Verify: `probe/RectoProbe/VisionProcessor.swift`
- Verify: `probe/RectoProbe/DebugOverlayView.swift`

- [ ] **Step 1: Run the probe from Xcode in Debug**

Open `probe/RectoProbe.xcodeproj`, select scheme `RectoProbe`, select destination **My Mac**, and press **Run**.

Expected: one 800x600 window opens. macOS may prompt for camera access. Click **Allow**.

- [ ] **Step 2: Verify the front camera preview**

Sit normally in front of the Mac camera.

Expected: the window shows the live front camera feed. No secondary window, menu bar popover, onboarding, settings, status icon, or persistence prompt appears.

- [ ] **Step 3: Verify DEBUG overlay dots**

Keep shoulders and face in view.

Expected: green dots appear over visible face/upper-body landmarks and move with the body. Dots are drawn over the camera preview, not in a separate panel.

- [ ] **Step 4: Verify raw confidence logging**

Watch the Xcode debug console for lines like:

```text
Vision landmarks: nose=0.91 left_eye=0.88 right_eye=0.86 left_shoulder=0.72 right_shoulder=0.70 neck=0.65
```

Expected: confidence values are between `0.00` and `1.00`; missing landmarks are absent from the line rather than printed as zeroes.

- [ ] **Step 5: Commit after Day 1 verification**

Run from repository root:

```bash
git status --short
git commit --allow-empty -m "test: verify day 1 camera landmarks manually"
```

Expected: commit succeeds and records the manual verification checkpoint. This empty commit is intentional because the verification changes no files.

---

### Task 10: Manual Day 2 Signal Verification

**Files:**
- Verify: `probe/RectoProbe/PoseSignalProcessor.swift`
- Verify: `probe/RectoProbe/ProbeViewModel.swift`
- Verify: `probe/RectoProbe/ContentView.swift`

- [ ] **Step 1: Verify pre-baseline UI state**

Run the app in Debug from Xcode and keep your face and shoulders visible.

Expected: `Drift %` shows `--`; `SIGNAL: HIGH`, `SIGNAL: MED`, or `SIGNAL: LOW` updates based on visible landmarks; **Set Baseline** is disabled only when signal is Low.

- [ ] **Step 2: Verify weak-signal baseline rejection**

Partially cover the camera or move shoulders out of frame until the label reads `SIGNAL: LOW`, then click **Set Baseline** if the button is enabled after signal changes back too quickly.

Expected: no baseline is captured, `Drift %` remains `--`, and the status text reads exactly:

```text
signal too weak, adjust framing
```

- [ ] **Step 3: Verify successful baseline capture**

Sit upright with both shoulders visible until signal is Medium or High, then click **Set Baseline**.

Expected: status text starts with `baseline set (quality `, `Drift %` initially remains `--` until the first post-baseline accepted frame, then switches to a numeric percentage.

- [ ] **Step 4: Verify stillness stays low**

Remain still for 10 seconds after baseline.

Expected: the smoothed drift remains low and stable, targeting below `5.0%` under normal desk framing.

- [ ] **Step 5: Verify slouch and recovery behavior**

Slouch visibly forward for 3 seconds, then return upright.

Expected: drift rises when slouching, targets roughly `20.0%` to `35.0%` for an obvious slouch after Day 3 tuning, and falls toward the baseline after recovery. If the first run is outside that target, do not add UI controls; tune only the local constants in `PoseSignalProcessor.swift` after completing Task 11.

- [ ] **Step 6: Verify dropout holds previous drift**

After a baseline and numeric drift are visible, cover the camera or move shoulders out of frame.

Expected: `SIGNAL: LOW` appears and `Drift %` holds the last numeric value instead of jumping to `0`, `NaN`, or a large spike.

- [ ] **Step 7: Commit after Day 2 verification**

Run from repository root:

```bash
git status --short
git commit --allow-empty -m "test: verify day 2 drift signal manually"
```

Expected: commit succeeds and records the manual verification checkpoint. This empty commit is intentional because the verification changes no files.

---

### Task 11: Perform Scoped Day 3 Tuning Only If Manual Verification Requires It

**Files:**
- Modify only if needed: `probe/RectoProbe/PoseSignalProcessor.swift`

- [ ] **Step 1: If stillness jitter is high, lower the EMA alpha only**

If sitting still for 10 seconds frequently exceeds `8.0%`, change this exact line in `probe/RectoProbe/PoseSignalProcessor.swift`:

```swift
private let smoothingAlpha: Float = 0.15
```

to this exact line:

```swift
private let smoothingAlpha: Float = 0.10
```

Expected: no other files or constants change in this step.

- [ ] **Step 2: If slouch reaction is too slow, raise the EMA alpha only**

If drift takes more than 2 seconds to visibly rise during an obvious slouch and Step 1 was not applied, change this exact line in `probe/RectoProbe/PoseSignalProcessor.swift`:

```swift
private let smoothingAlpha: Float = 0.15
```

to this exact line:

```swift
private let smoothingAlpha: Float = 0.20
```

Expected: no fast-path, warning tiers, controls, settings, or persistence are added.

- [ ] **Step 3: If obvious slouch magnitude is too low or too high, tune drift scale only**

If an obvious slouch does not land near `20.0%` to `35.0%`, change only this exact line in `probe/RectoProbe/PoseSignalProcessor.swift`:

```swift
private let driftScale: Float = 1.0
```

Use one of these exact replacements based on observation:

```swift
private let driftScale: Float = 1.25
```

or:

```swift
private let driftScale: Float = 0.8
```

Expected: the UI remains unchanged and the value stays a local probe constant.

- [ ] **Step 4: Build after any tuning change**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 5: Commit tuning only if a file changed**

Run from repository root:

```bash
git status --short
git add probe/RectoProbe/PoseSignalProcessor.swift
git commit -m "tune: adjust probe drift response"
```

Expected: commit succeeds only if `PoseSignalProcessor.swift` changed. If no tuning was required, skip this commit step.

---

### Task 12: Final Scope and Acceptance Verification

**Files:**
- Verify: `probe/RectoProbe.xcodeproj`
- Verify: `probe/RectoProbe/Info.plist`
- Verify: `probe/RectoProbe/RectoProbe.entitlements`
- Verify: `probe/RectoProbe/*.swift`

- [ ] **Step 1: Run the final build command**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 2: Confirm no automated test target exists**

Run from repository root:

```bash
xcodebuild -list -project probe/RectoProbe.xcodeproj
```

Expected: output lists only target `RectoProbe`; it does not list `RectoProbeTests` or `RectoProbeUITests`.

- [ ] **Step 3: Confirm forbidden scope was not added by filename search**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
forbidden = ['UserDefaults', 'MenuBarExtra', 'NSStatusItem', 'CSV', 'popover', 'settings', 'onboarding', 'notification']
paths = [p for p in Path('probe/RectoProbe').glob('**/*') if p.is_file()]
hits = []
for path in paths:
    text = path.read_text(errors='ignore')
    for word in forbidden:
        if word in text:
            hits.append(f'{path}: {word}')
if hits:
    print('\n'.join(hits))
    raise SystemExit(1)
print('scope scan clean')
PY
```

Expected key output line:

```text
scope scan clean
```

- [ ] **Step 4: Confirm DEBUG overlay is guarded**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
content = Path('probe/RectoProbe/ContentView.swift').read_text()
overlay = Path('probe/RectoProbe/DebugOverlayView.swift').read_text()
assert '#if DEBUG' in content
assert '#if DEBUG' in overlay
print('debug overlay guarded')
PY
```

Expected key output line:

```text
debug overlay guarded
```

- [ ] **Step 5: Perform the final manual success check**

Run the Debug app from Xcode and verify these exact outcomes in one session:

```text
1. One 800x600 camera window opens.
2. Drift shows -- before baseline.
3. Confidence shows SIGNAL: HIGH, SIGNAL: MED, or SIGNAL: LOW.
4. Set Baseline succeeds only when both shoulders and enough landmarks are visible.
5. Sitting still near baseline keeps drift low.
6. Visible slouching increases drift.
7. Straightening lowers drift again.
8. Camera cover or lost shoulders changes confidence to Low and holds the previous drift.
9. DEBUG landmark dots line up with visible body/face landmarks.
10. No menu bar, popover, status icon, onboarding, settings, persistence, logging file, test target, installer, or report feature appears.
```

Expected: all ten outcomes pass.

- [ ] **Step 6: Commit final verification checkpoint**

Run from repository root:

```bash
git status --short
git commit --allow-empty -m "test: verify technical probe acceptance manually"
```

Expected: commit succeeds and records the acceptance checkpoint. This empty commit is intentional because the verification changes no files.

---

## Self-Review Audit

- Spec coverage: covered single-window SwiftUI app, 800x600 preview, front camera AVFoundation capture at `vga640x480`, camera usage description, camera entitlement, 12 Hz frame dropping, off-main Vision processing, `VNDetectHumanBodyPoseRequest`, required joints, shoulder guards, in-memory baseline, baseline rejection text, Drift %, Confidence bands, DEBUG overlay, low-confidence drift hold, outlier rejection, EMA seed/reset, Day 1/2/3 manual checks, and all listed non-goals.
- Red-flag scan: no banned tokens remain, no unspecified test-writing step remains, and no vague file creation step for Swift/plist/entitlements files remains; the Xcode project shell is created by exact Xcode settings because `.xcodeproj` object IDs are generated by Xcode.
- Type/signature consistency: `ConfidenceBand`, `LandmarkSample`, `BaselineProfile`, `ProbeMetrics`, `PoseSignalProcessor.GuardedFrame`, `PoseSignalProcessor.DriftState`, `VisionProcessor.process(sampleBuffer:)`, `CaptureSession.configure(frameHandler:)`, and `ProbeViewModel` properties are named consistently across tasks.
- Scope audit: rejected menu bar, popover, status icon, onboarding, settings, persistence, tests, CSV logging, reports, installer, signing/notarization, warning tiers, notifications, and production MVP files.
