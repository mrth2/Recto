# RECTO — Wireframe-Ready UX Flows (MVP)

Vision is the only sensor in MVP. No sensor mode UI, no manual fallback, no headphone mode. If those features ship later, they get their own UX doc additions in V1.5.

This doc is wireframe-ready: every surface listed has enough structure to mock without further questions. Visual style follows the PRD palette and instrument framing.

---

## 1) Information Architecture

### Primary Surfaces (MVP)
1. **Menu Bar Icon** — persistent, five visual states.
2. **Popover** — primary control panel, anchored to menu bar icon.
3. **Onboarding Window** — first-run only, three steps.
4. **Calibration Window** — guided baseline capture (used for first-run AND recalibration).
5. **Settings Window** — preferences.
6. **Permission Recovery Window** — shown when camera access is unavailable.

Navigation model: menu bar icon → popover → modal-style windows for onboarding / calibration / settings / recovery.

### Surfaces explicitly excluded from MVP
- Session Summary window (V1.5).
- Sensor Mode card (no sensor modes in MVP).
- Ambient screen-edge overlay (V1.5).
- Notifications, alerts, sheets outside the surfaces above.

---

## 2) Menu Bar Icon

### States (5)
1. **Inactive** — app paused or pre-baseline. Outline-only icon.
2. **Good** — drift in Neutral tier with Medium+ confidence.
3. **Warning** — drift in Subtle or Amber tier with Medium+ confidence.
4. **Critical** — drift in Strong tier with Medium+ confidence.
5. **Low Confidence** — distinct visual (dashed/dimmed). Overrides drift tier display per PRD §6.4.

### Behavior
- Left click: toggle popover.
- Right click / control-click: minimal context menu (Pause / Resume, Set Baseline, Settings, Quit).
- No tooltip in MVP (resists nagging).

---

## 3) Popover

Anchored to the menu bar icon. Fixed width ~320 pt, height adapts to content.

### Layout zones (top to bottom)
1. **Header strip**
   - "RECTO" wordmark left.
   - Version label right (small).
2. **Primary metrics block**
   - Drift % — large numeric, monospace, accent color tinted by tier.
   - Head Angle — secondary numeric, "± X°".
   - Confidence pill — High / Medium / Low text + dot indicator.
3. **Status meter**
   - Horizontal track, 0–50% scale.
   - Tier marks at 5 / 15 / 30.
   - Current value indicator (vertical hairline).
   - Track dims when confidence is Low.
4. **Quick actions row** (3 buttons, sharp-cornered, monospace labels)
   - `SET BASELINE`
   - `PAUSE` / `RESUME` (toggle, label changes)
   - `SETTINGS`
5. **Footer** (only shown conditionally)
   - Camera unavailable: red strip "Camera access required → Fix" → opens Permission Recovery.
   - Pause active: "Auto-resume in MM:SS".

### Empty / pre-baseline state
- Primary metrics block shows `--` placeholders.
- Status meter inactive (greyed).
- Quick actions row collapses to a single full-width `SET BASELINE` button.
- Header includes a one-line nudge: "Set a baseline to begin."

---

## 4) Onboarding Window

First-run only. ~600×420 pt window, non-resizable, sharp-cornered.

### Step 1 — What it is
- Title: "RECTO — Posture Drift Calibration."
- Body: one short paragraph in instrument framing.
- Single button: `CONTINUE`.

### Step 2 — Privacy
- Title: "ON-DEVICE VISION."
- Body: "RECTO uses Apple Vision for local pose estimation. Camera frames are processed in memory and discarded immediately. No video, images, or biometric data are stored or transmitted."
- Buttons: `BACK` / `CONTINUE`.

### Step 3 — Camera permission
- Title: "Camera access."
- Body: short rationale ("RECTO can't measure drift without seeing your posture. macOS will ask next.").
- Buttons: `BACK` / `GRANT ACCESS`.
- `GRANT ACCESS` triggers `AVCaptureDevice.requestAccess`.
  - Granted → close onboarding, open Calibration window.
  - Denied → close onboarding, open Permission Recovery window.

---

## 5) Calibration Window

Used for first baseline (after onboarding) and for recalibration (from popover or settings). ~720×520 pt.

### Layout
- Left: live camera preview (640×480, 4:3 box). Outline of detected pose drawn over it (skeletal landmarks).
- Right column:
  - Confidence meter (vertical bar, High/Med/Low scale).
  - Status text: "Hold still…" / "Capturing baseline (3, 2, 1)" / "Baseline saved."
  - Tips block (appears after 8 s of sustained Low confidence): bullet list — better lighting, frame face + shoulders, remove headphones if occluding, sit ~50 cm from camera.
- Bottom row: `CANCEL` (left) / `RETRY` (right, enabled after first attempt).

### Behavior
- On Medium+ confidence sustained for 3 s: countdown overlay, capture, save, dismiss with success toast in popover (popover does not auto-open; toast is a 2 s status update next time popover is opened).
- On confidence dropping during countdown: countdown resets.
- ESC = Cancel.

### Error states
- Camera in use by another app: replace preview with copy "Camera unavailable. Close other camera apps and retry."
- Multiple people detected: status text "Multiple people detected. Only one face should be visible."
- No face detected for 10 s: status text "No face detected. Adjust framing."

