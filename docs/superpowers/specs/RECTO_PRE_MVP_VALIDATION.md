# RECTO - Pre-MVP Validation Spec

Precedes `PRD_RECTO_MVP_Version2.md`. No Swift code for the menu bar app itself until the gates in section 6 are cleared. The technical probe in section 5 is the only Swift code permitted in this phase.

> Note: the containing directory `docs/supepowers/specs/` has a typo (`supepowers` -> `superpowers`). Left as-is to avoid breaking existing references; rename in a dedicated cleanup commit if/when convenient.

---

## 0. Execution Locations

This phase spans two repositories plus a set of validation artifacts. State each one explicitly so neither track stalls on "where does this live?"

| Track | Location | Notes |
|---|---|---|
| Technical probe (Swift) | This repo: `/Users/kyle/Workspace/Recto/probe/` | New Xcode project; not the eventual app target. |
| Landing page (web) | `hoatrinh.dev` monorepo: `apps/recto-landing/` | New Bun workspace; see section 3. |
| Validation artifacts | This repo: `validation/` | Probe session CSVs, probe reports, sentiment tally, gate evaluation write-up. |

`KeepGoing.dev` is not touched in this phase. See section 7.

---

## 1. Purpose

Validate two independent questions cheaply before committing to a full MVP build:

1. **Market signal.** Do indie Mac utility buyers want a posture drift instrument badged as a developer/designer tool, not a wellness app?
2. **Signal credibility.** Does on-device Vision pose estimation produce a drift reading that feels believable to the author under normal desk conditions?

Market validation cannot answer the second. A landing page cannot tell you whether the readout is trustworthy. Both tracks run in parallel.

---

## 2. Positioning (for all artifacts)

- **Archetype target:** indie Mac utility buyers. People who already pay for Rectangle, Raycast, Bartender, Soulver, iA Writer, Things.
- **One-line pitch:** "RECTO is a posture drift instrument for macOS. On-device vision. Menu bar only. No nagging."
- **Forbidden framing:** wellness, health, corrective, ergonomic coaching, "sit up straight." RECTO is an instrument, not a nanny.
- **Aesthetic cues:** monochrome icon, grid lines, coordinates, SF Mono, sharp corners, `#1A1A1A` / `#E0E0E0` / `#FF4500`.

---

## 3. Artifact 1 - Landing Page

### Hosting

Publish at **`recto.hoatrinh.dev`**. Reasoning in section 7.

### Code location

**New Bun workspace inside the existing `hoatrinh.dev` monorepo:**

```
apps/
  web/                    # existing portfolio (untouched)
  recto-landing/          # NEW
    src/
      App.tsx             # SolidJS root component (.tsx is conventional for Solid)
      components/
      styles/
    functions/
      api/signup.ts       # Cloudflare Pages Function (email capture)
    public/
      robots.txt
    index.html            # includes OG tags + Cloudflare Web Analytics snippet
    vite.config.ts
    wrangler.toml
    package.json
```

Rationale: isolated deploy, separate Pages Function namespace (no collision with `/api/ask`), delete-the-folder cleanup if RECTO is shelved, clean lift-out to a standalone `recto.app` repo if validated. Reuses the monorepo's Bun/Vite/Biome/TypeScript tooling; does NOT inherit portfolio visual tokens.

### Stack (locked)

- **SolidJS** + **Vite** + **Bun** + **Biome** + **TypeScript**. Matches the existing `apps/web` stack in the `hoatrinh.dev` monorepo. Filename `App.tsx` is correct for SolidJS.
- Hosting: Cloudflare Pages + Pages Functions.

### Hosting setup

1. Create a **second Cloudflare Pages project** named `recto-landing` connected to the same GitHub repo.
2. Build command: `bun run --cwd apps/recto-landing build`. Output: `apps/recto-landing/dist`.
3. Deploy: `wrangler pages deploy apps/recto-landing/dist --functions=apps/recto-landing/functions --project-name=recto-landing`.
4. Custom domain: attach `recto.hoatrinh.dev` to the Pages project. Cloudflare provisions the CNAME and TLS automatically.
5. Environment: email provider API key lives in Pages project env vars, never committed.
6. **Cloudflare Web Analytics:** enable for `recto.hoatrinh.dev` in the Cloudflare dashboard. Privacy-friendly, cookieless, no banner required, aligns with positioning. Snippet embedded in `index.html`.

