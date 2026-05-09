# Probe Shell Demotion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers-subagent-driven-development (recommended) or superpowers-executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Introduce a shared UI-neutral signal-core boundary, point the single-window probe at it, and preserve the existing menu bar app as a demoted future shell.

**Architecture:** Add `Recto/SignalCore` as the shared source of truth for signal models, posture math, snapshots, and core commands, then include those files in both the production `Recto` target and the standalone `RectoProbe` target. The probe remains the only actively developed presentation layer in this phase; capture and Vision stay probe-local for now while landmarks are converted into shared core samples. Existing menu bar, popover, settings, calibration, persistence, and state files remain untouched and are verified by diff and regression commands.

**Tech Stack:** Swift, SwiftUI, AVFoundation, Vision, CoreGraphics, XCTest, Xcode project targets, macOS

---

## File Map

- Create: `Recto/SignalCore/SignalModels.swift` — UI-neutral shared snapshot, status, confidence, landmark, normalized landmark, and baseline data contracts consumed by probe now and menu bar shell later.
- Create: `Recto/SignalCore/PoseSignalProcessor.swift` — deterministic shared signal math migrated from `probe/RectoProbe/PoseSignalProcessor.swift` without Vision or SwiftUI dependencies.
- Create: `Recto/SignalCore/SignalCore.swift` — shared async command boundary and `PoseSignalCore` actor that owns current baseline, smoothing state, latest frame, and snapshot emission.
- Create: `RectoTests/SignalCore/SignalCoreTests.swift` — core-boundary tests for weak signal, baseline rejection, baseline success, drift smoothing, and invalid-frame holding.
- Modify: `Recto.xcodeproj/project.pbxproj` — add the new signal core source files to the `Recto` target and the new tests to the `RectoTests` target.
- Modify: `probe/RectoProbe.xcodeproj/project.pbxproj` — add the shared signal core files to the `RectoProbe` target and remove the probe-local `PoseSignalProcessor.swift` from target membership.
- Modify: `probe/RectoProbe/VisionProcessor.swift` — convert Vision joints into `SignalLandmarkSample` values instead of probe-local landmark models.
- Modify: `probe/RectoProbe/DebugOverlayView.swift` — draw shared `SignalLandmarkSample` landmarks.
- Modify: `probe/RectoProbe/ProbeViewModel.swift` — replace the probe-local processing pipeline with the shared `PoseSignalCore` actor while keeping single-window probe behavior.
- Delete: `probe/RectoProbe/PoseSignalProcessor.swift` — remove the duplicate long-term signal implementation after the probe target consumes `Recto/SignalCore/PoseSignalProcessor.swift`.

Do not modify `Recto/App/AppDelegate.swift`, `Recto/App/RectoApp.swift`, `Recto/UI/MenuBar/*`, `Recto/UI/Popover/*`, `Recto/UI/Settings/*`, `Recto/UI/Calibration/*`, `Recto/State/*`, or `Recto/Persistence/*` in this plan.

---

### Task 1: Add Shared Signal Core Models

**Files:**
- Create: `Recto/SignalCore/SignalModels.swift`

- [ ] **Step 1: Create the shared signal core directory**

Run from repository root:

```bash
mkdir -p Recto/SignalCore
```

Expected: command exits with status `0`; `Recto/SignalCore/` exists.

- [ ] **Step 2: Write the shared model file**

Create `Recto/SignalCore/SignalModels.swift` with exactly this content:

```swift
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
```

- [ ] **Step 3: Inspect the model file for forbidden presentation dependencies**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('Recto/SignalCore/SignalModels.swift').read_text()
for forbidden in ['import SwiftUI', 'import AppKit', 'import Vision', 'import AVFoundation']:
    if forbidden in text:
        raise SystemExit(f'forbidden dependency found: {forbidden}')
print('SignalModels.swift is UI-neutral')
PY
```

Expected key output line:

```text
SignalModels.swift is UI-neutral
```

---

### Task 2: Add Shared Signal Processor Tests

**Files:**
- Create: `RectoTests/SignalCore/SignalCoreTests.swift`

- [ ] **Step 1: Create the shared signal core test directory**

Run from repository root:

```bash
mkdir -p RectoTests/SignalCore
```

Expected: command exits with status `0`; `RectoTests/SignalCore/` exists.

- [ ] **Step 2: Write failing tests for the shared core boundary**

Create `RectoTests/SignalCore/SignalCoreTests.swift` with exactly this content:

```swift
import XCTest
@testable import Recto

