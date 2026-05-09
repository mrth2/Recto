# RECTO Probe Shell Demotion Design

This spec redirects the current RECTO implementation around the approved product focus: preserve the working menu bar application as a future shell, but make the current phase a single-window technical probe powered by the shared signal core. It supersedes any assumption that the menu bar, popover, settings, calibration, and release surface are the next product milestone.

---

## Goal

RECTO should be mapped into a three-layer shape: a shared signal core that owns camera, Vision, normalization, baseline, drift, confidence, and smoothing behavior; a single-window probe UI that is the primary presentation layer for this phase; and a retained menu bar shell that becomes a later adapter over the same signal core instead of the place where signal credibility is proven. The immediate outcome is a codebase direction, not implementation work: keep the current app's useful menu bar/settings/calibration pieces intact, demote them from product focus, and make future changes serve the probe-first validation path defined by `docs/superpowers/specs/technical-probe.md` and `docs/superpowers/specs/2026-05-07-technical-probe-design.md`.

---

## Context / Current State

The repository already contains two overlapping implementation tracks:

- `Recto/` contains a partial production-style macOS menu bar app. `Recto/App/AppDelegate.swift` creates an accessory app, `NSStatusItem`, popover, settings window fallback, calibration window, permission handling, state machine wiring, temporary baseline persistence behavior, Sparkle updater access, and quick actions. `Recto/UI/Popover`, `Recto/UI/MenuBar`, `Recto/UI/Settings`, `Recto/UI/Calibration`, and related tests represent usable shell work that should not be deleted.
- `Recto/Pipeline`, `Recto/Sensing`, `Recto/State`, and `Recto/Persistence` contain the beginnings of the signal and product core: landmark normalization, drift calculation, smoothing, confidence scoring, monitoring state, threshold tiers, baseline storage, and settings storage. Some of these pieces are production-shaped and some are provisional or too coupled to the menu bar app's current assumptions.
- `probe/RectoProbe` contains a separate single-window probe implementation with `RectoProbeApp`, `ContentView`, `ProbeViewModel`, `CaptureSession`, `VisionProcessor`, `PoseSignalProcessor`, `CameraPreviewView`, and `DebugOverlayView`. This code more closely matches the technical probe scope: camera preview, live landmarks, baseline, drift, confidence, and DEBUG overlay without menu bar UI.
- `docs/superpowers/specs/technical-probe.md` is explicit that the probe is single-window and excludes menu bar, popover, settings, onboarding, persistence beyond process lifetime, signing, notarization, installer work, and production UX.
- `docs/superpowers/specs/2026-05-07-technical-probe-design.md` formalizes the probe architecture, but still describes it as separate from the existing menu bar app. This demotion spec updates the repo-level direction: the probe remains primary, while the menu bar app is retained as a future presentation shell around a shared signal core.

The tension to resolve is not whether to keep or delete the menu bar work. The decision is to keep it, stop letting it drive the next phase, and make the signal core reusable enough that the probe and eventual shell do not fork the posture logic.

---

## Proposed Architecture

Adopt a layered architecture with stable boundaries between signal behavior and presentation. The signal core is the center of the system. Presentation layers read signal state and trigger signal actions; they do not own posture math, camera/Vision policy, confidence gates, or drift smoothing rules.

### Layer 1: Shared Signal Core

The shared core provides the technical truth for posture signal processing. It should eventually consolidate or expose the best pieces from `Recto/Pipeline`, `Recto/Sensing`, and `probe/RectoProbe` behind UI-neutral contracts.

Core responsibilities:

- Camera frame acquisition policy at the design boundary: target frame cadence, frame dropping/backpressure, and lifecycle events.
- Vision inference: extracting raw landmark points and per-landmark confidence from on-device Vision.
- Signal guards: shoulder requirements, minimum confidence thresholds, minimum shoulder width, and invalid-frame handling.
- Normalization: shoulder midpoint translation and shoulder-width scale normalization.
- Baseline behavior: current baseline capture, rejection when signal is too weak, and reset of smoothing state on successful baseline capture.
- Drift and confidence metrics: raw drift, smoothed drift, confidence band, and enough debug landmarks for the probe overlay.
- UI-neutral errors: permission denied, camera unavailable, capture setup failure, weak signal, and Vision dropouts.