### Content (single page)

- Hero: product name, one-line pitch, hero shot of the menu bar popover mock.
- Short "what it is" block. 3-4 bullets.
- Screenshot strip: menu bar icon, popover, calibration window. Mocks are fine, label as mocks if needed.
- Privacy line: "On-device Apple Vision. No frames stored. No network."
- CTA: email capture. Copy: "I want this on my Mac." Submit -> simple confirmation + **mandatory** $5 refundable deposit link (see "Deposit" below).
- Footer: "By Hoa Trinh. Built solo."
- **Meta:** OpenGraph + Twitter card tags (title, description, hero image) so the link previews well when shared in the concept post.
- **`robots.txt`:** allow indexing. This is a public validation page.

### Visual identity

Use **RECTO's own palette**, not `hoatrinh.dev`'s:

- Background `#1A1A1A`, text `#E0E0E0`, accent `#FF4500`
- SF Mono primary, JetBrains Mono optional
- Sharp corners, grid lines, instrument-style meter marks

Reuse from the monorepo: tech stack and typographic conventions (monospace, dense layout). Do NOT import portfolio components or color tokens. The `hoatrinh-design-system` skill does not apply inside `apps/recto-landing`; RECTO is a separate product with its own system.

### Email capture

- Primary pick: **Resend** audiences API via the `/api/signup` Pages Function.
- Function responsibilities:
  1. Reject any submission where the **honeypot** field (e.g., hidden `company` input) is non-empty.
  2. **Rate-limit** per IP: 5 requests / minute. In-memory map keyed on `cf-connecting-ip`; on overflow return `429`. Acceptable to lose state on cold start at this scale.
  3. POST email to Resend audience.
  4. Return `200` with `{ ok: true }` on success.
- Verify Resend free-tier limits cover expected validation volume (target: <500 signups in 14 days). Document the cap inline in the function.
- Alternative: **Buttondown** if a newsletter angle is wanted later. Skip Mailchimp. Skip building a DB.

### $5 deposit (mandatory during validation)

- **Stripe Payment Link** generated in the Stripe dashboard, embedded as a primary CTA after email confirmation.
- Mark it refundable in the copy. Do not treat deposits as revenue until gates pass.
- This is required because gate 6.2 measures pre-order deposits. If the link is not live, that gate is unmeasurable and the gate row must be removed.

### Build constraints

- No blog, no docs, no pricing page, no auth, no CMS. One page.
- No portfolio design-system imports.

### Target ship: 1-2 evenings.

---

## 4. Artifact 2 - Concept Post

### Venues (in order)

1. **r/macapps** - primary. Post a mock + 60-90s screen recording of the technical probe running on the author's face. Link landing page in comments only if asked, or in a non-promotional way.
2. **Hacker News Show HN** - only after the probe works and landing page is up. Title: "Show HN: RECTO - posture drift instrument for macOS (on-device Vision)".
3. **Indie Mac Twitter / Mastodon / Bluesky** - one thread with the recording.
4. **Sidebar, One Thing Well, Tiny Improvements** - submit if traction on any of the above.

### Post content

- One paragraph of pitch in the instrument framing.
- Looping video of the drift number reacting in real time to the author slouching and straightening. This is the money shot. See section 5 for the concrete definition of "stable demo video."
- Link to landing page.
- Explicit ask: "Would you run this? Reply with what would stop you from installing it."

### What to watch (structured)

Use a structured **sentiment tally**, not vibes. Maintained at `validation/sentiment-tally.md`, updated as comments arrive across all venues:

| Category | Count | Verbatim quotes |
|---|---|---|
| Enthusiasm ("when can I buy", "shut up and take my money") | | |
| Privacy objection (camera-on, surveillance) | | |
| "Why not X" comparison (Stretchly, Time Out, etc.) | | |
| Signal skepticism (does the readout actually work) | | |
| Wellness-framing pushback (treats it as a wellness app despite positioning) | | |
| Dismissive / silent | | |
| Off-topic | | |

Quotes captured verbatim where possible. This file is the input to the gate evaluation in section 6.

---

## 5. Artifact 3 - Technical Probe

### Scope (what to build)

A single-window macOS SwiftUI app at `probe/`. That is it.