---

## 6) Settings Window

~520×440 pt, single pane (no sidebar in MVP).

### Sections (top to bottom)
1. **General**
   - Launch RECTO at login (toggle, `SMAppService`).
2. **Pause behavior**
   - Auto-resume after: `15 min` / `30 min` (default) / `60 min` / `Never`.
3. **Drift sensitivity**
   - Segmented control: `Low` / `Default` / `High`.
   - One-line explainer beneath: "Adjusts when warning tiers trigger. Underlying measurement is unchanged."
4. **Calibration**
   - Button: `RECALIBRATE…` (opens Calibration window).
   - Last calibrated: `YYYY-MM-DD HH:MM` (or `Never`).
5. **Privacy**
   - Static block: full privacy statement (same as onboarding step 2).
   - Link: "Open Privacy & Security settings."
6. **About**
   - Version, build, link to website, acknowledgements.
   - Sparkle update controls: `Check for updates`, automatic-checks toggle.

---

## 7) Permission Recovery Window

Shown when:
- User denies permission during onboarding.
- Permission is revoked while app is running (detected via `AVCaptureDevice.authorizationStatus`).
- User opens popover footer "Fix" link.

### Layout (~520×360 pt)
- Title: "Camera access required."
- Body: "RECTO measures posture drift using the camera. All processing is on-device; no frames are stored. Grant camera access to enable monitoring."
- Buttons:
  - `OPEN SYSTEM SETTINGS` — deep link to `x-apple.systempreferences:com.apple.preference.security?Privacy_Camera`.
  - `QUIT RECTO`.
- App stays inert (no monitoring, popover shows pre-baseline empty state) until permission is granted. App polls authorization status when it returns to the foreground.

---

## 8) Core User Flows

### Flow 1 — First Launch
Launch → Onboarding step 1 → step 2 → step 3 → OS permission prompt → (granted) → Calibration window → baseline captured → Calibration closes → popover available from menu bar (live monitoring active).

If permission denied at step 3: Permission Recovery window opens; menu bar icon shows Inactive state.

### Flow 2 — Recalibration
Popover → `SET BASELINE` → Calibration window → capture → return to popover.
(Or Settings → `RECALIBRATE…` → same.)

### Flow 3 — Live Monitoring
Continuous Vision inference. UI updates ≤ 2 Hz. Tier changes obey hysteresis + confidence-gate per PRD §6.4. No notifications, no pop-ups.

### Flow 4 — Pause / Resume
Popover → `PAUSE` → capture session torn down → menu bar icon switches to Inactive → footer shows auto-resume countdown → on countdown end (or manual `RESUME`): capture session restarts → first valid frame transitions icon back.

### Flow 5 — Permission Revoked Mid-Session
App detects `.denied` on next foreground or next capture failure → tear down capture → menu bar icon switches to Inactive → Permission Recovery window opens.

---

## 9) State & Edge Cases

| Condition | UI behavior |
|---|---|
| High confidence, normal drift | Standard live updates. |
| Confidence drops to Low | Icon → Low Confidence state; popover shows Low pill; tier display frozen. |
| Multiple faces detected | Treated as Low confidence; calibration shows explicit message. |
| Camera grabbed by another app | Capture session reports failure; icon → Inactive; popover footer shows "Camera unavailable." |
| External webcam with unfamiliar geometry | No special UI in MVP. User can recalibrate to adapt. |
| Display sleep / screen lock | Capture session paused automatically; resumes on wake. |
| App backgrounded for extended idle | Capture continues; sampling rate not reduced in MVP (revisit if perf data warrants). |

---

## 10) UX Copy (locked phrases)

- "ON-DEVICE VISION." (onboarding step 2 title; settings privacy section)
- "Camera frames are processed in memory and discarded immediately. No video, images, or biometric data are stored or transmitted."
- "Drift is measured relative to your saved baseline."
- "Signal: High / Medium / Low — improves with better lighting and framing."
- "Set a baseline to begin." (popover empty state)
- "Camera access required." (Permission Recovery title)
- Forbidden phrasing: "sit up straight", "improve your posture", "stay healthy", "ergonomic coach", any imperative addressing the user about their body.

---

## 11) Visual Tokens (handoff)

- Background: `#1A1A1A`
- Foreground / text: `#E0E0E0`
- Accent (Neutral tier metric): `#FF4500`
- Warning tier: `#FFB000`
- Critical tier: `#FF4500` intensified (e.g., add subtle glow)
- Low Confidence: text/icon at 50% alpha, dashed accents
- Typography: SF Mono primary; weights Regular + Medium
- Corners: 0 px radius
- Buttons: 1 px border, no fill (default), inverted on press
- Spacing scale: 4 / 8 / 12 / 16 / 24

---

## 12) Deliverables for Design Sprint

1. Wireframes for: menu bar icon (5 states), popover (live + empty + paused + permission-fail), onboarding (3 steps), calibration (idle + capturing + tips + error), settings, permission recovery.
2. Static prototype (Figma) walking through Flow 1 and Flow 2 end-to-end.
3. Token sheet matching §11.
4. Copy deck containing all locked phrases from §10.