The core's output should be a presentation-independent snapshot, conceptually equivalent to:

```text
SignalSnapshot
- driftPercent: optional number, unavailable before baseline
- confidence: high / medium / low
- hasBaseline: boolean
- baselineQuality: optional number
- status: ready / weakSignal / permissionDenied / cameraUnavailable / processing
- debugLandmarks: raw landmark samples for probe/debug presentation
```

This is an interface boundary, not a required implementation type name. The important decision is that both the probe window and later menu bar shell consume the same signal snapshot shape.

### Layer 2: Probe Window Presentation

The probe window is the primary presentation layer for this phase. It should expose the signal visibly and directly so the author can evaluate whether the posture signal is stable, reactive, and believable.

Probe responsibilities:

- Show a single macOS SwiftUI window.
- Show camera preview.
- Show DEBUG landmark overlay.
- Show Drift %, Confidence, baseline state, and short local diagnostic messages.
- Provide a Set Baseline action.
- Avoid product framing, ambient nudges, thresholds, coaching, settings, onboarding, updater UI, or menu bar affordances.

The probe may live under `probe/RectoProbe` during this phase, but it should not maintain an independent long-term copy of signal logic. As migration progresses, its current `PoseSignalProcessor`, `VisionProcessor`, and `CaptureSession` behavior should either become the shared core or be replaced by shared core modules.

### Layer 3: Menu Bar Shell Adapter

The menu bar app is retained as a future shell. It is not deleted, not treated as failed work, and not rebuilt during the probe phase. Its role changes from primary product implementation to an adapter/presentation layer that can later consume the shared signal core.

Shell responsibilities later:

- Own menu bar presence, `NSStatusItem`, popover presentation, accessory activation behavior, settings window, calibration/settings affordances, Sparkle/update access, and future product-facing flows.
- Translate `SignalSnapshot` or equivalent core output into icon state, popover metrics, quick actions, and settings actions.
- Request core actions such as start monitoring, pause/resume, set baseline, and open permission recovery.

Shell non-responsibilities now:

- It does not decide if the Vision signal is credible.
- It does not define drift math or confidence thresholds.
- It does not drive new feature development until the probe phase succeeds.
- It does not force persistence, state machine tiers, onboarding, or release infrastructure into the technical probe.

### Architecture Rationale

This shape preserves sunk implementation value without letting it distort the near-term validation question. The probe needs a transparent single-window UI to answer a technical question quickly. The menu bar shell needs to exist later because it is the intended product surface. A shared signal core prevents those tracks from diverging and gives the eventual menu bar app something validated to present.

---

## Responsibilities

### Shared Signal Core

- Owns signal correctness and signal state transitions that are independent of UI.
- Exposes snapshots/events suitable for any presentation layer.
- Provides commands for start, stop, set baseline, and reset/reconfigure only where needed by the current phase.
- Keeps camera frames and Vision results process-local and privacy-preserving.
- Is testable without menu bar, popover, settings, or SwiftUI view dependencies where possible.

### Probe Window

- Owns probe-only visual debugging and manual validation UX.
- Uses the core as the source of truth for drift, confidence, baseline, and weak-signal state.
- Makes failures obvious enough for technical evaluation, not productized recovery.
- Remains the only presentation layer that receives active development during this phase.

### Menu Bar Shell

- Owns retained production shell code and future product UX.
- Adapts core snapshots into icon/popover/settings/calibration UI when the probe validates the signal.
- Avoids duplicating probe-only signal processors or adding menu-specific posture math.
- Can remain partially disconnected or behind a compile/runtime boundary while the probe is the active milestone.

### Existing State and Persistence

- `MonitoringStateMachine`, `ThresholdEngine`, `BaselineStore`, and `SettingsStore` remain useful future-shell/product modules.
- They are not required to participate in the probe unless doing so directly helps reuse the signal core without expanding scope.
- Production persistence remains out of the probe phase; baseline may remain process-lifetime for probe validation.

---

## Design-Level File / Module Map

