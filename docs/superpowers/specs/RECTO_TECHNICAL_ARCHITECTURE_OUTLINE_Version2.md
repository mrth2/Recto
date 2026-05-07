# RECTO — Technical Architecture Outline (MVP)

Vision/Core ML is the **only** sensor in MVP. No motion provider, no sensor fusion, no manual mode. The pipeline, drift math, smoothing, and confidence model carry forward from the validation probe at `probe/`. This doc locks data contracts, module boundaries, actor topology, persistence layout, and the testing strategy.

---

## 1) Architecture Goals

- Reliable posture-drift estimation using Apple Vision (on-device Core ML).
- Privacy-first: no frame persistence in shipped builds, local processing only.
- Deterministic state machine for UI behavior with explicit confidence handling and hysteresis.
- Modules small enough to test in isolation; deterministic math against synthetic landmark fixtures.
- Performance budget: ≤5% sustained CPU on M1 base, ≤150 MB RSS.

---

## 2) High-Level System (logical layers)

1. **App Shell** — `@main`, MenuBarExtra entry, AppKit bridges, lifecycle.
2. **UI** — popover, onboarding, calibration, settings, permission recovery.
3. **Sensing** — AVFoundation capture + Vision inference.
4. **Pipeline** — landmark normalization, drift computation, smoothing, confidence scoring.
5. **State** — monitoring state machine, threshold + hysteresis engine.
6. **Persistence** — baseline JSON, settings (UserDefaults).
7. **Debug** — CSV logger (dev-flag only, **not** compiled into Release).

Cross-layer rule: UI consumes `MonitoringSnapshot` only. UI never reads from Sensing or Pipeline directly.

---

## 3) Module / File Layout

Single Xcode project at repo root: `Recto.xcodeproj`. App target `Recto`. Tests target `RectoTests`.

```
Recto/
  App/
    RectoApp.swift                  # @main, MenuBarExtra
    AppDelegate.swift               # AppKit bridge: popover, windows
    Lifecycle.swift                 # foreground/background hooks
    Permissions/
      CameraPermission.swift        # auth status, request, polling
  UI/
    MenuBar/
      MenuBarIconView.swift         # SwiftUI view rendering current state
      MenuBarIconState.swift        # enum: inactive/good/warning/critical/lowConfidence
    Popover/
      PopoverView.swift
      MetricsView.swift
      StatusMeterView.swift
      QuickActionsView.swift
    Onboarding/
      OnboardingWindow.swift
      OnboardingViewModel.swift
    Calibration/
      CalibrationWindow.swift
      CalibrationViewModel.swift
      CameraPreviewView.swift
      LandmarkOverlayView.swift
    Settings/
      SettingsWindow.swift
      SettingsViewModel.swift
    PermissionRecovery/
      PermissionRecoveryWindow.swift
    Theme/
      Theme.swift                   # palette + typography tokens
  Sensing/
    CaptureSession.swift            # actor wrapping AVCaptureSession
    VisionInference.swift           # actor wrapping VNDetectHumanBodyPoseRequest
    LandmarkSet.swift               # data contract
    Frame.swift                     # CVPixelBuffer + timestamp wrapper
  Pipeline/
    PipelineCoordinator.swift       # actor: orchestrates capture -> inference -> calibration
    Normalizer.swift                # landmark-space normalization (pure)
    BaselineProfile.swift
    DriftCalculator.swift           # pure
    ConfidenceScorer.swift          # pure
    Smoother.swift                  # EMA + outlier rejection (pure)
    DriftMetrics.swift
  State/
    MonitoringState.swift           # enum: inactive/calibrating/monitoring/paused/lowConfidence/permissionFailed
    MonitoringStateMachine.swift    # actor
    ThresholdEngine.swift           # tier + hysteresis (pure)
    MonitoringSnapshot.swift        # value type emitted to UI
  Persistence/
    BaselineStore.swift             # JSON read/write to App Support
    SettingsStore.swift             # UserDefaults wrapper
    AppPaths.swift
  Debug/
    CSVLogger.swift                 # #if DEBUG only
    DebugFlags.swift
RectoTests/
  Pipeline/
    DriftCalculatorTests.swift
    ConfidenceScorerTests.swift
    SmootherTests.swift
    NormalizerTests.swift
  State/
    ThresholdEngineTests.swift
    MonitoringStateMachineTests.swift
  Persistence/
    BaselineStoreTests.swift
    SettingsStoreTests.swift
  Snapshots/
    PopoverSnapshotTests.swift
    MenuBarIconSnapshotTests.swift
  Fixtures/
    landmark_fixtures.json          # lifted from validation/probe-sessions/
    LandmarkFixtureLoader.swift
```

