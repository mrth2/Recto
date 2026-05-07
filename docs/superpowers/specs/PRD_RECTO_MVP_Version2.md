# PRD — RECTO (MVP)

## Prerequisite

This PRD is unblocked **only after** the gates in `RECTO_PRE_MVP_VALIDATION.md` evaluate green (or yellow with explicit go-ahead). The probe at `probe/` is the seed of the production code: drift math, EMA smoothing, confidence model, landmark normalization, and the CSV logging harness all carry forward into this MVP.

## Technical Clarification

RECTO uses on-device pose estimation (Apple Vision / Core ML) to compute posture drift from a user-defined baseline. ML-powered computer vision running locally on macOS. No cloud inference. No LLMs. The product makes **relative, personal drift consistency** claims, not medical or absolute-accuracy claims.

---

## 1. Overview

- **Product:** RECTO
- **Subtitle:** Posture Drift Calibration
- **Platform:** macOS 15.0+
- **Hardware:** Apple Silicon (M-series). Intel not supported in MVP.
- **Distribution:** Notarized DMG, direct download. Sparkle for updates. **Not** Mac App Store in MVP.
- **License model:** Free during MVP. Paid tier deferred to V1.5.

RECTO is a macOS menu bar instrument that measures ergonomic drift from a user-defined baseline using on-device computer vision. It replaces "posture nagging" with subtle, continuous calibration feedback.

---

## 2. Goals

### Primary
- Ship a credible, private, menu-bar-first posture drift instrument.
- Prove baseline + drift monitoring retains users beyond week one.
- Stay out of wellness/medical positioning.

### Non-Goals (MVP)
- Medical claims, health outcome promises.
- Mac App Store submission.
- External device integrations.
- Notch-exclusive UI.
- Rich analytics dashboard.
- Notifications or pop-ups of any kind.
- Manual (no-camera) operating mode.
- Headphone motion / sensor fusion.
- Ambient screen-edge indicator.
- Session history UI.
- Pro tier features (placeholder removed; see V1.5 PRD).

---

## 3. Target Users

Developers, designers, writers, researchers. Long-session desk workers who already pay for utilities like Rectangle, Raycast, Bartender, Soulver. Allergic to wellness apps. Privacy-sensitive.

---

## 4. Product Principles

1. Calibration over correction.
2. Subtle feedback. No nagging. No notifications.
3. Local-only processing.
4. Instrument-like UX.
5. Minimal configuration. Defaults work.

---

## 5. MVP Feature Set

### 5.1 Menu Bar Instrument
- Lives in the menu bar via `MenuBarExtra` (SwiftUI) bridged to AppKit for popover.
- No Dock icon. `LSUIElement = YES`.
- Icon displays one of five states (see Drift Model + Confidence Model).
- Click opens popover.

### 5.2 Popover (primary surface)
- Header: app name + version.
- Primary metrics block: Drift % (large), Head Angle (deg), Confidence pill.
- Status meter: instrument-style horizontal track with tier marks.
- Quick Actions: **Set Baseline**, **Pause** (toggle), **Settings**.
- Footer: link to permission-recovery screen if camera unavailable.

### 5.3 Onboarding (first-run only)
- Window-based, three steps:
  1. What it is (one paragraph, instrument framing).
  2. Privacy explanation: on-device Vision, no frames stored, no network.
  3. Camera permission request, with explicit rationale before OS prompt.
- Completes by transitioning into Calibration.

### 5.4 Baseline Calibration
- Window-based guided capture.
- Live confidence meter (driven by Vision per-landmark confidences).
- Auto-captures after 3 seconds of sustained High confidence.
- If confidence stays Low for >8 seconds: tips overlay (lighting, framing).
- On capture: persist `BaselineProfile` to App Support, dismiss window.

### 5.5 Live Monitoring
- Continuous Vision pose estimation at 10–15 Hz, 640×480 input.
- Drift tier transitions are confidence-gated and hysteresis-protected (see 6.4).
- UI updates debounced to ≤2 Hz.

### 5.6 Quick Actions
- **Set Baseline** — re-runs calibration window.
- **Pause** — toggles monitoring. Default auto-resume after 30 minutes (configurable in Settings).
- **Settings** — opens settings window.

### 5.7 Settings (window)
- Launch at login (toggle, via `SMAppService`).
- Auto-resume duration (15 / 30 / 60 min / never).
- Drift sensitivity (Low / Default / High — adjusts threshold offsets, not raw math).
- Privacy info (static text, links to docs).
- Recalibrate button.
- About / version / acknowledgements.

### 5.8 Permission Recovery
- Shown when camera permission is denied or revoked.
- Explains why camera is required.
- "Open System Settings" deep link.
- App stays inert (no monitoring, no false readings) until permission granted.

---

## 6. Drift Model

### 6.1 User-facing metrics
- **Drift %** — relative to baseline, smoothed.
- **Head Angle** — degrees from baseline head orientation.
- **Confidence** — High / Medium / Low (single label, derived from per-landmark confidences + recent variance).

