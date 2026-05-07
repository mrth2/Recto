# RECTO Technical Probe Design

This design turns `docs/superpowers/specs/technical-probe.md` into the concrete architecture for the three-day RECTO technical probe. The probe is intentionally separate from the menu bar MVP: it exists only to answer whether on-device Vision can produce a stable, reactive, posture-like drift signal under normal desk conditions.

---

## Goal

Build a single-window macOS SwiftUI probe app that captures the front camera with AVFoundation, extracts upper-body landmarks with `VNDetectHumanBodyPoseRequest`, lets the author capture an in-memory baseline, and displays a live smoothed Drift % plus Confidence label while drawing DEBUG-only landmark dots over the camera preview. The app validates signal credibility within the three-day timebox and does not establish production app architecture beyond the minimum boundaries needed to keep camera capture, Vision inference, signal math, and UI state understandable.

---

## Problem / Goals

The unresolved technical risk for RECTO is whether a normal Mac front camera plus Apple Vision can measure posture drift at a desk well enough to feel believable. Before building any menu bar product, the probe must show that the drift number remains low while sitting still, rises quickly when visibly slouching, falls after recovery, and exposes confidence changes when framing or lighting degrades.

Goals:

- Show a live single-window SwiftUI camera preview sized at 800x600 unless Xcode's default window sizing needs a minor local adjustment.
- Run Vision body-pose inference off the main actor at roughly 12 Hz with frame dropping rather than queueing.
- Extract `nose`, `leftEye`, `rightEye`, `leftShoulder`, `rightShoulder`, and `neck` when available, with per-landmark confidences.
- Require both shoulders for normalization and baseline capture.
- Capture one process-lifetime baseline from the current normalized landmark set via **Set Baseline**.
- Display live smoothed **Drift %** and **Confidence** labels.
- In DEBUG builds only, draw landmark dots over the camera preview for sanity checking.
- Produce behavior that aligns with the day-by-day targets and success criteria in `technical-probe.md`.

---

## Non-Goals

The probe must not expand toward the MVP. The following are explicitly out of scope:

- Menu bar app, `MenuBarExtra`, popover, status icon, dock/menu customization, or ambient screen-edge UI.
- Onboarding, settings, preference panes, calibration wizard, sensor selector, sensor fusion, manual fallback mode, headphone mode, or fallback UX.
- Session tracking, baseline persistence, UserDefaults persistence, local database, analytics, CSV logging, report generation, or any data that survives app termination.
- Code signing, notarization, installer packaging, app distribution, App Store metadata, or production privacy copy.
- Test target, unit tests, UI tests, snapshot tests, fixtures, CI setup, or benchmark harness.
- Threshold tiers, posture coaching, notifications, color-coded warning states, Deep Work mode, Pro features, or any product-facing copy beyond the labels needed for the probe.
- Reusing or creating the eventual `Recto.xcodeproj` MVP target in this repository. The probe lives as a separate Xcode project outside the production app path.

---

## Context

The repository currently contains planning/specification documents and no Swift application code. `docs/superpowers/specs/technical-probe.md` defines the authoritative probe scope and day-by-day plan: Day 1 is camera plus Vision plus landmarks on screen, Day 2 is baseline/drift/confidence/smoothing, and Day 3 is observation plus demo video. `docs/superpowers/specs/RECTO_PRE_MVP_VALIDATION.md` also references a technical probe, but the current approved source for this design is the stricter `technical-probe.md`; where the older validation spec mentions CSV logging or hotkeys, this design intentionally follows the newer strict scope and excludes those additions.

The future MVP architecture outline describes menu bar UI, persistence, state machines, tests, and production modules. Those concepts are not pulled into this probe except for the useful separation of concerns between sensing, Vision inference, signal processing, and UI presentation. The probe is disposable if the signal fails.

---

## Proposed Architecture

Use a small single-target macOS SwiftUI project with four boundaries: capture, Vision processing, signal math, and UI view model. Capture and Vision run away from the main actor; the signal processor is deterministic and non-UI; the view model owns display state, the latest baseline summary, raw landmarks for the overlay, and the user's baseline action.

### Project Shape

The probe project will be created as a macOS SwiftUI app target with camera permission metadata:

- `NSCameraUsageDescription` in `Info.plist`.
- `com.apple.security.device.camera` entitlement.
- One app entry point that opens one SwiftUI window.
- No secondary windows, menus, agents, login items, or background services.

### Components