This map describes intended ownership and migration direction. It is not an implementation checklist.

| Area | Current Files | Direction |
|---|---|---|
| Probe app | `probe/RectoProbe/RectoProbeApp.swift`, `probe/RectoProbe/ContentView.swift`, `probe/RectoProbe/ProbeViewModel.swift` | Keep as primary phase UI; make it consume shared core boundaries rather than owning duplicate long-term signal logic. |
| Probe sensing/signal | `probe/RectoProbe/CaptureSession.swift`, `probe/RectoProbe/VisionProcessor.swift`, `probe/RectoProbe/PoseSignalProcessor.swift` | Treat as candidate source material for the shared signal core because it matches the technical probe spec closely. |
| Probe presentation helpers | `probe/RectoProbe/CameraPreviewView.swift`, `probe/RectoProbe/DebugOverlayView.swift` | Keep probe-specific; overlay remains DEBUG/probe presentation and should not become menu bar product UI. |
| Existing signal modules | `Recto/Pipeline/Normalizer.swift`, `Recto/Pipeline/DriftCalculator.swift`, `Recto/Pipeline/Smoother.swift`, `Recto/Pipeline/ConfidenceScorer.swift`, `Recto/Pipeline/PipelineCoordinator.swift`, `Recto/Sensing/VisionInference.swift`, `Recto/Sensing/CaptureSession.swift`, `Recto/Sensing/LandmarkSet.swift` | Reconcile into the shared core over time; keep UI-neutral pieces, resolve differences against the probe spec, and avoid retaining duplicate drift/confidence rules. |
| Existing app shell | `Recto/App/AppDelegate.swift`, `Recto/App/RectoApp.swift`, `Recto/UI/MenuBar/*`, `Recto/UI/Popover/*`, `Recto/UI/Settings/*`, `Recto/UI/Calibration/*` | Preserve and demote. These files become future shell/adapters and should not drive current probe behavior. |
| Product state/persistence | `Recto/State/*`, `Recto/Persistence/*` | Preserve for later product shell; do not require them for probe validation unless they become UI-neutral core dependencies. |
| Tests | `RectoTests/*` | Preserve existing coverage. Future tests should target shared core boundaries first, then shell adapters; no new plan is created by this spec. |
| Specs | `docs/superpowers/specs/technical-probe.md`, `docs/superpowers/specs/2026-05-07-technical-probe-design.md`, this file | Treat all three as aligned: the technical probe defines near-term validation scope; this file defines repo-level demotion and migration shape. |

---

## Files To Change

This spec-writing task changes documentation only:

- New: `docs/superpowers/specs/2026-05-08-probe-shell-demotion-design.md`

Expected later implementation work should modify the minimum set of files needed to establish the shared signal-core boundary and point the probe at it. The existing shell files listed in the module map should be preserved unless a later approved plan explicitly changes them for adapter integration.

---

## Migration Plan

This is a design-level migration shape, not an implementation plan.

1. **Freeze the shell as retained future work.** Keep current menu bar, popover, settings, calibration, updater, state, and persistence files in place. Do not remove them to make the probe simpler. Do not add new shell features during the probe phase.
2. **Name the core boundary.** Define the signal core conceptually around snapshots and commands so both presentation layers can agree on what the posture system emits and accepts.
3. **Promote probe signal behavior into the shared core.** Use the current probe's camera/Vision/signal behavior and the existing `Recto/Pipeline` modules as source material. Resolve conflicts in favor of the technical probe criteria until the signal passes validation.
4. **Point the probe window at the shared core.** The single-window probe remains the active UI and should be the first consumer of the shared signal core.
5. **Adapt the shell later.** After the probe validates the signal, connect the retained menu bar shell to the shared core by mapping core snapshots to menu bar icon state, popover metrics, calibration actions, settings, and product state.
6. **Reassess persistence and thresholds after validation.** Only after signal credibility is established should baseline persistence, threshold tiers, ambient states, onboarding, and release concerns return to the active product path.

---

## Non-Goals