final class SignalCoreTests: XCTestCase {
    func testGuardAndNormalizeRejectsMissingShoulders() {
        let processor = PoseSignalProcessor()

        let frame = processor.guardAndNormalize([
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.5, y: 0.8), confidence: 0.95)
        ])

        XCTAssertNil(frame)
    }

    func testGuardAndNormalizeCentersByShoulderMidpointAndScalesByShoulderDistance() throws {
        let processor = PoseSignalProcessor()

        let frame = try XCTUnwrap(processor.guardAndNormalize([
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.90),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.85),
            SignalLandmarkSample(id: .leftEye, point: CGPoint(x: 0.35, y: 0.68), confidence: 0.40)
        ]))

        XCTAssertEqual(frame.normalizedLandmarks[.leftShoulder]?.point.x ?? .nan, -0.5, accuracy: 0.0001)
        XCTAssertEqual(frame.normalizedLandmarks[.rightShoulder]?.point.x ?? .nan, 0.5, accuracy: 0.0001)
        XCTAssertEqual(frame.normalizedLandmarks[.nose]?.point.y ?? .nan, 1.0, accuracy: 0.0001)
        XCTAssertNil(frame.normalizedLandmarks[.leftEye])
        XCTAssertEqual(frame.confidenceBand, .high)
    }

    func testMakeBaselineRejectsWeakAverageConfidence() throws {
        let processor = PoseSignalProcessor()

        let frame = try XCTUnwrap(processor.guardAndNormalize([
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.50),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.50),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.55)
        ]))

        XCTAssertNil(processor.makeBaseline(from: frame))
    }

    func testMetricsWithBaselineSeedsSmoothingFromFirstAcceptedRawDrift() throws {
        let processor = PoseSignalProcessor()
        let baselineFrame = try XCTUnwrap(processor.guardAndNormalize(makeStillLandmarks()))
        let baseline = try XCTUnwrap(processor.makeBaseline(from: baselineFrame))
        let currentFrame = try XCTUnwrap(processor.guardAndNormalize(makeSlouchedLandmarks()))
        var driftState = PoseSignalProcessor.DriftState()

        let metrics = processor.metricsWithBaseline(
            rawLandmarks: makeSlouchedLandmarks(),
            guardedFrame: currentFrame,
            baseline: baseline,
            driftState: &driftState
        )

        XCTAssertEqual(metrics.status, .ready)
        XCTAssertEqual(metrics.confidence, .high)
        XCTAssertEqual(metrics.driftPercent ?? .nan, 16.6667, accuracy: 0.001)
    }

    func testMetricsWithBaselineHoldsPreviousDriftOnWeakFrame() throws {
        let processor = PoseSignalProcessor()
        let baselineFrame = try XCTUnwrap(processor.guardAndNormalize(makeStillLandmarks()))
        let baseline = try XCTUnwrap(processor.makeBaseline(from: baselineFrame))
        let currentFrame = try XCTUnwrap(processor.guardAndNormalize(makeSlouchedLandmarks()))
        var driftState = PoseSignalProcessor.DriftState()

        let valid = processor.metricsWithBaseline(
            rawLandmarks: makeSlouchedLandmarks(),
            guardedFrame: currentFrame,
            baseline: baseline,
            driftState: &driftState
        )
        let weak = processor.metricsWithBaseline(
            rawLandmarks: [SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.95)],
            guardedFrame: nil,
            baseline: baseline,
            driftState: &driftState
        )

        XCTAssertEqual(weak.status, .weakSignal)
        XCTAssertEqual(weak.confidence, .low)
        XCTAssertEqual(weak.driftPercent, valid.driftPercent)
    }

    func testPoseSignalCoreBaselineSuccessAndSnapshotShape() async throws {
        let core = PoseSignalCore()

        let preBaseline = await core.process(rawLandmarks: makeStillLandmarks())
        XCTAssertEqual(preBaseline.status, .ready)
        XCTAssertFalse(preBaseline.hasBaseline)
        XCTAssertNil(preBaseline.driftPercent)

        let result = await core.setBaseline()
        guard case .success(let profile) = result else {
            return XCTFail("Expected successful baseline capture")
        }
        XCTAssertGreaterThanOrEqual(profile.quality, 0.6)

        let drift = await core.process(rawLandmarks: makeSlouchedLandmarks())
        XCTAssertEqual(drift.status, .ready)
        XCTAssertTrue(drift.hasBaseline)
        XCTAssertEqual(drift.baselineQuality, profile.quality)
        XCTAssertEqual(drift.driftPercent ?? .nan, 16.6667, accuracy: 0.001)
    }

    func testPoseSignalCoreRejectsBaselineWhenLatestFrameIsWeak() async {
        let core = PoseSignalCore()

        _ = await core.process(rawLandmarks: [
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.5, y: 0.8), confidence: 0.95)
        ])
        let result = await core.setBaseline()

        guard case .rejected(let snapshot) = result else {
            return XCTFail("Expected rejected baseline capture")
        }
        XCTAssertEqual(snapshot.status, .weakSignal)
        XCTAssertEqual(snapshot.message, "signal too weak, adjust framing")
        XCTAssertFalse(snapshot.hasBaseline)
    }

    private func makeStillLandmarks() -> [SignalLandmarkSample] {
        [
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.6), confidence: 0.95),
            SignalLandmarkSample(id: .leftEye, point: CGPoint(x: 0.35, y: 0.68), confidence: 0.95),
            SignalLandmarkSample(id: .rightEye, point: CGPoint(x: 0.45, y: 0.68), confidence: 0.95)
        ]
    }

    private func makeSlouchedLandmarks() -> [SignalLandmarkSample] {
        [
            SignalLandmarkSample(id: .leftShoulder, point: CGPoint(x: 0.2, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .rightShoulder, point: CGPoint(x: 0.6, y: 0.2), confidence: 0.95),
            SignalLandmarkSample(id: .nose, point: CGPoint(x: 0.4, y: 0.68), confidence: 0.95),
            SignalLandmarkSample(id: .leftEye, point: CGPoint(x: 0.35, y: 0.76), confidence: 0.95),
            SignalLandmarkSample(id: .rightEye, point: CGPoint(x: 0.45, y: 0.76), confidence: 0.95)
        ]
    }
}
```

- [ ] **Step 3: Run the new tests to confirm they do not compile yet**

Run from repository root:

```bash
xcodebuild test -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS' -only-testing:RectoTests/SignalCoreTests
```

Expected: command fails because `PoseSignalProcessor`, `PoseSignalCore`, and related shared core types have not been added to the Xcode target yet. Acceptable key output contains one of these strings:

```text
Cannot find 'PoseSignalProcessor' in scope
Cannot find 'PoseSignalCore' in scope
** TEST FAILED **
```

---

### Task 3: Add Shared Signal Processor Implementation

**Files:**
- Create: `Recto/SignalCore/PoseSignalProcessor.swift`

- [ ] **Step 1: Write the shared signal processor**

Create `Recto/SignalCore/PoseSignalProcessor.swift` with exactly this content:

```swift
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

        var normalized: [SignalLandmarkID: SignalNormalizedLandmark] = [:]
        for sample in rawLandmarks {
            let isShoulder = sample.id == .leftShoulder || sample.id == .rightShoulder
            guard isShoulder || sample.confidence > eligibleLandmarkConfidenceMinimum else { continue }
            normalized[sample.id] = SignalNormalizedLandmark(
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
}
```

- [ ] **Step 2: Inspect the processor for forbidden presentation dependencies**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('Recto/SignalCore/PoseSignalProcessor.swift').read_text()
for forbidden in ['import SwiftUI', 'import AppKit', 'import Vision', 'import AVFoundation']:
    if forbidden in text:
        raise SystemExit(f'forbidden dependency found: {forbidden}')
print('PoseSignalProcessor.swift is UI-neutral')
PY
```

Expected key output line:

```text
PoseSignalProcessor.swift is UI-neutral
```

---

### Task 4: Add Shared Signal Core Command Boundary

**Files:**
- Create: `Recto/SignalCore/SignalCore.swift`

- [ ] **Step 1: Write the shared core protocol and actor**

Create `Recto/SignalCore/SignalCore.swift` with exactly this content:

```swift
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
```

- [ ] **Step 2: Inspect the command boundary for forbidden presentation dependencies**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('Recto/SignalCore/SignalCore.swift').read_text()
for forbidden in ['import SwiftUI', 'import AppKit', 'import Vision', 'import AVFoundation']:
    if forbidden in text:
        raise SystemExit(f'forbidden dependency found: {forbidden}')
print('SignalCore.swift is UI-neutral')
PY
```

Expected key output line:

```text
SignalCore.swift is UI-neutral
```

---

### Task 5: Add Shared Core Files to the Recto App and Test Targets

**Files:**
- Modify: `Recto.xcodeproj/project.pbxproj`

- [ ] **Step 1: Update `Recto.xcodeproj` target membership with a deterministic script**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path

path = Path('Recto.xcodeproj/project.pbxproj')
text = path.read_text()

if 'SignalModels.swift in Sources' not in text:
    text = text.replace(
        '/* Begin PBXBuildFile section */\n',
        '/* Begin PBXBuildFile section */\n'
        '\t\tABCDEF000000000000000101 /* SignalModels.swift in Sources */ = {isa = PBXBuildFile; fileRef = ABCDEF000000000000000001 /* SignalModels.swift */; };\n'
        '\t\tABCDEF000000000000000102 /* PoseSignalProcessor.swift in Sources */ = {isa = PBXBuildFile; fileRef = ABCDEF000000000000000002 /* PoseSignalProcessor.swift */; };\n'
        '\t\tABCDEF000000000000000103 /* SignalCore.swift in Sources */ = {isa = PBXBuildFile; fileRef = ABCDEF000000000000000003 /* SignalCore.swift */; };\n'
        '\t\tABCDEF000000000000000104 /* SignalCoreTests.swift in Sources */ = {isa = PBXBuildFile; fileRef = ABCDEF000000000000000004 /* SignalCoreTests.swift */; };\n'
    )

if 'ABCDEF000000000000000001 /* SignalModels.swift */' not in text:
    text = text.replace(
        '/* Begin PBXFileReference section */\n',
        '/* Begin PBXFileReference section */\n'
        '\t\tABCDEF000000000000000001 /* SignalModels.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SignalModels.swift; sourceTree = "<group>"; };\n'
        '\t\tABCDEF000000000000000002 /* PoseSignalProcessor.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PoseSignalProcessor.swift; sourceTree = "<group>"; };\n'
        '\t\tABCDEF000000000000000003 /* SignalCore.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SignalCore.swift; sourceTree = "<group>"; };\n'
        '\t\tABCDEF000000000000000004 /* SignalCoreTests.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SignalCoreTests.swift; sourceTree = "<group>"; };\n'
    )

if 'ABCDEF000000000000000010 /* SignalCore */' not in text:
    insertion = '''\t\tABCDEF000000000000000010 /* SignalCore */ = {
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\tABCDEF000000000000000003 /* SignalCore.swift */,
\t\t\t\tABCDEF000000000000000001 /* SignalModels.swift */,
\t\t\t\tABCDEF000000000000000002 /* PoseSignalProcessor.swift */,
\t\t\t);
\t\t\tpath = SignalCore;
\t\t\tsourceTree = "<group>";
\t\t};
\t\tABCDEF000000000000000011 /* SignalCore */ = {
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\tABCDEF000000000000000004 /* SignalCoreTests.swift */,
\t\t\t);
\t\t\tpath = SignalCore;
\t\t\tsourceTree = "<group>";
\t\t};
'''
    text = text.replace('/* End PBXGroup section */\n', insertion + '/* End PBXGroup section */\n')

if 'ABCDEF000000000000000010 /* SignalCore */,' not in text:
    text = text.replace(
        '\t\t\t\tC6E84964582890C331870E12 /* Info.plist */,\n',
        '\t\t\t\tC6E84964582890C331870E12 /* Info.plist */,\n\t\t\t\tABCDEF000000000000000010 /* SignalCore */,\n'
    )

if 'ABCDEF000000000000000011 /* SignalCore */,' not in text:
    text = text.replace(
        '\t\t\t\tADF77D9517D96D173BD6EF8C /* AppBootstrapTests.swift */,\n',
        '\t\t\t\tADF77D9517D96D173BD6EF8C /* AppBootstrapTests.swift */,\n\t\t\t\tABCDEF000000000000000011 /* SignalCore */,\n'
    )

if 'ABCDEF000000000000000104 /* SignalCoreTests.swift in Sources */' not in text.split('03E8ADBDF6DD44A095FAC27C /* Sources */ = {', 1)[1].split(');', 1)[0]:
    text = text.replace(
        '\t\t\t\tAC071FC0AF024D8DF07E1585 /* AppBootstrapTests.swift in Sources */,\n',
        '\t\t\t\tAC071FC0AF024D8DF07E1585 /* AppBootstrapTests.swift in Sources */,\n\t\t\t\tABCDEF000000000000000104 /* SignalCoreTests.swift in Sources */,\n'
    )

if 'ABCDEF000000000000000101 /* SignalModels.swift in Sources */' not in text.split('3EB85C5FD9D3BE084D223EF6 /* Sources */ = {', 1)[1].split(');', 1)[0]:
    text = text.replace(
        '\t\t\t\tA1B2C3D4E5F60718293A4B61 /* AppPaths.swift in Sources */,\n',
        '\t\t\t\tA1B2C3D4E5F60718293A4B61 /* AppPaths.swift in Sources */,\n'
        '\t\t\t\tABCDEF000000000000000103 /* SignalCore.swift in Sources */,\n'
        '\t\t\t\tABCDEF000000000000000101 /* SignalModels.swift in Sources */,\n'
        '\t\t\t\tABCDEF000000000000000102 /* PoseSignalProcessor.swift in Sources */,\n'
    )

path.write_text(text)
print('Recto.xcodeproj signal core memberships updated')
PY
```

Expected key output line:

```text
Recto.xcodeproj signal core memberships updated
```

- [ ] **Step 2: Run the shared core tests**

Run from repository root:

```bash
xcodebuild test -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS' -only-testing:RectoTests/SignalCoreTests
```

Expected key output line:

```text
** TEST SUCCEEDED **
```

- [ ] **Step 3: Build the production shell target after adding shared core files**

Run from repository root:

```bash
xcodebuild build -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

---

### Task 6: Add Shared Core Files to the Probe Target and Remove Probe-Local Signal Math

**Files:**
- Modify: `probe/RectoProbe.xcodeproj/project.pbxproj`
- Delete: `probe/RectoProbe/PoseSignalProcessor.swift`

- [ ] **Step 1: Update `RectoProbe.xcodeproj` target membership with a deterministic script**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path

path = Path('probe/RectoProbe.xcodeproj/project.pbxproj')
text = path.read_text()

text = text.replace('\t\tA1000013 /* PoseSignalProcessor.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2000013 /* PoseSignalProcessor.swift */; };\n', '')
text = text.replace('\t\tA2000013 /* PoseSignalProcessor.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PoseSignalProcessor.swift; sourceTree = "<group>"; };\n', '')
text = text.replace('\t\t\t\tA2000013 /* PoseSignalProcessor.swift */,\n', '')
text = text.replace('\t\t\t\tA1000013 /* PoseSignalProcessor.swift in Sources */,\n', '')

if 'SharedSignalModels.swift in Sources' not in text:
    text = text.replace(
        '/* Begin PBXBuildFile section */\n',
        '/* Begin PBXBuildFile section */\n'
        '\t\tB1000101 /* SharedSignalModels.swift in Sources */ = {isa = PBXBuildFile; fileRef = B2000101 /* SharedSignalModels.swift */; };\n'
        '\t\tB1000102 /* SharedPoseSignalProcessor.swift in Sources */ = {isa = PBXBuildFile; fileRef = B2000102 /* SharedPoseSignalProcessor.swift */; };\n'
        '\t\tB1000103 /* SharedSignalCore.swift in Sources */ = {isa = PBXBuildFile; fileRef = B2000103 /* SharedSignalCore.swift */; };\n'
    )

if 'B2000101 /* SharedSignalModels.swift */' not in text:
    text = text.replace(
        '/* Begin PBXFileReference section */\n',
        '/* Begin PBXFileReference section */\n'
        '\t\tB2000101 /* SharedSignalModels.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ../Recto/SignalCore/SignalModels.swift; sourceTree = SOURCE_ROOT; };\n'
        '\t\tB2000102 /* SharedPoseSignalProcessor.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ../Recto/SignalCore/PoseSignalProcessor.swift; sourceTree = SOURCE_ROOT; };\n'
        '\t\tB2000103 /* SharedSignalCore.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ../Recto/SignalCore/SignalCore.swift; sourceTree = SOURCE_ROOT; };\n'
    )

if 'B4000100 /* SharedSignalCore */' not in text:
    insertion = '''\t\tB4000100 /* SharedSignalCore */ = {
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\tB2000103 /* SharedSignalCore.swift */,
\t\t\t\tB2000101 /* SharedSignalModels.swift */,
\t\t\t\tB2000102 /* SharedPoseSignalProcessor.swift */,
\t\t\t);
\t\t\tname = SharedSignalCore;
\t\t\tsourceTree = "<group>";
\t\t};
'''
    text = text.replace('/* End PBXGroup section */\n', insertion + '/* End PBXGroup section */\n')

if 'B4000100 /* SharedSignalCore */,' not in text:
    text = text.replace(
        '\t\t\t\tA4000000 /* RectoProbe */,\n',
        '\t\t\t\tA4000000 /* RectoProbe */,\n\t\t\t\tB4000100 /* SharedSignalCore */,\n'
    )

sources_section = text.split('A3000000 /* Sources */ = {', 1)[1].split(');', 1)[0]
if 'B1000101 /* SharedSignalModels.swift in Sources */' not in sources_section:
    text = text.replace(
        '\t\t\t\tA1000001 /* RectoProbeApp.swift in Sources */,\n',
        '\t\t\t\tA1000001 /* RectoProbeApp.swift in Sources */,\n'
        '\t\t\t\tB1000103 /* SharedSignalCore.swift in Sources */,\n'
        '\t\t\t\tB1000101 /* SharedSignalModels.swift in Sources */,\n'
        '\t\t\t\tB1000102 /* SharedPoseSignalProcessor.swift in Sources */,\n'
    )

path.write_text(text)
print('RectoProbe.xcodeproj now consumes shared signal core files')
PY
```

Expected key output line:

```text
RectoProbe.xcodeproj now consumes shared signal core files
```

- [ ] **Step 2: Delete the probe-local signal processor file**

Run from repository root:

```bash
rm probe/RectoProbe/PoseSignalProcessor.swift
```

Expected: command exits with status `0`; `probe/RectoProbe/PoseSignalProcessor.swift` no longer exists.

- [ ] **Step 3: Verify there is no probe-local duplicate signal processor source**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
if Path('probe/RectoProbe/PoseSignalProcessor.swift').exists():
    raise SystemExit('probe-local PoseSignalProcessor.swift still exists')
pbx = Path('probe/RectoProbe.xcodeproj/project.pbxproj').read_text()
if 'A1000013 /* PoseSignalProcessor.swift in Sources */' in pbx:
    raise SystemExit('probe-local PoseSignalProcessor.swift still in target sources')
print('Probe-local signal processor removed from target')
PY
```

Expected key output line:

```text
Probe-local signal processor removed from target
```

---

### Task 7: Point Vision Output at Shared Signal Core Samples

**Files:**
- Modify: `probe/RectoProbe/VisionProcessor.swift`

- [ ] **Step 1: Replace `VisionProcessor.swift` with shared sample output**

Replace the entire contents of `probe/RectoProbe/VisionProcessor.swift` with exactly this content:

```swift
import AVFoundation
import CoreImage
import Foundation
import Vision

actor VisionProcessor {
    private let joints: [(vision: VNHumanBodyPoseObservation.JointName, signal: SignalLandmarkID)] = [
        (.nose, .nose),
        (.leftEye, .leftEye),
        (.rightEye, .rightEye),
        (.leftShoulder, .leftShoulder),
        (.rightShoulder, .rightShoulder),
        (.neck, .neck)
    ]

    func process(sampleBuffer: CMSampleBuffer) async -> [SignalLandmarkSample] {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .leftMirrored, options: [:])

        do {
            try handler.perform([request])
            guard let observation = request.results?.first else { return [] }
            let recognizedPoints = try observation.recognizedPoints(.all)
            let samples = joints.compactMap { joint -> SignalLandmarkSample? in
                guard let recognizedPoint = recognizedPoints[joint.vision] else { return nil }
                return SignalLandmarkSample(
                    id: joint.signal,
                    point: CGPoint(x: recognizedPoint.location.x, y: recognizedPoint.location.y),
                    confidence: recognizedPoint.confidence
                )
            }

            #if DEBUG
            let summary = samples.map { "\($0.id.rawValue)=\(String(format: "%.2f", $0.confidence))" }.joined(separator: " ")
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

- [ ] **Step 2: Verify `VisionProcessor` no longer returns probe-local landmark types**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('probe/RectoProbe/VisionProcessor.swift').read_text()
if '-> [LandmarkSample]' in text:
    raise SystemExit('VisionProcessor still returns probe-local LandmarkSample')
if 'SignalLandmarkSample' not in text:
    raise SystemExit('VisionProcessor does not produce shared SignalLandmarkSample')
print('VisionProcessor produces shared SignalLandmarkSample values')
PY
```

Expected key output line:

```text
VisionProcessor produces shared SignalLandmarkSample values
```

---

### Task 8: Point Probe Overlay at Shared Debug Landmarks

**Files:**
- Modify: `probe/RectoProbe/DebugOverlayView.swift`

- [ ] **Step 1: Replace `DebugOverlayView.swift` with shared landmark input**

Replace the entire contents of `probe/RectoProbe/DebugOverlayView.swift` with exactly this content:

```swift
#if DEBUG
import SwiftUI

struct DebugOverlayView: View {
    let landmarks: [SignalLandmarkSample]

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

- [ ] **Step 2: Verify the overlay consumes shared landmarks only**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('probe/RectoProbe/DebugOverlayView.swift').read_text()
if 'LandmarkSample' in text and 'SignalLandmarkSample' not in text:
    raise SystemExit('DebugOverlayView still uses probe-local LandmarkSample')
if 'SignalLandmarkSample' not in text:
    raise SystemExit('DebugOverlayView does not use shared SignalLandmarkSample')
print('DebugOverlayView consumes shared debug landmarks')
PY
```

Expected key output line:

```text
DebugOverlayView consumes shared debug landmarks
```

---

### Task 9: Point Probe View Model at the Shared Signal Core

**Files:**
- Modify: `probe/RectoProbe/ProbeViewModel.swift`

- [ ] **Step 1: Replace `ProbeViewModel.swift` with shared core consumption**

Replace the entire contents of `probe/RectoProbe/ProbeViewModel.swift` with exactly this content:

```swift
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

    func start() {
        Task {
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
                        let rawLandmarks = await self.visionProcessor.process(sampleBuffer: sampleBuffer)
                        let snapshot = await self.signalCore.process(rawLandmarks: rawLandmarks)
                        await self.apply(snapshot)
                        finish()
                    }
                }
                previewSession = configuredSession
                await captureSession.start()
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
```

- [ ] **Step 2: Verify the probe view model no longer defines a local processing pipeline**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
text = Path('probe/RectoProbe/ProbeViewModel.swift').read_text()
if 'actor ProbeProcessingPipeline' in text:
    raise SystemExit('ProbeViewModel still defines ProbeProcessingPipeline')
if 'PoseSignalCore' not in text:
    raise SystemExit('ProbeViewModel does not consume PoseSignalCore')
if 'SignalSnapshot' not in text:
    raise SystemExit('ProbeViewModel does not apply SignalSnapshot')
print('ProbeViewModel consumes the shared signal core boundary')
PY
```

Expected key output line:

```text
ProbeViewModel consumes the shared signal core boundary
```

- [ ] **Step 3: Build the probe target**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

---

### Task 10: Verify Probe Scope and Menu Bar Shell Preservation

**Files:**
- Verify only: no additional source file changes

- [ ] **Step 1: Verify the probe project contains no menu bar, popover, settings, onboarding, persistence, signing, or updater references**

Run from repository root:

```bash
python3 - <<'PY'
from pathlib import Path
forbidden = ['NSStatusItem', 'NSPopover', 'MenuBarExtra', 'SettingsWindow', 'OnboardingWindow', 'BaselineStore', 'SettingsStore', 'Sparkle', 'SUUpdater', 'notarization']
paths = list(Path('probe/RectoProbe').glob('*.swift')) + [Path('probe/RectoProbe.xcodeproj/project.pbxproj')]
hits = []
for path in paths:
    text = path.read_text(errors='ignore')
    for token in forbidden:
        if token in text:
            hits.append(f'{path}: {token}')
if hits:
    raise SystemExit('\n'.join(hits))
print('Probe remains single-window and menu-bar-free')
PY
```

Expected key output line:

```text
Probe remains single-window and menu-bar-free
```

- [ ] **Step 2: Verify retained shell files were not modified**

Run from repository root:

```bash
git diff -- Recto/App/AppDelegate.swift Recto/App/RectoApp.swift Recto/UI/MenuBar Recto/UI/Popover Recto/UI/Settings Recto/UI/Calibration Recto/State Recto/Persistence
```

Expected: no output. If there is any diff output, stop and revert those shell changes before continuing.

- [ ] **Step 3: Run the full existing Recto regression suite**

Run from repository root:

```bash
xcodebuild test -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS'
```

Expected key output line:

```text
** TEST SUCCEEDED **
```

- [ ] **Step 4: Run the probe build one final time**

Run from repository root:

```bash
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
```

Expected key output line:

```text
** BUILD SUCCEEDED **
```

- [ ] **Step 5: Manually verify the probe still satisfies the technical-probe behavior**

Run the `RectoProbe` scheme in Xcode. Expected manual observations:

```text
One 800x600 SwiftUI window opens.
The front camera preview is visible after camera permission is granted.
DEBUG landmark dots appear over the camera preview in debug builds.
Before baseline, Drift shows -- and Confidence shows SIGNAL: HIGH, SIGNAL: MED, or SIGNAL: LOW based on live signal quality.
Set Baseline is disabled when Confidence is LOW.
After a valid baseline, Drift shows a numeric percentage.
Sitting still near baseline keeps Drift low.
Visible slouching increases Drift within about 1-2 seconds.
Straightening lowers Drift again.
Covering the camera or moving out of frame drops Confidence to LOW and holds the last Drift value.
No menu bar item, popover, settings window, onboarding, updater UI, persistence prompt, notification, signing flow, installer, or product UX appears.
```

- [ ] **Step 6: Review changed files before handoff**

Run from repository root:

```bash
git diff --stat
```

Expected changed paths are limited to:

```text
Recto.xcodeproj/project.pbxproj
Recto/SignalCore/SignalCore.swift
Recto/SignalCore/SignalModels.swift
Recto/SignalCore/PoseSignalProcessor.swift
RectoTests/SignalCore/SignalCoreTests.swift
probe/RectoProbe.xcodeproj/project.pbxproj
probe/RectoProbe/DebugOverlayView.swift
probe/RectoProbe/ProbeViewModel.swift
probe/RectoProbe/VisionProcessor.swift
probe/RectoProbe/PoseSignalProcessor.swift
```

Expected: `probe/RectoProbe/PoseSignalProcessor.swift` appears as deleted, not modified.

---

## Migration Notes for Later Shell Adapter Work

- The menu bar shell is intentionally not wired to `PoseSignalCore` in this plan. It remains retained future work.
- Later shell adapter work should map `SignalSnapshot` to `MenuBarIconState`, `PopoverView` metrics, calibration actions, and settings affordances without reintroducing menu-specific drift math.
- `MonitoringStateMachine`, `ThresholdEngine`, `BaselineStore`, and `SettingsStore` remain production-shell modules and are not pulled into the probe in this plan.
- Camera and Vision ownership can move behind `SignalCore` later; this plan establishes the shared signal snapshot and command boundary first, then makes the probe the first consumer.

---

## Final Validation Commands

Run these from repository root before considering the plan complete:

```bash
xcodebuild test -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS' -only-testing:RectoTests/SignalCoreTests
xcodebuild test -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS'
xcodebuild build -project probe/RectoProbe.xcodeproj -scheme RectoProbe -destination 'platform=macOS'
git diff -- Recto/App/AppDelegate.swift Recto/App/RectoApp.swift Recto/UI/MenuBar Recto/UI/Popover Recto/UI/Settings Recto/UI/Calibration Recto/State Recto/Persistence
```

Expected success indicators:

```text
** TEST SUCCEEDED **
** TEST SUCCEEDED **
** BUILD SUCCEEDED **
```

Expected for the final retained-shell `git diff` command: no output.