| Component | Actor / Threading | Responsibility | Rationale |
|---|---|---|---|
| `CaptureSession` | Actor owning AVFoundation setup; delegate bridge may call into actor tasks | Configure front camera at `vga640x480`, start/stop capture, throttle frames to about 12 Hz, and drop frames while Vision is busy | Keeps camera lifecycle and frame backpressure separate from UI |
| `VisionProcessor` | Actor | Run `VNDetectHumanBodyPoseRequest` for accepted frames, extract recognized points and confidences, and return raw landmarks | Keeps Vision latency and request state off the main actor |
| `PoseSignalProcessor` | Stateless pure helper type called from the Vision-processing task before publishing to the main actor | Apply frame guards, shoulder normalization, baseline validation, drift calculation, confidence bands, outlier rejection, and EMA smoothing inputs | Keeps the probe math explicit and easy to tune during Day 3 without moving Vision work onto the UI thread |
| `ProbeViewModel` | `@MainActor` observable view model | Store current baseline, smoothed drift, confidence, raw landmarks for overlay, status message, and Set Baseline action | Gives SwiftUI a single source of truth without making UI perform Vision work |
| `CameraPreviewView` | AppKit/SwiftUI bridge | Display the live `AVCaptureVideoPreviewLayer` inside the SwiftUI window | AVFoundation preview is the simplest reliable camera preview on macOS |
| `DebugOverlayView` | SwiftUI view compiled only in DEBUG | Draw landmark dots converted from Vision normalized coordinates to preview coordinates | Supports Day 1 sanity checks without shipping/debug feature creep |

### Structural Decisions

- Body-pose detection is primary. `VNDetectFaceLandmarks` plus an estimated shoulder proxy is not part of the default design and is only considered if Day 3 tuning proves body pose unusable at desk distance; adding it would be a probe retune decision, not part of the initial implementation.
- The baseline is in memory only and is overwritten whenever **Set Baseline** succeeds.
- Drift is unavailable until a valid baseline exists. The UI renders Drift as `--` before baseline because it avoids implying measurement has started.
- Low-confidence frames do not update drift. The previous smoothed drift is held to avoid flicker and NaN-style UI states.
- Tuning constants are local probe constants, not settings: shoulder confidence minimum `0.5`, baseline average confidence minimum `0.6`, eligible landmark confidence minimum `0.5`, minimum eligible joints `3`, EMA alpha initial value `0.15`, and outlier threshold `40` drift percentage points.

---

## Data Flow

1. `CaptureSession` configures the front `AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)` and sends frames from `AVCaptureVideoDataOutput`.
2. The sample-buffer delegate checks the 12 Hz minimum interval and whether Vision work is already in progress. If either guard fails, the frame is dropped.
3. Accepted `CMSampleBuffer`s are handed to `VisionProcessor`.
4. `VisionProcessor` runs `VNDetectHumanBodyPoseRequest` through `VNImageRequestHandler` using front-camera orientation and extracts recognized points with confidence values.
5. Raw landmarks are published to the main actor for DEBUG overlay drawing.
6. `PoseSignalProcessor` applies frame guards:
   - both shoulders must exist with confidence `>= 0.5`;
   - inter-shoulder distance must be at least `0.05` in Vision normalized coordinates;
   - downstream non-shoulder landmarks are included only when their own confidence is `> 0.5`.
7. Passing frames are normalized using the shoulder midpoint and shoulder distance: `normalized = (landmark - shoulderMidpoint) / shoulderDistance`.
8. If no baseline exists, normalized landmarks update readiness/confidence only; drift remains unavailable.
9. If **Set Baseline** is clicked, the current guarded normalized landmarks are captured if average confidence is at least `0.6`; otherwise the baseline is rejected with a brief weak-signal status message.
10. After baseline capture, each guarded frame computes drift across eligible joints that exist in both current and baseline sets with confidence above threshold.
11. If fewer than three eligible joints remain, the frame is treated as Low confidence for drift purposes and the previous smoothed drift is held.
12. Raw drift is scaled as `mean(distance(current[joint], baseline[joint])) * driftScale * 100`; `driftScale` starts at `1.0` and may be tuned on Day 3 only to make obvious slouching read roughly 20-35%.
13. Outlier rejection discards any non-seed raw drift more than `40` points away from the current smoothed drift.
14. EMA smoothing seeds from the first accepted raw drift after baseline, then applies `smoothed = alpha * raw + (1 - alpha) * previous`.
15. `ProbeViewModel` updates Drift %, Confidence, and overlay landmarks on the main actor.