- AVFoundation front-camera capture (`NSCameraUsageDescription` set in Info.plist, required even for unsigned local Xcode runs).
- `VNDetectHumanBodyPoseRequest` (or face + shoulder pose if body pose is noisy at desk framing).
- One button: **Set Baseline**.
- One label: live **Drift %** updating from the smoothed signal.
- One label: **Confidence** (high/med/low).
- Debug-only: small overlay drawing detected landmarks for sanity checking.
- **CSV logger** (see "Logging" below).
- **Hotkey event markers** (see "Logging" below).

### Deliberately omitted

- Menu bar, popover, status icon, ambient screen-edge UI, onboarding, settings, sensor mode selector, manual fallback, headphone mode, session tracking, persistence beyond the CSV logger, code signing, notarization, installer.

### Pipeline targets

- Capture -> Vision inference -> normalized landmarks -> drift math -> EMA smoothing -> label text + CSV row.
- Run inference off the main actor. Drop frames rather than queueing.
- 10-15 Hz inference at 640x480 is plenty.

### Logging (mandatory)

Per session, write a CSV to `validation/probe-sessions/YYYY-MM-DD-HH-MM_<lighting>.csv` with columns:

```
t_ms, drift_pct, confidence, event
```

- `t_ms`: monotonic milliseconds since session start.
- `drift_pct`: smoothed drift value used to render the label.
- `confidence`: `high` | `med` | `low`.
- `event`: empty most rows; populated when a hotkey is pressed.

Hotkey markers (global within the probe window):

- `B` -> writes `baseline_set`
- `S` -> writes `slouch_start`
- `R` -> writes `recover_start`
- `L` -> writes `lighting_change` (used when transitioning during a session)

Each session also produces a 1-page Markdown report at `validation/probe-reports/YYYY-MM-DD-HH-MM_<lighting>.md` summarizing observations, computed metrics (see success criteria), and any anomalies. Reports are committed.

### Success criteria (quantitative)

Run three sessions, one per lighting condition (morning natural, overhead artificial, backlit). Each session: ~30 min, with the author marking ≥10 slouch/recover cycles using the hotkeys.

Compute from the CSVs:

| Criterion | Target |
|---|---|
| Stillness | Drift std-dev < **3%** over any 60s still window (no events). |
| Reactivity | ≥**80%** of `slouch_start` events show drift Δ ≥ **10%** within **1s after** the marker timestamp. |
| Recovery | ≥**80%** of `recover_start` events return to within **5%** of baseline within **2s after** the marker timestamp. |
| Confidence behavior | In backlit: confidence drops to `low` for ≥**30%** of frames. After lighting restored: returns to `high` within **5s**. |

Pass = 3+ of 4 criteria met for the morning + overhead sessions, AND the confidence criterion passes for backlit.

If two or more criteria fail across the three sessions, the thesis has a sensor problem. Decide whether to retune (more smoothing, different landmarks, face-only mode) or shelve.

### Stable demo video (concrete definition)

The concept-post video must meet all of:

- **60s continuous take**, no cuts.
- **≥3 slouch/recover cycles** clearly visible.
- Drift number reacts within **1s** of each slouch and each recover.
- Confidence label stays at `med` or `high` throughout.
- Lighting is the morning or overhead session, not backlit.

If day 3 ends without a take meeting all five conditions, stop. Do not build the menu bar app.

### Timebox: 3 working days.

- Day 1: capture pipeline, Vision request, landmarks on screen.
- Day 2: baseline capture, drift math, smoothing, CSV logger, hotkey markers.
- Day 3: three observation sessions (morning, overhead, backlit), generate reports, record the demo video for the concept post.

---

## 6. Go / No-Go Gates

Run both tracks in parallel. Evaluate **14 days after the concept post**. Write the evaluation to `validation/gate-evaluation.md`.

| # | Gate | Green | Yellow | Red |
|---|---|---|---|---|
| 6.1 | Landing signups | 100+ | 30-99 | <30 |
| 6.2 | Pre-order deposits at $5 | 10+ | 3-9 | 0-2 |
| 6.3 | Signup conversion rate (signups / unique visitors, from Cloudflare Web Analytics) | ≥3% | 1-3% | <1% |
| 6.4 | Probe self-test | All 4 criteria pass per section 5 (backlit confidence criterion required) | 2-3 of 4 pass | <2 pass or backlit confidence fails |
| 6.5 | Concept post sentiment (from `validation/sentiment-tally.md`) | Enthusiasm count > all objection categories combined; "when can I buy" appears | Mixed: enthusiasm present but matched by objections | Dismissive or silent dominates |