- Do not delete the current menu bar implementation as part of this direction.
- Do not implement code from this spec.
- Do not create an implementation plan in this spec.
- Do not make the menu bar, popover, settings, onboarding, release flow, Sparkle, or installer the current product focus.
- Do not expand the probe beyond `technical-probe.md` by adding persistence, product settings, notifications, coaching, ambient UI, analytics, CSV logging, signing, notarization, or distribution work.
- Do not require the probe to use the existing `MonitoringStateMachine`, `ThresholdEngine`, `BaselineStore`, or settings modules before the signal is validated.
- Do not create two independent long-term drift/confidence implementations for probe and shell.
- Do not treat README/product positioning as the current implementation priority when it conflicts with the probe-first direction.

---

## Testing Strategy

Correctness for this direction is verified by architectural alignment and later implementation tests, not by executing code during spec writing.

- **Spec alignment:** Future plans should be checked against `technical-probe.md` to ensure the probe remains single-window and menu-bar-free during this phase.
- **Boundary verification:** Implementation should make it possible to identify signal-core responsibilities separately from probe and shell presentation responsibilities.
- **Probe validation:** Manual probe success remains the same as `technical-probe.md`: stable low drift while still, fast visible reaction to slouching, recovery after straightening, and confidence changes that correlate with signal quality.
- **Regression safety:** Existing shell tests should remain valuable and should not be removed merely because the shell is demoted.
- **Future core tests:** Once code changes begin, reusable signal logic should be tested at the core boundary before shell adapter behavior is expanded.

---

## Risks And Mitigations

- **Risk: Demotion is interpreted as deletion and useful shell work is discarded.** Mitigation: keep shell files in place, describe them as retained future adapters, and explicitly exclude deletion from this direction.
- **Risk: The probe and menu bar app continue to develop separate signal logic.** Mitigation: define shared signal core boundaries now and make the probe the first consumer of that core before adapting the shell.
- **Risk: Menu bar/product concerns leak back into the probe phase.** Mitigation: use `technical-probe.md` as the scope gate and keep settings, onboarding, persistence, updater, release, and ambient UI out of active probe work.
- **Risk: Existing production-shaped modules force premature architecture into the technical probe.** Mitigation: preserve those modules but only reuse them when they support the probe's signal validation without adding product obligations.
- **Risk: The shared core boundary becomes too abstract before the signal is proven.** Mitigation: keep the boundary narrow around snapshots, commands, and signal math; avoid general plugin systems, broad service layers, or multi-presentation framework work.

---

## Open Questions

- Should the shared signal core ultimately live under the main `Recto/` target, a Swift package, or a local module consumed by both `Recto` and `probe/RectoProbe`? The design only requires a shared boundary; target layout can be decided during planning.
- Should the probe remain a separate app target after signal validation, or should it become a debug-only window inside the main app for future diagnostics? The current phase keeps it as the primary single-window probe.
- Which existing drift/confidence implementation should become canonical if `probe/RectoProbe/PoseSignalProcessor` and `Recto/Pipeline/*` disagree? Until validation passes, the technical probe criteria should win.

---

## Success Criteria

- The repo direction is unambiguous: shared signal core first, single-window probe UI now, menu bar shell later.
- Existing menu bar/settings/calibration work is retained and described as future adapter/presentation work, not deleted or treated as the current product driver.
- The probe window is clearly the primary presentation layer for this phase.
- Future implementation plans can separate core signal responsibilities from presentation responsibilities without inventing product features.
- The design remains aligned with `technical-probe.md` and does not expand the current phase beyond signal validation.
- Open questions are limited to planning-time structural decisions and do not block the approved direction.

---

## Decision Summary

- Preserve the current menu bar implementation as a future shell.
- Demote the menu bar shell to an adapter/presentation layer for later phases.
- Make the single-window probe the active and primary presentation layer now.
- Center the architecture on a shared signal core consumed by both probe and shell.
- Resolve current signal-logic duplication by converging probe and `Recto/Pipeline` behavior behind UI-neutral boundaries over time.
- Keep technical probe scope strict: no menu bar, popover, settings, onboarding, persistence, release, or product UX expansion during validation.
- Let `technical-probe.md` define current validation behavior and let this spec define how the existing repo should be oriented around that behavior.