---

## State Model

The state model is deliberately smaller than the future MVP state machine.

```swift
enum ConfidenceBand: String {
    case high
    case medium
    case low
}

struct LandmarkSample {
    let joint: VNHumanBodyPoseObservation.JointName
    let point: CGPoint
    let confidence: Float
}

struct NormalizedLandmark {
    let point: CGPoint
    let confidence: Float
}

struct BaselineLandmark {
    let point: CGPoint
    let confidence: Float
}

struct BaselineProfile {
    let capturedAt: Date
    let landmarks: [VNHumanBodyPoseObservation.JointName: BaselineLandmark]
    let quality: Float
}

struct ProbeMetrics {
    let smoothedDrift: Float?
    let confidence: ConfidenceBand
    let rawLandmarks: [LandmarkSample]
    let statusMessage: String?
}
```

`ProbeViewModel` exposes these UI-facing properties:

- `smoothedDrift: Float?` — `nil` before baseline; formatted as `--`.
- `confidence: ConfidenceBand` — starts as `.low` and reflects the latest usable signal.
- `hasBaseline: Bool` — true after a baseline capture succeeds.
- `baselineQuality: Float` — displayed only if useful for debugging or kept internal; it is not a required UI label.
- `rawLandmarks: [LandmarkSample]` — maintained for DEBUG overlay and harmless in Release if the overlay is not compiled.
- `statusMessage: String?` — short process-lifetime message such as `signal too weak, adjust framing` after failed baseline capture.
- `canSetBaseline: Bool` — true only when the latest frame passes shoulder guards and confidence is not Low.

Confidence bands are computed from the average confidence of landmarks eligible for drift or baseline work:

- High: average confidence `>= 0.75`.
- Medium: average confidence `>= 0.5` and `< 0.75`.
- Low: average confidence `< 0.5`, failed shoulder guards, fewer than three eligible comparison joints, or no body-pose observation.

---

## Error Handling

Error handling is visible enough for the author to diagnose the probe, but not productized.

- Camera permission denied or unavailable: show a single-window error message explaining that camera access is required for the probe. Do not build a permission recovery flow or settings deep link.
- Front camera missing: show `Front camera unavailable` in the same window and leave capture stopped.
- Capture session configuration failure: show `Camera setup failed` and print the detailed error to the console.
- Vision request failure: drop that frame, set confidence Low if failures continue, and print the error in DEBUG builds. Do not crash the app for transient Vision failures.
- Missing shoulders, low shoulder confidence, or too-small shoulder distance: drop the frame, set confidence Low, hold last drift, and keep waiting for a better frame.
- Baseline requested during weak signal: reject the baseline, keep `hasBaseline == false`, and show `signal too weak, adjust framing` briefly.
- Drift comparison with fewer than three eligible joints: hold last smoothed drift, set confidence Low, and do not emit a new raw drift value.
- Outlier frame: discard the raw drift sample and hold the previous smoothed drift without changing baseline.

All errors remain process-local. No logs, telemetry, reports, persistence, retry UI, or recovery wizard are added.

---

## Files To Change

The repository receives only this design document during the spec-writing step:

- New: `docs/superpowers/specs/2026-05-07-technical-probe-design.md`

The implementation plan creates a separate probe Xcode project and keeps the file list minimal. Expected implementation files are:

- New: `probe/RectoProbe.xcodeproj`
- New: `probe/RectoProbe/RectoProbeApp.swift`
- New: `probe/RectoProbe/ContentView.swift`
- New: `probe/RectoProbe/ProbeViewModel.swift`
- New: `probe/RectoProbe/CaptureSession.swift`
- New: `probe/RectoProbe/VisionProcessor.swift`
- New: `probe/RectoProbe/PoseSignalProcessor.swift`
- New: `probe/RectoProbe/CameraPreviewView.swift`
- New: `probe/RectoProbe/DebugOverlayView.swift`
- Modified/New: `probe/RectoProbe/Info.plist`
- Modified/New: `probe/RectoProbe/RectoProbe.entitlements`

No test target, persistence files, MVP app files, or validation-report files are part of the initial probe build.

---

## Testing Strategy

There are no automated tests for this probe. Correctness is verified manually through the day-by-day checks in `technical-probe.md`.

Day 1 verification:

- Camera preview appears in a single window.
- DEBUG overlay dots line up with visible body/face landmarks.
- Raw per-landmark confidences print sensibly in the console as values from `0.0` to `1.0`.