---

## 4) Data Contracts (Swift sketches)

```swift
struct LandmarkSet: Sendable {
    let timestamp: TimeInterval        // monotonic seconds
    let points: [LandmarkID: Landmark] // VNHumanBodyPose joints we use
    let frameConfidence: Double        // 0…1, Vision-derived
}

struct Landmark: Sendable {
    let position: SIMD2<Double>        // normalized image space
    let confidence: Double             // 0…1
}

enum LandmarkID: String, Sendable, CaseIterable {
    case nose, leftEar, rightEar, leftShoulder, rightShoulder, neck
}

struct BaselineProfile: Codable, Sendable {
    let id: UUID
    let createdAt: Date
    let normalizedLandmarks: [LandmarkID: SIMD2<Double>]
    let captureQuality: Double         // average frameConfidence over capture window
    let referenceShoulderWidth: Double // for scale normalization
}

struct DriftMetrics: Sendable, Equatable {
    let timestamp: TimeInterval
    let driftPercent: Double
    let headAngleDegrees: Double
    let confidence: Confidence
    let tier: DriftTier
}

enum Confidence: String, Sendable { case high, medium, low }
enum DriftTier: String, Sendable { case neutral, subtle, amber, strong }

enum MonitoringState: Sendable, Equatable {
    case inactive                   // no baseline yet, or pre-onboarding
    case calibrating
    case monitoring
    case paused(autoResumeAt: Date?)
    case permissionFailed
}

struct MonitoringSnapshot: Sendable, Equatable {
    let state: MonitoringState
    let metrics: DriftMetrics?      // nil when not monitoring
    let baseline: BaselineSummary?  // lightweight info for UI
    let pauseRemaining: TimeInterval?
}

struct BaselineSummary: Sendable, Equatable {
    let createdAt: Date
    let captureQuality: Double
}
```

UI subscribes to a single `AsyncStream<MonitoringSnapshot>`.

---

## 5) Signal Processing Pipeline

```
CaptureSession (actor)
   ⇣ AsyncStream<Frame>
VisionInference (actor)
   ⇣ AsyncStream<LandmarkSet>
PipelineCoordinator (actor)
   ├── Normalizer.normalize(_:against:)            // pure
   ├── DriftCalculator.drift(_:against:)           // pure
   ├── ConfidenceScorer.score(_:recent:)           // pure
   ├── Smoother.apply(_:to:)                       // pure (EMA + outlier rejection)
   └── ThresholdEngine.tier(for:previous:durations:)// pure (hysteresis)
   ⇣ DriftMetrics
MonitoringStateMachine (actor)
   ⇣ MonitoringSnapshot
UI (MainActor, ≤2 Hz debounce)
```

### Pipeline rules
- Drop frames if backlog > 1 (no queueing).
- Inference runs at 10–15 Hz, 640×480 input.
- Smoothing window ~1 s for confidence, ~500 ms EMA for drift.
- Frame-level confidence gating: a single low-quality frame cannot flip UI tier (see ThresholdEngine).

---

## 6) Actor Topology & Concurrency

| Actor | Responsibility | Owned resources |
|---|---|---|
| `CaptureSession` (actor) | Owns `AVCaptureSession`, vends `AsyncStream<Frame>`. | AVFoundation session. |
| `VisionInference` (actor) | Runs `VNDetectHumanBodyPoseRequest`, vends landmarks. | `VNSequenceRequestHandler`. |
| `PipelineCoordinator` (actor) | Stateful pipeline: holds `BaselineProfile`, recent metrics window, smoother state. | Pure pipeline state. |
| `MonitoringStateMachine` (actor) | Holds `MonitoringState`, emits `MonitoringSnapshot` stream, owns pause timer. | State + timer. |
| `MainActor` UI | Consumes snapshots, debounces to ≤2 Hz, renders. | All views. |