### 6.2 Default thresholds (tunable in code)
| Tier      | Drift %     | Icon state |
|-----------|-------------|------------|
| Neutral   | 0–5%        | Good       |
| Subtle    | 6–15%       | Warning    |
| Amber     | 16–30%      | Warning    |
| Strong    | 30%+        | Critical   |

Thresholds are conservative on purpose. False positives are worse than false negatives for this product.

### 6.3 Sensitivity setting
The Drift Sensitivity setting shifts thresholds by ±20% of their default values. It does not change the underlying math.

### 6.4 Tier transition behavior (contract)
- Transitions require **confidence ≥ Medium**. Low confidence freezes the displayed tier.
- Hysteresis: a tier change requires the smoothed drift value to cross the new tier's threshold by at least **2 percentage points** AND remain there for **≥3 seconds**.
- This contract is testable; see Tech Architecture §11.

### 6.5 Confidence behavior
- Computed every frame; smoothed over a 1-second window.
- Single low-quality frame cannot flip the displayed band.
- Low confidence reduces UI emphasis (icon dims, popover shows badge) but does **not** escalate drift tier.

---

## 7. Visual Design

### 7.1 Style
- Minimal technical interface.
- Grid lines, meter marks, coordinates.
- Sharp corners. No pill buttons. No gradients.
- Monochrome icon, instrument style.

### 7.2 Palette
- Background: `#1A1A1A`
- Text: `#E0E0E0`
- Accent: `#FF4500`
- Warning: `#FFB000`
- Critical: `#FF4500` (intensified)

### 7.3 Typography
- SF Mono primary.
- JetBrains Mono optional fallback.

---

## 8. Privacy & Trust

- All processing on device.
- No image/video persistence in shipped builds.
- No data transmitted.
- No third-party analytics. No telemetry. No crash reporters that send images.
- Sparkle update checks are the only outbound network call.
- App Store privacy label (kept ready for V1.5 MAS submission, even though MVP ships direct): "Data Not Collected."

### App Review / public-facing language
> RECTO uses Apple Vision for local pose estimation. Camera frames are processed in memory and discarded immediately. No video, images, or biometric data are stored or transmitted.

---

## 9. Technical Requirements

### Frameworks
- Swift 6 / SwiftUI for windows + popover content.
- AppKit (`NSStatusItem`, `NSPopover`, `NSWindow`) for menu bar + window management.
- Vision (on-device pose estimation: `VNDetectHumanBodyPoseRequest`).
- AVFoundation (camera capture).
- ServiceManagement (`SMAppService`) for launch-at-login.
- Sparkle for updates.

### Permissions / entitlements
- `NSCameraUsageDescription` — privacy-first rationale string.
- **No App Sandbox** in MVP (direct distribution; revisit for MAS in V1.5).
- Hardened Runtime + camera entitlement for notarization.

### Performance targets (Apple Silicon)
- ≤ 5% sustained CPU on M1 base, monitoring active.
- ≤ 150 MB RSS.
- No measurable battery impact in idle (paused) state — capture session torn down on pause.

### Persistence
- `BaselineProfile` → JSON in `~/Library/Application Support/Recto/baseline.json`.
- Settings → `UserDefaults`.
- No session metrics, no logs in shipped build.

---

## 10. Out of Scope (MVP, listed explicitly)

These appear in earlier drafts and are deliberately excluded from MVP:
- Manual (no-camera) sensor mode.
- Headphone motion sensor / Core Motion provider.
- Sensor fusion (`SensorInputProvider` protocol).
- Sensor Mode UI (badge, settings card).
- Ambient screen-edge overlay.
- Session Summary window + persisted session metrics.
- Deep Work mode.
- Pro tier / IAP.
- Notifications.
- Multiple baseline profiles.
- External webcam framing helper (basic support inherited from AVFoundation; no UI).

Future PRDs (`PRD_RECTO_V1_5_Version2.md`, `PRD_RECTO_V2_Version2.md`) own these.

---

## 11. Success Metrics

- ≤ 30 s from launch to completed baseline (median).
- Drift reading subjectively stable in normal lighting (no visible jitter at rest).
- Median session length ≥ 2 hours of monitoring active.
- D7 retention ≥ 30% among users who completed onboarding.
- < 1% of sessions report a confidence-related complaint via support email.

---

## 12. Definition of Done (MVP product)

- [ ] App launches into onboarding on first run, into popover on subsequent runs.
- [ ] Camera permission flow handles grant, deny, and revoke-while-running.
- [ ] Baseline capture completes in ≤ 30 s under normal lighting; tips appear under poor conditions.
- [ ] Live monitoring updates Drift, Head Angle, Confidence at ≤ 2 Hz UI refresh.
- [ ] Tier transitions obey hysteresis + confidence-gate contract (§6.4).
- [ ] Pause / Resume works; auto-resume timer runs reliably.
- [ ] Settings persist across launches.
- [ ] Notarized DMG produced via CI script.
- [ ] Sparkle appcast wired and tested against a staging update.
- [ ] No frames written to disk in Release build (verified by audit).
- [ ] Tech `Definition of Done` (Tech Architecture §13) all checked.

---

## 13. Non-Functional Notes

- Position as an instrument, not a wellness product.
- Avoid claims about medical-grade accuracy.
- All copy reviewed against the "no nagging" principle before ship.