Day 2 verification:

- **Set Baseline** succeeds only when shoulders and enough landmarks are visible with adequate confidence.
- Drift remains unavailable before baseline and updates after baseline.
- Sitting still near baseline keeps drift low.
- Visible slouching increases drift.
- Confidence changes between High, Medium, and Low in response to signal quality.
- Low-confidence and insufficient-landmark frames hold the previous drift instead of producing jumps or invalid values.

Day 3 verification:

- Run the three observation sessions from the probe spec: morning natural light, overhead artificial light, and backlit/screen-only.
- Score the four probe questions from `technical-probe.md`: stillness under 5%, reaction within about one second, confidence degradation/recovery, and whether the reading feels obviously posture-like.
- Record the 60-90 second demo video only if the signal passes: baseline set, still drift low, slouch drift rises to roughly 20-35% within 1-2 seconds, recovery returns near baseline within 2-3 seconds, and the camera-cover confidence drop check from the probe spec behaves as expected when included in the recording.

---

## Acceptance Criteria

The implementation is acceptable for the probe when all of the following are true:

- The app is a single-window macOS SwiftUI app and does not include any menu bar, popover, status icon, onboarding, settings, persistence, installer, or tests.
- The camera preview uses the front camera through AVFoundation at approximately 640x480.
- Vision body-pose inference runs off the main actor and does not process every 30 fps camera frame; it samples around 12 Hz and drops frames rather than queueing.
- `VNDetectHumanBodyPoseRequest` is the primary detector.
- The app extracts and displays DEBUG-only landmark dots for the relevant landmarks.
- **Set Baseline** captures only a guarded, shoulder-normalized landmark set with sufficient average confidence.
- Drift uses shoulder-midpoint translation normalization and shoulder-distance scale normalization.
- Drift compares only eligible landmarks present in both the baseline and current frame, requiring at least three eligible joints.
- Confidence labels are High, Medium, or Low using the agreed confidence bands.
- EMA smoothing is seeded from the first post-baseline drift sample and resets on each new baseline.
- Low-confidence, missing-shoulder, insufficient-joint, and outlier frames do not update drift.
- The Day 3 success decision can be made using the criteria in `technical-probe.md` without adding new features.

---

## Risks And Mitigations

- **Risk: Vision body pose may be noisy or incomplete at desk distance.** Mitigation: prioritize shoulders plus face-anchor landmarks, require shoulder guards before normalization, drop weak frames, and only consider face-landmark fallback after the primary body-pose path has been tested and found unusable.
- **Risk: Drift may jitter while sitting still.** Mitigation: use shoulder-based normalization, reject near-zero shoulder width, require at least three eligible joints, apply EMA smoothing seeded from the first accepted sample, and discard large outliers.
- **Risk: Smoothing may make slouch/recovery feel laggy.** Mitigation: start with alpha `0.15`, then tune only within the Day 3 checklist by lowering alpha for jitter or raising alpha for responsiveness; do not add UI controls or settings.
- **Risk: Probe scope could drift into MVP architecture.** Mitigation: keep one window, no persistence, no tests, no menu bar integration, no product settings, no session logging, and treat all implementation files as disposable probe code.

---

## Decision Summary

- Build exactly one single-window macOS SwiftUI probe app.
- Use AVFoundation front-camera capture at `vga640x480` with camera usage description and camera entitlement.
- Use `VNDetectHumanBodyPoseRequest` as the primary and only initial detector.
- Run capture coordination and Vision processing off the main actor.
- Drop frames instead of queueing and target roughly 12 Hz inference.
- Normalize landmarks by shoulder midpoint and inter-shoulder distance.
- Require both shoulders with confidence `>= 0.5` and shoulder distance `>= 0.05` before normalization.
- Store baseline in memory only; overwrite on each successful **Set Baseline**.
- Reject baseline capture when average confidence is below `0.6`.
- Compute drift from the mean normalized distance across at least three eligible landmarks.
- Hold the previous drift on Low confidence, missing shoulders, too few eligible joints, Vision failure, or outlier frames.
- Display Drift % and Confidence only; no warning tiers, coaching, or ambient feedback.
- Draw landmark overlay only under `#if DEBUG`.
- Do not add persistence, logging, tests, menu bar UI, settings, onboarding, signing, notarization, installer, or MVP features.
- Align Day 1 with camera/Vision/landmark overlay, Day 2 with baseline/drift/confidence/smoothing, and Day 3 with observation sessions plus demo-video decision.