- Backpressure: each stage drops stale work via `Task` cancellation rather than queueing.
- Pause: `MonitoringStateMachine` cancels capture; `CaptureSession.stop()` tears down AVCaptureSession entirely (no idle camera draw).
- Resume: re-instantiate capture; first frame after resume requires Medium+ confidence to leave Inactive icon state.

---

## 7) Confidence Model (deterministic)

```swift
struct ConfidenceScorer {
    static func score(
        landmarkSet: LandmarkSet,
        recentMetrics: [DriftMetrics]   // last N within 1s
    ) -> Confidence
}
```

Inputs and bands:
- **Per-landmark confidence average** (weighted: nose 0.3, ears 0.2, shoulders 0.5).
- **Visibility check** — required landmarks (nose + at least one ear + both shoulders) must have confidence ≥ 0.4. Missing → `.low`.
- **Recent variance** — std-dev of last 1 s of `driftPercent` < 4% required for `.high`.

Bands:
- `.high` if weighted ≥ 0.75 AND visibility passes AND variance OK.
- `.medium` if weighted ≥ 0.5 AND visibility passes.
- `.low` otherwise.

Confidence is itself smoothed: requires 3 consecutive frames to downgrade or upgrade. Prevents flicker.

---

## 8) Drift Math (deterministic, lifted from probe)

```swift
struct DriftCalculator {
    static func drift(
        current: NormalizedLandmarks,
        baseline: BaselineProfile
    ) -> RawDrift
}

struct RawDrift {
    let driftPercent: Double      // 0…100, robust median of per-landmark distances
    let headAngleDegrees: Double  // signed
}
```

Approach:
1. Normalize current landmarks against shoulder width (scale-invariant).
2. Compute per-landmark Euclidean distance from baseline-normalized positions.
3. Weight by per-landmark Vision confidence.
4. Take weighted median, scale to 0–100% via empirical normalization constant `K` (locked per probe analysis; documented inline).
5. Head angle: signed angle between baseline ear-line and current ear-line, projected to image plane.

`K` is calibrated once during probe analysis and frozen. If K needs revisiting, that's a versioned change to `DriftCalculator`.

---

## 9) Threshold Engine + Hysteresis

```swift
struct ThresholdEngine {
    struct Input {
        let smoothedDrift: Double
        let confidence: Confidence
        let previousTier: DriftTier
        let timeInPreviousTier: TimeInterval
    }
    static func tier(_ input: Input, sensitivity: DriftSensitivity) -> DriftTier
}
```

Rules (pure, fully testable):
- Confidence `.low` → return `previousTier` (frozen).
- New tier requires drift to cross next threshold by ≥ **2 percentage points** AND remain there for ≥ **3 s**. Otherwise return previous.
- Sensitivity shifts thresholds:
  - Low: thresholds × 1.2
  - Default: ×1.0
  - High: ×0.8

---

## 10) Persistence

### Baseline
- File: `~/Library/Application Support/Recto/baseline.json`
- Format: `BaselineProfile` JSON-encoded.
- Single profile (latest only). Overwriting on recalibration is intentional.
- Atomic write (write-temp + rename).

### Settings (`SettingsStore` over `UserDefaults`)
- `launchAtLogin: Bool`
- `autoResumeMinutes: Int` (15 / 30 / 60 / 0=never)
- `driftSensitivity: DriftSensitivity` (low / default / high)
- `automaticUpdateChecks: Bool` (Sparkle)

### Explicitly **not** persisted
- Frames, images, video.
- Session metrics.
- Logs (Release build).

---

## 11) Testing Strategy

### Unit (pure modules)
- `DriftCalculatorTests` — synthetic landmark fixtures from probe CSVs (`Fixtures/landmark_fixtures.json`). Cases: stillness, slouch onset, recovery, tilted head, missing landmarks.
- `ConfidenceScorerTests` — variance windows, visibility failures, smoothing hysteresis (3-frame rule).
- `SmootherTests` — EMA convergence, outlier rejection.
- `NormalizerTests` — scale and translation invariance.
- `ThresholdEngineTests` — hysteresis (no flip below 2pp + 3s), confidence-low freezing, sensitivity scaling.