**Green across the board:** start the MVP scoped to `PRD_RECTO_MVP_Version2.md`. Positioning locked as instrument-for-indie-Mac-utility-buyers.

**Mixed:** do not build. Extend validation by two weeks. Address the weakest gate specifically (better demo video, better landing copy, smarter posting venue, retune signal).

**Red on landing + concept (6.1, 6.2, 6.3, 6.5):** shelve or reposition. Consider the broader drift instrument pivot (posture + focus + typing rhythm as one signal bundle) before abandoning.

**Red on probe (6.4):** the thesis is broken at the sensor layer. No amount of marketing fixes this. Shelve.

---

## 7. Hosting Decision

**Publish at `recto.hoatrinh.dev`.** Reasons:

1. **Brand separation.** KeepGoing is a commercial product with paying users and its own positioning. Hanging an unrelated utility off `recto.keepgoing.dev` muddies that story for the 95% of visitors who do not care about RECTO. If RECTO dies, KeepGoing takes zero brand hit.
2. **Aesthetic match.** `hoatrinh.dev` is already terminal-styled. RECTO's instrument language (grid, mono, sharp corners) lives natively in that design system. Reusing it costs nothing and reinforces the pitch.
3. **Lower stakes.** This is a validation test, not a launch. The personal site is the right venue for experiments. A failed subdomain on a portfolio is invisible noise. A failed subdomain on a revenue-generating product is a drag.
4. **Migration path.** If the gates go green, buy `recto.app` (or similar) and 301 from `recto.hoatrinh.dev`. Standalone domain is the right endgame for a product, but paying for it before validation is premature.

**Do not use `recto.keepgoing.dev`** unless the product pivots into something KeepGoing-adjacent (e.g., a drift-signal bundle for developer focus that becomes a KeepGoing add-on). That is a different product and a different spec.

**Soft-mention on KeepGoing** is permitted **only after the probe passes section 5's stable-demo-video definition.** A one-line "I also made this" on the KeepGoing about page or changelog reaches the right audience without contaminating the main site, but linking to a broken demo damages KeepGoing's credibility.

---

## 8. Deliverables Checklist

### Landing page (`hoatrinh.dev` repo)

- [ ] `apps/recto-landing` SolidJS workspace scaffolded
- [ ] Cloudflare Pages project `recto-landing` created and wired to the repo
- [ ] `recto.hoatrinh.dev` custom domain attached to the Pages project
- [ ] Landing page live with RECTO palette (NOT portfolio tokens)
- [ ] OG tags + Twitter card meta in `index.html`
- [ ] `robots.txt` published (allow indexing)
- [ ] Cloudflare Web Analytics enabled for the domain
- [ ] `/api/signup` Pages Function with honeypot rejection + 5 req/min/IP rate limit, posting to Resend
- [ ] Stripe Payment Link live and embedded as primary post-signup CTA

### Probe (this repo)

- [ ] `probe/` Xcode project with running app on author's machine
- [ ] CSV logger writing to `validation/probe-sessions/`
- [ ] Hotkey event markers (`B`, `S`, `R`, `L`) wired
- [ ] 3 session CSVs (morning, overhead, backlit) committed
- [ ] 3 session reports in `validation/probe-reports/` committed
- [ ] 60-90s demo video meeting section 5's "stable demo video" definition

### Concept post & evaluation (this repo)

- [ ] Concept post drafted and posted to r/macapps
- [ ] `validation/sentiment-tally.md` maintained throughout the 14-day window
- [ ] `validation/gate-evaluation.md` written 14 days after post

---

## 9. Out of Scope for This Phase

Everything in the MVP PRD that is not in section 5 above. Specifically: menu bar integration, popover UI, ambient feedback, settings, onboarding, privacy copy polish, App Store submission, code signing, Pro tier features, session tracking, Deep Work, sensor fusion, headphone mode, manual fallback. These are MVP concerns. They are wasted effort until the gates clear.