### State machine
- `MonitoringStateMachineTests` — pause/resume timing, permission-failed transition, calibration → monitoring transition.

### Persistence
- `BaselineStoreTests` — round-trip, corrupt-file recovery, atomic write under interrupted process simulation.
- `SettingsStoreTests` — defaults, migration (none in MVP, but harness exists).

### Snapshot
- `PopoverSnapshotTests` — empty, live (each tier), low-confidence, paused, permission-fail.
- `MenuBarIconSnapshotTests` — all five states.

### Out of scope
- XCUITest. Manual smoke test before each release.
- Integration tests against real camera (use synthetic fixtures).

### Synthetic fixture generation
- `validation/probe-sessions/*.csv` is the input. A one-off script (`scripts/build-fixtures.swift`) replays sessions into `landmark_fixtures.json`. Re-run only when probe data changes.

---

## 12) Performance & Adaptive Sampling

- Inference resolution: 640×480 (downscaled at capture).
- Inference rate: 15 Hz target, drop to 10 Hz under thermal pressure (`ProcessInfo.thermalState != .nominal`).
- UI: debounced to ≤2 Hz via `Combine.throttle` or `AsyncStream` chunking.
- Capture session torn down on Pause; not held idle.

Verified via Instruments before release; tracked in DoD.

---

## 13) Distribution & Build

- Direct distribution: notarized `Recto.dmg`.
- Hardened Runtime + camera entitlement.
- **No App Sandbox** in MVP (revisit for V1.5 if MAS targeted).
- Sparkle 2.x with EdDSA-signed appcast at `https://recto.hoatrinh.dev/appcast.xml` (final URL TBD by validation outcome; locked before release).
- CI: GitHub Actions builds, signs, notarizes, uploads DMG. Manual gate to publish appcast.
- Release config strips `Debug/CSVLogger.swift` via `#if DEBUG`. Build audit step verifies no logger symbols in Release binary.

---

## 14) Privacy Audit (release blocker)

Automated check in CI:
- `grep -r "writeFrame\|saveImage\|UIImagePNG\|jpegData" Recto/` returns no matches.
- No `URLSession` calls outside Sparkle update path. Enforced via grep + manual review.
- `Info.plist` declares only `NSCameraUsageDescription`.
- App's outbound network in Release: only `recto.hoatrinh.dev/appcast.xml` and Sparkle's signed download URL.

---

## 15) Edge Cases & Reliability

| Case | Handling |
|---|---|
| Multiple people in frame | Confidence forced to `.low`; calibration shows explicit message. |
| Camera grabbed by another app | Capture failure → state → `.inactive`; popover footer shows "Camera unavailable. Close other camera apps and retry." Retry attempt every 5 s while popover open. |
| Permission revoked at runtime | Polled on foreground + capture failure → `.permissionFailed`, capture torn down. |
| Display sleep / lock | macOS pauses capture; on wake, resume requires fresh Medium+ confidence. |
| External webcam swap | No special handling; user re-baselines if drift readings look off. |
| Thermal throttling | Inference rate reduced (§12). |
| Low light / occlusion | Confidence drops → tier frozen; calibration shows tips. |

---

## 16) Definition of Done (Tech)

- [ ] Vision-based pipeline runs stable on macOS 15+ Apple Silicon.
- [ ] All pure modules covered by unit tests; CI runs them on every PR.
- [ ] Snapshot tests cover every popover and menu bar icon state.
- [ ] `BaselineProfile` round-trips through disk; corrupt file recovers gracefully.
- [ ] Pause/Resume verified to release the camera (LED off).
- [ ] No frame data written to disk in Release (verified by §14 audit).
- [ ] No outbound network in Release except Sparkle.
- [ ] Performance budget met on M1 base (Instruments report attached to release PR).
- [ ] Notarized DMG produced via CI; Sparkle update tested end-to-end against staging appcast.
- [ ] Hardened Runtime + camera entitlement; Gatekeeper-clean install on a fresh user account.
