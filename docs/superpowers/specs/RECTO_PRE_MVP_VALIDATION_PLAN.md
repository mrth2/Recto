# RECTO Pre-MVP Validation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the three artifacts required by `RECTO_PRE_MVP_VALIDATION.md` (landing page, technical probe, validation harness) so the section 6 gates can be evaluated 14 days after the concept post.

**Architecture:** Three independent tracks executed in parallel.
- **Track A (Landing):** New SolidJS+Vite Bun workspace `apps/recto-landing/` inside the existing `hoatrinh.dev` monorepo, deployed as a separate Cloudflare Pages project at `recto.hoatrinh.dev`, with a `/api/signup` Pages Function backed by Resend.
- **Track B (Probe):** New SwiftUI+AVFoundation+Vision macOS app at `probe/` in this repo, with CSV logging and hotkey markers, run by the author through three observation sessions.
- **Track C (Validation harness):** Markdown templates and directory scaffolding in this repo at `validation/` so probe sessions and post sentiment land in pre-existing files instead of being invented ad hoc.

**Tech Stack:**
- Track A: SolidJS, Vite, Bun, Biome, TypeScript, Cloudflare Pages + Pages Functions, Resend, Stripe Payment Link, Cloudflare Web Analytics.
- Track B: Swift 5.9+, SwiftUI, AVFoundation, Vision, Xcode 15+, macOS 13+ deployment target.
- Track C: Markdown only.

**Repository note:** Plan lives at `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION_PLAN.md` (colocated with the spec; the typo in `supepowers` is preserved per the spec's own note in section 0).

---

## Execution Notes

- Tracks A, B, C are independent. Two engineers (or two subagents) can work A and B simultaneously. Track C is a 30-minute scaffolding pass that should run first so Track B has somewhere to write.
- Every task ends with a commit. Commit messages use Conventional Commits (`feat:`, `chore:`, `docs:`, `test:`).
- **Track A executes inside the `hoatrinh.dev` repo, not this repo.** All Track A file paths are relative to that monorepo root. The engineer must `cd` into the `hoatrinh.dev` working copy before running any Track A command. If the working copy does not exist, clone it first.
- **Track B and Track C execute inside this repo (`/Users/kyle/Workspace/Recto`).**
- TDD is applied where it makes sense: the signup Pages Function (Track A.6) and the drift math + CSV logger (Track B.4, B.5) get unit tests. The Vision capture pipeline and SwiftUI surface are validated by the three observation sessions in Track B.7, not by unit tests.

---

## Track C - Validation Harness Scaffolding (this repo)

Run this first. It exists so Track B has somewhere to write CSVs and reports without inventing paths on the fly, and so Track A's gate evaluation has a known target file.

### Task C1: Create validation directory structure and templates

**Files:**
- Create: `validation/probe-sessions/.gitkeep`
- Create: `validation/probe-reports/.gitkeep`
- Create: `validation/sentiment-tally.md`
- Create: `validation/gate-evaluation.md`
- Create: `validation/README.md`

- [ ] **Step 1: Create directory structure**

```bash
mkdir -p validation/probe-sessions validation/probe-reports
touch validation/probe-sessions/.gitkeep validation/probe-reports/.gitkeep
```

- [ ] **Step 2: Write `validation/README.md`**

```markdown
# Validation Artifacts

Collection point for the pre-MVP validation phase defined in `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md`.

## Layout

- `probe-sessions/` - per-session CSV logs from the technical probe. Filename: `YYYY-MM-DD-HH-MM_<lighting>.csv` where `<lighting>` is `morning`, `overhead`, or `backlit`. Columns: `t_ms, drift_pct, confidence, event`.
- `probe-reports/` - per-session 1-page Markdown reports. Filename mirrors the CSV.
- `sentiment-tally.md` - structured tally of concept post comments across all venues. Updated as comments arrive.
- `gate-evaluation.md` - written 14 days after the concept post. Final go / no-go decision against the section 6 gates.
```

- [ ] **Step 3: Write `validation/sentiment-tally.md`**

```markdown
# Concept Post Sentiment Tally

Updated as comments arrive across r/macapps, Hacker News, Twitter/Mastodon/Bluesky, Sidebar, One Thing Well, Tiny Improvements.

Source spec: `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md` section 4.

| Category | Count | Verbatim quotes |
|---|---|---|
| Enthusiasm ("when can I buy", "shut up and take my money") | 0 | |
| Privacy objection (camera-on, surveillance) | 0 | |
| "Why not X" comparison (Stretchly, Time Out, etc.) | 0 | |
| Signal skepticism (does the readout actually work) | 0 | |
| Wellness-framing pushback (treats it as a wellness app despite positioning) | 0 | |
| Dismissive / silent | 0 | |
| Off-topic | 0 | |

## Notes

- Capture quotes verbatim where possible. Attribute by venue and handle when public.
- This file is the input to gate 6.5 in `gate-evaluation.md`.
```

- [ ] **Step 4: Write `validation/gate-evaluation.md`**

```markdown
# Gate Evaluation

Write this 14 days after the concept post is published. Source: `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md` section 6.

## Inputs

- Landing signups: count from Resend audience.
- Pre-order deposits: count from Stripe dashboard ($5 Payment Link).
- Conversion rate: signups / unique visitors from Cloudflare Web Analytics.
- Probe self-test: per-session reports in `probe-reports/`.
- Sentiment: `sentiment-tally.md`.

## Gates

| # | Gate | Status (Green / Yellow / Red) | Evidence |
|---|---|---|---|
| 6.1 | Landing signups (Green 100+, Yellow 30-99, Red <30) | | |
| 6.2 | Pre-order deposits at $5 (Green 10+, Yellow 3-9, Red 0-2) | | |
| 6.3 | Signup conversion rate (Green >=3%, Yellow 1-3%, Red <1%) | | |
| 6.4 | Probe self-test (Green: all 4 criteria pass with backlit confidence required; Yellow: 2-3 of 4; Red: <2 or backlit confidence fails) | | |
| 6.5 | Concept post sentiment | | |

## Decision

(Green across the board / Mixed / Red on landing+concept / Red on probe - circle one and write the consequence.)
```

- [ ] **Step 5: Commit**

```bash
git add validation/
git commit -m "chore: scaffold validation harness for pre-MVP phase"
```

---

## Track A - Landing Page (`hoatrinh.dev` repo)

All paths in this track are relative to the `hoatrinh.dev` monorepo root, not this repo.

### Task A1: Verify monorepo state and create workspace skeleton

**Files (in `hoatrinh.dev` repo):**
- Create: `apps/recto-landing/package.json`
- Create: `apps/recto-landing/tsconfig.json`
- Create: `apps/recto-landing/biome.json` (if monorepo doesn't have a root one)
- Create: `apps/recto-landing/vite.config.ts`
- Create: `apps/recto-landing/.gitignore`

- [ ] **Step 1: Confirm working copy and existing stack**

```bash
cd /path/to/hoatrinh.dev
git status                                # must be clean
ls apps/                                  # confirm `web/` exists
cat apps/web/package.json | head -40      # confirm SolidJS + Vite + Bun + Biome + TS versions
git checkout -b recto-landing             # work on a branch
```

If `apps/web/` is not a SolidJS app, STOP and re-confirm with the spec author before proceeding. Do not continue.

- [ ] **Step 2: Create `apps/recto-landing/package.json`**

Mirror the versions from `apps/web/package.json`. Substitute the actual versions you find there - do not invent.

```json
{
  "name": "recto-landing",
  "version": "0.0.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview",
    "lint": "biome check src functions",
    "typecheck": "tsc --noEmit"
  },
  "dependencies": {
    "solid-js": "<copy from apps/web>"
  },
  "devDependencies": {
    "vite": "<copy from apps/web>",
    "vite-plugin-solid": "<copy from apps/web>",
    "typescript": "<copy from apps/web>",
    "@biomejs/biome": "<copy from apps/web>"
  }
}
```

- [ ] **Step 3: Create `apps/recto-landing/vite.config.ts`**

```ts
import { defineConfig } from "vite";
import solid from "vite-plugin-solid";

export default defineConfig({
  plugins: [solid()],
  build: {
    outDir: "dist",
    sourcemap: true,
  },
});
```

- [ ] **Step 4: Create `apps/recto-landing/tsconfig.json`**

```json
{
  "compilerOptions": {
    "target": "ESNext",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "jsx": "preserve",
    "jsxImportSource": "solid-js",
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "isolatedModules": true,
    "allowImportingTsExtensions": false,
    "resolveJsonModule": true,
    "types": ["vite/client", "@cloudflare/workers-types"]
  },
  "include": ["src", "functions"]
}
```

- [ ] **Step 5: Create `apps/recto-landing/.gitignore`**

```
dist/
node_modules/
.wrangler/
```

- [ ] **Step 6: Install and verify**

```bash
bun install
bun run --cwd apps/recto-landing typecheck
```

Expected: `tsc --noEmit` exits 0.

- [ ] **Step 7: Commit**

```bash
git add apps/recto-landing/ bun.lockb
git commit -m "feat(recto-landing): scaffold SolidJS workspace"
```

### Task A2: Create the single-page Solid app shell

**Files (in `hoatrinh.dev` repo):**
- Create: `apps/recto-landing/index.html`
- Create: `apps/recto-landing/src/index.tsx`
- Create: `apps/recto-landing/src/App.tsx`
- Create: `apps/recto-landing/src/styles/global.css`
- Create: `apps/recto-landing/public/robots.txt`

- [ ] **Step 1: Create `apps/recto-landing/index.html`**

```html
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>RECTO - posture drift instrument for macOS</title>
    <meta name="description" content="A posture drift instrument for macOS. On-device Apple Vision. Menu bar only. No nagging." />

    <!-- OpenGraph -->
    <meta property="og:title" content="RECTO - posture drift instrument for macOS" />
    <meta property="og:description" content="On-device Apple Vision. Menu bar only. No nagging." />
    <meta property="og:type" content="website" />
    <meta property="og:url" content="https://recto.hoatrinh.dev/" />
    <meta property="og:image" content="https://recto.hoatrinh.dev/og.png" />

    <!-- Twitter -->
    <meta name="twitter:card" content="summary_large_image" />
    <meta name="twitter:title" content="RECTO - posture drift instrument for macOS" />
    <meta name="twitter:description" content="On-device Apple Vision. Menu bar only. No nagging." />
    <meta name="twitter:image" content="https://recto.hoatrinh.dev/og.png" />

    <link rel="stylesheet" href="/src/styles/global.css" />

    <!-- Cloudflare Web Analytics -->
    <script defer src='https://static.cloudflareinsights.com/beacon.min.js' data-cf-beacon='{"token": "REPLACE_WITH_CF_ANALYTICS_TOKEN"}'></script>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/index.tsx"></script>
  </body>
</html>
```

The CF Analytics token is filled in after the Pages project is created in Task A8. A literal `REPLACE_WITH_CF_ANALYTICS_TOKEN` here is a tracked TODO that A8 explicitly resolves; do not remove the placeholder until then.

The `og.png` referenced above will be added in Task A4. Until then it 404s in link previews; this is fine pre-launch.

- [ ] **Step 2: Create `apps/recto-landing/src/index.tsx`**

```tsx
/* @refresh reload */
import { render } from "solid-js/web";
import { App } from "./App";

const root = document.getElementById("root");
if (!root) throw new Error("#root not found");
render(() => <App />, root);
```

- [ ] **Step 3: Create `apps/recto-landing/src/App.tsx` (skeleton, real content in A3)**

```tsx
import type { Component } from "solid-js";

export const App: Component = () => {
  return (
    <main>
      <h1>RECTO</h1>
      <p>posture drift instrument for macOS</p>
    </main>
  );
};
```

- [ ] **Step 4: Create `apps/recto-landing/src/styles/global.css`**

```css
:root {
  --bg: #1a1a1a;
  --fg: #e0e0e0;
  --accent: #ff4500;
  --grid: rgba(224, 224, 224, 0.06);
}

* {
  box-sizing: border-box;
  margin: 0;
  padding: 0;
}

html, body {
  background: var(--bg);
  color: var(--fg);
  font-family: "SF Mono", "JetBrains Mono", ui-monospace, monospace;
  font-size: 16px;
  line-height: 1.5;
  min-height: 100vh;
}

body {
  background-image:
    linear-gradient(var(--grid) 1px, transparent 1px),
    linear-gradient(90deg, var(--grid) 1px, transparent 1px);
  background-size: 24px 24px;
}

a { color: var(--accent); text-decoration: none; }
a:hover { text-decoration: underline; }

button, input {
  font-family: inherit;
  font-size: inherit;
  background: transparent;
  color: var(--fg);
  border: 1px solid var(--fg);
  padding: 8px 12px;
  border-radius: 0;
}
button { background: var(--accent); color: var(--bg); border-color: var(--accent); cursor: pointer; }
button:hover { filter: brightness(1.1); }
```

- [ ] **Step 5: Create `apps/recto-landing/public/robots.txt`**

```
User-agent: *
Allow: /
Sitemap: https://recto.hoatrinh.dev/sitemap.xml
```

(The sitemap is optional and not built in this plan; the line is fine even without one.)

- [ ] **Step 6: Verify dev server boots**

```bash
bun run --cwd apps/recto-landing dev
```

Open `http://localhost:5173`. Expected: black grid background, "RECTO" headline. Stop the server.

- [ ] **Step 7: Commit**

```bash
git add apps/recto-landing/
git commit -m "feat(recto-landing): page shell with RECTO palette and meta tags"
```

### Task A3: Build the page content and signup form

**Files (in `hoatrinh.dev` repo):**
- Modify: `apps/recto-landing/src/App.tsx` (replace skeleton)
- Create: `apps/recto-landing/src/components/SignupForm.tsx`

- [ ] **Step 1: Replace `apps/recto-landing/src/App.tsx`**

```tsx
import type { Component } from "solid-js";
import { SignupForm } from "./components/SignupForm";

export const App: Component = () => {
  return (
    <main style={{ "max-width": "720px", margin: "0 auto", padding: "48px 24px" }}>
      <header style={{ "margin-bottom": "48px" }}>
        <h1 style={{ "font-size": "48px", "letter-spacing": "-0.02em" }}>RECTO</h1>
        <p style={{ color: "var(--accent)", "margin-top": "8px" }}>
          posture drift instrument for macOS
        </p>
      </header>

      <section style={{ "margin-bottom": "48px" }}>
        <p>
          On-device Apple Vision. Menu bar only. No nagging.
        </p>
        <ul style={{ "margin-top": "16px", "padding-left": "20px" }}>
          <li>Live drift readout from your front camera, smoothed.</li>
          <li>One number. One menu bar icon. No popups.</li>
          <li>No frames stored. No network. No account.</li>
          <li>Built for indie Mac utility buyers, not wellness apps.</li>
        </ul>
      </section>

      <section style={{ "margin-bottom": "48px" }}>
        <p style={{ "font-size": "12px", opacity: 0.7 }}>[ screenshot strip - mocks ]</p>
        <div style={{ display: "flex", gap: "12px", "margin-top": "12px" }}>
          <div style={{ flex: 1, "aspect-ratio": "1 / 1", border: "1px solid var(--fg)" }} />
          <div style={{ flex: 1, "aspect-ratio": "1 / 1", border: "1px solid var(--fg)" }} />
          <div style={{ flex: 1, "aspect-ratio": "1 / 1", border: "1px solid var(--fg)" }} />
        </div>
      </section>

      <section style={{ "margin-bottom": "48px" }}>
        <p style={{ "font-size": "14px", opacity: 0.85 }}>
          Privacy: on-device Apple Vision. No frames stored. No network.
        </p>
      </section>

      <SignupForm />

      <footer style={{ "margin-top": "64px", "font-size": "12px", opacity: 0.6 }}>
        By Hoa Trinh. Built solo.
      </footer>
    </main>
  );
};
```

- [ ] **Step 2: Create `apps/recto-landing/src/components/SignupForm.tsx`**

```tsx
import { createSignal, Show, type Component } from "solid-js";

const STRIPE_PAYMENT_LINK = "https://buy.stripe.com/REPLACE_WITH_LIVE_LINK";

type State =
  | { kind: "idle" }
  | { kind: "submitting" }
  | { kind: "success" }
  | { kind: "error"; message: string };

export const SignupForm: Component = () => {
  const [email, setEmail] = createSignal("");
  const [company, setCompany] = createSignal(""); // honeypot - must stay empty
  const [state, setState] = createSignal<State>({ kind: "idle" });

  const onSubmit = async (e: SubmitEvent) => {
    e.preventDefault();
    setState({ kind: "submitting" });
    try {
      const res = await fetch("/api/signup", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ email: email(), company: company() }),
      });
      if (res.status === 429) {
        setState({ kind: "error", message: "Too many requests. Try again in a minute." });
        return;
      }
      if (!res.ok) {
        setState({ kind: "error", message: "Something went wrong. Try again." });
        return;
      }
      setState({ kind: "success" });
    } catch {
      setState({ kind: "error", message: "Network error. Try again." });
    }
  };

  return (
    <section>
      <Show
        when={state().kind !== "success"}
        fallback={
          <div>
            <p style={{ "margin-bottom": "16px" }}>Got it. Watch your inbox.</p>
            <a
              href={STRIPE_PAYMENT_LINK}
              style={{
                display: "inline-block",
                padding: "12px 16px",
                background: "var(--accent)",
                color: "var(--bg)",
              }}
            >
              Reserve a copy with a $5 refundable deposit
            </a>
          </div>
        }
      >
        <form onSubmit={onSubmit} style={{ display: "flex", gap: "8px", "flex-wrap": "wrap" }}>
          <label style={{ flex: 1, "min-width": "240px" }}>
            <span style={{ display: "block", "margin-bottom": "8px" }}>I want this on my Mac.</span>
            <input
              type="email"
              required
              placeholder="you@domain.com"
              value={email()}
              onInput={(e) => setEmail(e.currentTarget.value)}
              style={{ width: "100%" }}
            />
          </label>
          {/* honeypot - hidden from real users, bots fill it */}
          <label style={{ position: "absolute", left: "-10000px", top: "auto", width: "1px", height: "1px", overflow: "hidden" }} aria-hidden="true">
            Company
            <input
              type="text"
              tabIndex={-1}
              autocomplete="off"
              value={company()}
              onInput={(e) => setCompany(e.currentTarget.value)}
            />
          </label>
          <button type="submit" disabled={state().kind === "submitting"}>
            {state().kind === "submitting" ? "..." : "Notify me"}
          </button>
        </form>
        <Show when={state().kind === "error"}>
          {(_) => {
            const s = state();
            return s.kind === "error" ? <p style={{ color: "var(--accent)", "margin-top": "8px" }}>{s.message}</p> : null;
          }}
        </Show>
      </Show>
    </section>
  );
};
```

The `STRIPE_PAYMENT_LINK` constant is a placeholder until Task A7 generates the live link. Search the codebase for `REPLACE_WITH_LIVE_LINK` before deploy to make sure it's been swapped.

- [ ] **Step 3: Verify dev server**

```bash
bun run --cwd apps/recto-landing dev
```

Expected: full page renders. Submitting the form fails (no API yet) - that's correct, the API arrives in Task A6.

- [ ] **Step 4: Lint and typecheck**

```bash
bun run --cwd apps/recto-landing lint
bun run --cwd apps/recto-landing typecheck
```

Both must exit 0.

- [ ] **Step 5: Commit**

```bash
git add apps/recto-landing/
git commit -m "feat(recto-landing): page content and signup form with honeypot"
```

### Task A4: OG image

**Files (in `hoatrinh.dev` repo):**
- Create: `apps/recto-landing/public/og.png` (1200x630)

- [ ] **Step 1: Generate OG image**

The fastest path: open Figma, Sketch, or any design tool. Create a 1200x630 canvas. Fill `#1A1A1A`. Add the grid pattern (24px squares, `rgba(224,224,224,0.06)`). Add "RECTO" in SF Mono Bold ~120pt centered, color `#E0E0E0`. Add "posture drift instrument for macOS" in SF Mono Regular ~36pt below in `#FF4500`. Export as PNG.

If no design tool is available, use a Node script with `@vercel/og` or `satori` to render programmatically. Keep it under 300 KB.

- [ ] **Step 2: Drop into `apps/recto-landing/public/og.png`**

```bash
ls -lh apps/recto-landing/public/og.png   # confirm exists, < 300 KB
```

- [ ] **Step 3: Commit**

```bash
git add apps/recto-landing/public/og.png
git commit -m "feat(recto-landing): OG image"
```

### Task A5: Wrangler config for Pages Function

**Files (in `hoatrinh.dev` repo):**
- Create: `apps/recto-landing/wrangler.toml`

- [ ] **Step 1: Create `apps/recto-landing/wrangler.toml`**

```toml
name = "recto-landing"
compatibility_date = "2024-12-01"
pages_build_output_dir = "dist"
```

`pages_build_output_dir` lets `wrangler pages deploy` find the build output. Functions are auto-discovered from the `functions/` directory adjacent to the project root when deployed via the Pages dashboard, but to make CLI deploys work consistently we pass `--functions=apps/recto-landing/functions` explicitly in Task A8.

- [ ] **Step 2: Commit**

```bash
git add apps/recto-landing/wrangler.toml
git commit -m "chore(recto-landing): wrangler config"
```

### Task A6: Signup Pages Function with TDD

**Files (in `hoatrinh.dev` repo):**
- Create: `apps/recto-landing/functions/api/signup.ts`
- Create: `apps/recto-landing/functions/api/_lib/rate-limit.ts`
- Create: `apps/recto-landing/functions/api/_lib/rate-limit.test.ts`
- Create: `apps/recto-landing/functions/api/signup.test.ts`
- Modify: `apps/recto-landing/package.json` (add `vitest`, `test` script, `@cloudflare/workers-types` if not already present)

- [ ] **Step 1: Add test dependencies**

```bash
cd apps/recto-landing
bun add -D vitest @cloudflare/workers-types
```

Add to `package.json` scripts:

```json
"test": "vitest run",
"test:watch": "vitest"
```

- [ ] **Step 2: Write failing rate-limit test**

Create `apps/recto-landing/functions/api/_lib/rate-limit.test.ts`:

```ts
import { describe, it, expect, beforeEach } from "vitest";
import { RateLimiter } from "./rate-limit";

describe("RateLimiter", () => {
  let limiter: RateLimiter;
  beforeEach(() => {
    limiter = new RateLimiter({ limit: 5, windowMs: 60_000 });
  });

  it("allows requests under the limit", () => {
    for (let i = 0; i < 5; i++) {
      expect(limiter.check("1.2.3.4", 0)).toBe(true);
    }
  });

  it("blocks requests over the limit within the window", () => {
    for (let i = 0; i < 5; i++) limiter.check("1.2.3.4", 0);
    expect(limiter.check("1.2.3.4", 30_000)).toBe(false);
  });

  it("resets after the window passes", () => {
    for (let i = 0; i < 5; i++) limiter.check("1.2.3.4", 0);
    expect(limiter.check("1.2.3.4", 60_001)).toBe(true);
  });

  it("tracks IPs independently", () => {
    for (let i = 0; i < 5; i++) limiter.check("1.2.3.4", 0);
    expect(limiter.check("5.6.7.8", 0)).toBe(true);
  });
});
```

- [ ] **Step 3: Run test, confirm failure**

```bash
bun run test
```

Expected: FAIL ("Cannot find module './rate-limit'").

- [ ] **Step 4: Implement `apps/recto-landing/functions/api/_lib/rate-limit.ts`**

```ts
export interface RateLimiterOptions {
  limit: number;
  windowMs: number;
}

interface Bucket {
  count: number;
  resetAt: number;
}

export class RateLimiter {
  private buckets = new Map<string, Bucket>();
  constructor(private opts: RateLimiterOptions) {}

  check(key: string, nowMs: number = Date.now()): boolean {
    const bucket = this.buckets.get(key);
    if (!bucket || nowMs >= bucket.resetAt) {
      this.buckets.set(key, { count: 1, resetAt: nowMs + this.opts.windowMs });
      return true;
    }
    if (bucket.count >= this.opts.limit) return false;
    bucket.count += 1;
    return true;
  }
}
```

- [ ] **Step 5: Run test, confirm pass**

```bash
bun run test
```

Expected: PASS, 4 tests.

- [ ] **Step 6: Write failing signup function tests**

Create `apps/recto-landing/functions/api/signup.test.ts`:

```ts
import { describe, it, expect, vi, beforeEach } from "vitest";
import { onRequestPost, _resetRateLimiterForTests } from "./signup";

const makeReq = (body: unknown, ip = "1.2.3.4") =>
  new Request("https://recto.hoatrinh.dev/api/signup", {
    method: "POST",
    headers: { "content-type": "application/json", "cf-connecting-ip": ip },
    body: JSON.stringify(body),
  });

const makeCtx = (env: Record<string, string> = { RESEND_API_KEY: "test", RESEND_AUDIENCE_ID: "aud" }) =>
  ({ env, request: undefined as unknown as Request }) as unknown as Parameters<typeof onRequestPost>[0];

beforeEach(() => {
  _resetRateLimiterForTests();
  globalThis.fetch = vi.fn(async () => new Response("{}", { status: 200 })) as unknown as typeof fetch;
});

describe("onRequestPost /api/signup", () => {
  it("rejects missing email with 400", async () => {
    const ctx = makeCtx();
    ctx.request = makeReq({});
    const res = await onRequestPost(ctx);
    expect(res.status).toBe(400);
  });

  it("rejects honeypot with 200 ok:false (silent)", async () => {
    const ctx = makeCtx();
    ctx.request = makeReq({ email: "a@b.com", company: "spam-inc" });
    const res = await onRequestPost(ctx);
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ ok: false });
    expect(globalThis.fetch).not.toHaveBeenCalled();
  });

  it("posts to Resend on valid submission", async () => {
    const ctx = makeCtx();
    ctx.request = makeReq({ email: "a@b.com" });
    const res = await onRequestPost(ctx);
    expect(res.status).toBe(200);
    expect(await res.json()).toEqual({ ok: true });
    expect(globalThis.fetch).toHaveBeenCalledOnce();
  });

  it("rate-limits per IP after 5 requests", async () => {
    const ctx = makeCtx();
    for (let i = 0; i < 5; i++) {
      ctx.request = makeReq({ email: `a${i}@b.com` });
      await onRequestPost(ctx);
    }
    ctx.request = makeReq({ email: "blocked@b.com" });
    const res = await onRequestPost(ctx);
    expect(res.status).toBe(429);
  });
});
```

- [ ] **Step 7: Run test, confirm failure**

```bash
bun run test
```

Expected: FAIL ("Cannot find module './signup'").

- [ ] **Step 8: Implement `apps/recto-landing/functions/api/signup.ts`**

```ts
import { RateLimiter } from "./_lib/rate-limit";

interface Env {
  RESEND_API_KEY: string;
  RESEND_AUDIENCE_ID: string;
}

// Module-scoped limiter. Lives for the lifetime of the worker isolate.
// Resend free tier covers ~3000 emails/month; this validation phase targets <500 signups in 14 days.
let limiter = new RateLimiter({ limit: 5, windowMs: 60_000 });

export const _resetRateLimiterForTests = () => {
  limiter = new RateLimiter({ limit: 5, windowMs: 60_000 });
};

export const onRequestPost: PagesFunction<Env> = async (ctx) => {
  const ip = ctx.request.headers.get("cf-connecting-ip") ?? "unknown";
  if (!limiter.check(ip)) {
    return new Response(JSON.stringify({ ok: false, error: "rate_limited" }), {
      status: 429,
      headers: { "content-type": "application/json" },
    });
  }

  let body: { email?: string; company?: string };
  try {
    body = await ctx.request.json();
  } catch {
    return new Response(JSON.stringify({ ok: false, error: "bad_json" }), {
      status: 400,
      headers: { "content-type": "application/json" },
    });
  }

  // Honeypot: any non-empty value means it's a bot. Return 200 silently so they don't retry.
  if (body.company && body.company.length > 0) {
    return new Response(JSON.stringify({ ok: false }), {
      status: 200,
      headers: { "content-type": "application/json" },
    });
  }

  const email = body.email?.trim();
  if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return new Response(JSON.stringify({ ok: false, error: "bad_email" }), {
      status: 400,
      headers: { "content-type": "application/json" },
    });
  }

  const resendRes = await fetch(
    `https://api.resend.com/audiences/${ctx.env.RESEND_AUDIENCE_ID}/contacts`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${ctx.env.RESEND_API_KEY}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({ email, unsubscribed: false }),
    },
  );

  if (!resendRes.ok && resendRes.status !== 409 /* already subscribed */) {
    return new Response(JSON.stringify({ ok: false, error: "upstream" }), {
      status: 502,
      headers: { "content-type": "application/json" },
    });
  }

  return new Response(JSON.stringify({ ok: true }), {
    status: 200,
    headers: { "content-type": "application/json" },
  });
};
```

- [ ] **Step 9: Run tests, confirm all pass**

```bash
bun run test
```

Expected: PASS, 8 tests total (4 rate-limit + 4 signup).

- [ ] **Step 10: Lint and typecheck**

```bash
bun run lint
bun run typecheck
```

Both must exit 0.

- [ ] **Step 11: Commit**

```bash
git add apps/recto-landing/ ../../package.json ../../bun.lockb 2>/dev/null || true
git add apps/recto-landing/
git commit -m "feat(recto-landing): /api/signup with honeypot, rate-limit, Resend"
```

### Task A7: Generate Stripe Payment Link and wire it in

**Files (in `hoatrinh.dev` repo):**
- Modify: `apps/recto-landing/src/components/SignupForm.tsx` (replace placeholder)

- [ ] **Step 1: Create the Payment Link in Stripe dashboard**

In Stripe (live mode): Products -> Add product -> name `RECTO refundable deposit`, price $5 USD one-off. Then Payment Links -> New -> select that product -> after-payment behavior: show confirmation page with message "Thanks. We'll refund this if RECTO never ships, or apply it to your purchase if it does." Copy the resulting URL (looks like `https://buy.stripe.com/xxxxxxxxxxxx`).

- [ ] **Step 2: Replace the constant in `SignupForm.tsx`**

```ts
const STRIPE_PAYMENT_LINK = "https://buy.stripe.com/<actual-id-from-step-1>";
```

- [ ] **Step 3: Verify the placeholder is gone**

```bash
grep -r "REPLACE_WITH_LIVE_LINK" apps/recto-landing/
```

Expected: no output.

- [ ] **Step 4: Commit**

```bash
git add apps/recto-landing/src/components/SignupForm.tsx
git commit -m "feat(recto-landing): wire live Stripe Payment Link"
```

### Task A8: Cloudflare Pages project, custom domain, secrets, analytics

This task is operational, not code. Each step is a dashboard or `wrangler` action, all required before the page can go live.

- [ ] **Step 1: Create the Pages project**

In Cloudflare dashboard: Workers & Pages -> Create -> Pages -> Connect to Git -> select the `hoatrinh.dev` repo. Project name: `recto-landing`. Production branch: the branch you intend to merge to (commonly `main`). Build settings:
- Build command: `bun run --cwd apps/recto-landing build`
- Build output directory: `apps/recto-landing/dist`
- Root directory: leave blank (monorepo root)

- [ ] **Step 2: Set environment variables (Production)**

In the project's Settings -> Environment variables -> Production, add:
- `RESEND_API_KEY` (from Resend dashboard, an API key with audience write access)
- `RESEND_AUDIENCE_ID` (from Resend audience page)

Mark both as Encrypted.

- [ ] **Step 3: Attach `recto.hoatrinh.dev` custom domain**

Project -> Custom domains -> Set up a custom domain -> `recto.hoatrinh.dev`. Cloudflare adds the CNAME and provisions TLS. Wait for "Active".

- [ ] **Step 4: Enable Cloudflare Web Analytics for the domain**

Cloudflare dashboard -> Analytics & Logs -> Web Analytics -> Add a site -> hostname `recto.hoatrinh.dev`. Copy the snippet token.

- [ ] **Step 5: Wire the analytics token into `index.html`**

Replace `REPLACE_WITH_CF_ANALYTICS_TOKEN` in `apps/recto-landing/index.html` with the token from step 4.

```bash
grep -r "REPLACE_WITH_CF_ANALYTICS_TOKEN" apps/recto-landing/
```

Expected: no output after the edit.

- [ ] **Step 6: Trigger a deploy**

Push the branch and merge to the production branch. Cloudflare Pages will auto-build and deploy. Watch the build log; it must succeed.

- [ ] **Step 7: Smoke test the live site**

```bash
curl -sI https://recto.hoatrinh.dev/ | head -5
curl -s -X POST https://recto.hoatrinh.dev/api/signup \
  -H "content-type: application/json" \
  -d '{"email":"smoke-test+$(date +%s)@example.com"}'
```

Expected:
- `HTTP/2 200` for the page.
- `{"ok":true}` from the signup endpoint.

Verify the smoke-test email landed in the Resend audience. Then unsubscribe / delete it from the audience.

- [ ] **Step 8: Commit the analytics token edit**

```bash
git add apps/recto-landing/index.html
git commit -m "chore(recto-landing): wire CF Web Analytics token"
git push
```

---

## Track B - Technical Probe (this repo)

All paths in this track are relative to `/Users/kyle/Workspace/Recto`.

### Task B1: Create the Xcode project

**Files:**
- Create: `probe/RectoProbe.xcodeproj/...` (generated by Xcode)
- Create: `probe/RectoProbe/RectoProbeApp.swift`
- Create: `probe/RectoProbe/Info.plist`
- Create: `probe/.gitignore`

- [ ] **Step 1: Generate the project in Xcode**

In Xcode: File -> New -> Project -> macOS -> App. Configure:
- Product Name: `RectoProbe`
- Team: your personal team (no signing required for local runs)
- Organization Identifier: `dev.hoatrinh.recto.probe`
- Interface: SwiftUI
- Language: Swift
- Storage: None
- Include Tests: Yes (we'll use the test target for the math + logger units)

Save the project to `/Users/kyle/Workspace/Recto/probe/`. Resulting layout:

```
probe/
  RectoProbe.xcodeproj/
  RectoProbe/
    RectoProbeApp.swift
    ContentView.swift
    Assets.xcassets/
    Info.plist (or generated)
  RectoProbeTests/
    RectoProbeTests.swift
```

- [ ] **Step 2: Set deployment target to macOS 13**

Project -> RectoProbe target -> General -> Minimum Deployments -> macOS 13.0.

- [ ] **Step 3: Add `NSCameraUsageDescription` to `Info.plist`**

If the project uses a generated Info.plist, target -> Info -> Custom macOS Application Target Properties -> add:
- Key: `Privacy - Camera Usage Description` (`NSCameraUsageDescription`)
- Value: `RECTO Probe samples the front camera to measure posture drift on-device. No frames are stored or sent.`

If a literal `Info.plist` file exists, add:

```xml
<key>NSCameraUsageDescription</key>
<string>RECTO Probe samples the front camera to measure posture drift on-device. No frames are stored or sent.</string>
```

- [ ] **Step 4: Create `probe/.gitignore`**

```
xcuserdata/
*.xcworkspace/xcuserdata/
DerivedData/
build/
.DS_Store
```

- [ ] **Step 5: Verify build**

In Xcode: Cmd+B. Expected: build succeeds.

- [ ] **Step 6: Commit**

```bash
git add probe/
git commit -m "feat(probe): scaffold RectoProbe Xcode project"
```

### Task B2: Capture pipeline (camera + Vision body pose)

**Files:**
- Create: `probe/RectoProbe/Capture/CameraSession.swift`
- Create: `probe/RectoProbe/Capture/PoseDetector.swift`
- Modify: `probe/RectoProbe/ContentView.swift`

- [ ] **Step 1: Create `probe/RectoProbe/Capture/CameraSession.swift`**

```swift
import AVFoundation
import CoreImage

final class CameraSession: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "dev.hoatrinh.recto.probe.capture")
    private let output = AVCaptureVideoDataOutput()

    /// Called off the main actor on the capture queue.
    var onSampleBuffer: ((CMSampleBuffer) -> Void)?

    func start() {
        queue.async { [weak self] in
            guard let self else { return }
            guard !self.session.isRunning else { return }
            self.configureIfNeeded()
            self.session.startRunning()
        }
    }

    func stop() {
        queue.async { [weak self] in self?.session.stopRunning() }
    }

    private var configured = false
    private func configureIfNeeded() {
        guard !configured else { return }
        configured = true

        session.beginConfiguration()
        session.sessionPreset = .vga640x480

        guard
            let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
            let input = try? AVCaptureDeviceInput(device: device),
            session.canAddInput(input)
        else {
            print("CameraSession: failed to acquire front camera")
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }

        session.commitConfiguration()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        onSampleBuffer?(sampleBuffer)
    }
}
```

- [ ] **Step 2: Create `probe/RectoProbe/Capture/PoseDetector.swift`**

```swift
import CoreVideo
import Vision

struct PoseObservation {
    /// Normalized image-coordinate landmarks we care about.
    let nose: CGPoint?
    let leftShoulder: CGPoint?
    let rightShoulder: CGPoint?
    /// Min joint confidence across the three above (0...1). Missing landmark = 0.
    let minConfidence: Float
}

final class PoseDetector {
    private let request = VNDetectHumanBodyPoseRequest()

    /// Synchronous; call from a background queue. Returns nil if no body detected.
    func detect(on pixelBuffer: CVPixelBuffer) -> PoseObservation? {
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        guard let obs = request.results?.first as? VNHumanBodyPoseObservation else { return nil }
        let nose = try? obs.recognizedPoint(.nose)
        let ls = try? obs.recognizedPoint(.leftShoulder)
        let rs = try? obs.recognizedPoint(.rightShoulder)

        let confidences = [nose?.confidence ?? 0, ls?.confidence ?? 0, rs?.confidence ?? 0]
        let minConf = confidences.min() ?? 0

        return PoseObservation(
            nose: nose.map { CGPoint(x: $0.location.x, y: $0.location.y) },
            leftShoulder: ls.map { CGPoint(x: $0.location.x, y: $0.location.y) },
            rightShoulder: rs.map { CGPoint(x: $0.location.x, y: $0.location.y) },
            minConfidence: minConf
        )
    }
}
```

- [ ] **Step 3: Wire camera + detector into `ContentView.swift`**

```swift
import SwiftUI
import AVFoundation
import CoreImage

struct ContentView: View {
    @StateObject private var vm = ProbeViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("RECTO Probe").font(.system(.title, design: .monospaced))
            HStack {
                Text("Drift").font(.system(.body, design: .monospaced))
                Text(String(format: "%.1f%%", vm.driftPct))
                    .font(.system(.title, design: .monospaced))
                    .foregroundStyle(.orange)
            }
            HStack {
                Text("Confidence").font(.system(.body, design: .monospaced))
                Text(vm.confidence.label)
                    .font(.system(.body, design: .monospaced))
            }
            Button(vm.hasBaseline ? "Reset Baseline (B)" : "Set Baseline (B)") {
                vm.setBaseline()
            }
            Spacer()
        }
        .padding(24)
        .frame(minWidth: 360, minHeight: 240)
        .onAppear { vm.start() }
        .onDisappear { vm.stop() }
        .background(KeyCatcher(onKey: vm.handleKey))
    }
}

/// NSViewRepresentable that catches keyDown events to wire the B/S/R/L hotkeys.
struct KeyCatcher: NSViewRepresentable {
    let onKey: (String) -> Void
    func makeNSView(context: Context) -> NSView {
        let v = KeyView()
        v.onKey = onKey
        DispatchQueue.main.async { v.window?.makeFirstResponder(v) }
        return v
    }
    func updateNSView(_ nsView: NSView, context: Context) {}

    final class KeyView: NSView {
        var onKey: ((String) -> Void)?
        override var acceptsFirstResponder: Bool { true }
        override func keyDown(with event: NSEvent) {
            if let chars = event.charactersIgnoringModifiers?.uppercased() {
                onKey?(chars)
            }
        }
    }
}
```

`ProbeViewModel`, `vm.driftPct`, `vm.confidence`, `vm.handleKey`, etc. are added in Task B3 and B4. Build will fail until then; that's expected.

- [ ] **Step 4: Commit (build will be red until B4 lands; that's fine, this is incremental)**

```bash
git add probe/RectoProbe/Capture probe/RectoProbe/ContentView.swift
git commit -m "feat(probe): camera capture + Vision pose detector + view shell"
```

### Task B3: Drift math with TDD

**Files:**
- Create: `probe/RectoProbe/Drift/DriftCalculator.swift`
- Create: `probe/RectoProbeTests/DriftCalculatorTests.swift`

- [ ] **Step 1: Write the failing test**

`probe/RectoProbeTests/DriftCalculatorTests.swift`:

```swift
import XCTest
@testable import RectoProbe

final class DriftCalculatorTests: XCTestCase {

    func testReturnsZeroWhenAtBaseline() {
        let calc = DriftCalculator(alpha: 1.0) // no smoothing for the test
        let baseline = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.7),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        calc.setBaseline(baseline)
        let drift = calc.update(with: baseline)
        XCTAssertEqual(drift, 0.0, accuracy: 0.01)
    }

    func testIncreasesAsNoseDropsRelativeToShoulders() {
        let calc = DriftCalculator(alpha: 1.0)
        let baseline = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.8),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        calc.setBaseline(baseline)
        // Slouched: nose closer to shoulder line.
        let slouched = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.6),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        let drift = calc.update(with: slouched)
        XCTAssertGreaterThan(drift, 30.0, "Significant slouch should produce noticeable drift %")
    }

    func testReturnsZeroWhenNoBaselineSet() {
        let calc = DriftCalculator(alpha: 1.0)
        let obs = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.7),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        XCTAssertEqual(calc.update(with: obs), 0.0)
    }

    func testEMA_smoothsTowardNewValue() {
        let calc = DriftCalculator(alpha: 0.5)
        let baseline = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.8),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        calc.setBaseline(baseline)
        let slouched = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.6),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        let first = calc.update(with: slouched)
        let second = calc.update(with: slouched)
        XCTAssertGreaterThan(second, first, "EMA should approach the steady-state value")
    }

    func testReturnsLastSmoothedWhenLandmarksMissing() {
        let calc = DriftCalculator(alpha: 1.0)
        let baseline = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.8),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        calc.setBaseline(baseline)
        let slouched = PoseObservation(
            nose: CGPoint(x: 0.5, y: 0.6),
            leftShoulder: CGPoint(x: 0.4, y: 0.5),
            rightShoulder: CGPoint(x: 0.6, y: 0.5),
            minConfidence: 0.9
        )
        let prior = calc.update(with: slouched)
        let missing = PoseObservation(nose: nil, leftShoulder: nil, rightShoulder: nil, minConfidence: 0.0)
        let after = calc.update(with: missing)
        XCTAssertEqual(after, prior, accuracy: 0.001)
    }
}
```

- [ ] **Step 2: Run tests, confirm failure**

In Xcode: Cmd+U. Expected: build fails ("Cannot find 'DriftCalculator'").

- [ ] **Step 3: Implement `probe/RectoProbe/Drift/DriftCalculator.swift`**

```swift
import CoreGraphics

/// Computes drift % from posture observations using a simple "nose drop" metric:
/// d = (baseline_nose_y - nose_y) / baseline_shoulder_to_nose_distance, expressed as a percent.
/// Positive = slouched (nose closer to shoulder line). Capped to [-100, 100].
final class DriftCalculator {
    private let alpha: Double  // EMA smoothing factor in (0, 1]; 1 = no smoothing.
    private var baseline: PoseObservation?
    private var smoothed: Double = 0.0

    init(alpha: Double = 0.3) {
        precondition(alpha > 0 && alpha <= 1, "alpha must be in (0, 1]")
        self.alpha = alpha
    }

    func setBaseline(_ obs: PoseObservation) {
        baseline = obs
        smoothed = 0.0
    }

    func reset() {
        baseline = nil
        smoothed = 0.0
    }

    /// Returns the smoothed drift % (positive = slouched). Returns 0 if no baseline yet.
    /// Returns the previous smoothed value if the current observation lacks the required landmarks.
    func update(with obs: PoseObservation) -> Double {
        guard let baseline else { return 0.0 }
        guard
            let bn = baseline.nose, let bls = baseline.leftShoulder, let brs = baseline.rightShoulder,
            let n = obs.nose, let ls = obs.leftShoulder, let rs = obs.rightShoulder
        else {
            return smoothed
        }

        let baselineShoulderY = (bls.y + brs.y) / 2.0
        let baselineDistance = abs(bn.y - baselineShoulderY)
        guard baselineDistance > 1e-4 else { return smoothed }

        let currentShoulderY = (ls.y + rs.y) / 2.0
        let currentDistance = abs(n.y - currentShoulderY)

        // Drift: how much shorter the nose-to-shoulder vector got, as % of baseline.
        let raw = (Double(baselineDistance) - Double(currentDistance)) / Double(baselineDistance) * 100.0
        let clamped = max(-100.0, min(100.0, raw))
        smoothed = alpha * clamped + (1.0 - alpha) * smoothed
        return smoothed
    }
}
```

- [ ] **Step 4: Run tests, confirm pass**

In Xcode: Cmd+U. Expected: 5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add probe/RectoProbe/Drift probe/RectoProbeTests
git commit -m "feat(probe): drift calculator with EMA smoothing + tests"
```

### Task B4: CSV logger with TDD, plus the `ProbeViewModel` that ties it all together

**Files:**
- Create: `probe/RectoProbe/Logging/CSVLogger.swift`
- Create: `probe/RectoProbeTests/CSVLoggerTests.swift`
- Create: `probe/RectoProbe/ProbeViewModel.swift`
- Create: `probe/RectoProbe/Confidence.swift`

- [ ] **Step 1: Write failing CSVLogger test**

`probe/RectoProbeTests/CSVLoggerTests.swift`:

```swift
import XCTest
@testable import RectoProbe

final class CSVLoggerTests: XCTestCase {
    private var tmpURL: URL!

    override func setUp() {
        tmpURL = FileManager.default.temporaryDirectory.appendingPathComponent("probe-test-\(UUID()).csv")
    }
    override func tearDown() {
        try? FileManager.default.removeItem(at: tmpURL)
    }

    func testWritesHeaderOnFirstAppend() throws {
        let logger = try CSVLogger(fileURL: tmpURL)
        logger.append(tMs: 0, driftPct: 0.0, confidence: .high, event: nil)
        logger.flush()

        let contents = try String(contentsOf: tmpURL, encoding: .utf8)
        let lines = contents.split(separator: "\n", omittingEmptySubsequences: false)
        XCTAssertEqual(lines.first, "t_ms,drift_pct,confidence,event")
    }

    func testFormatsRowsCorrectly() throws {
        let logger = try CSVLogger(fileURL: tmpURL)
        logger.append(tMs: 100, driftPct: 12.345, confidence: .med, event: nil)
        logger.append(tMs: 200, driftPct: 50.0, confidence: .low, event: "slouch_start")
        logger.flush()

        let contents = try String(contentsOf: tmpURL, encoding: .utf8)
        XCTAssertTrue(contents.contains("100,12.35,med,"), "drift should round to 2 dp; events column blank when nil")
        XCTAssertTrue(contents.contains("200,50.00,low,slouch_start"))
    }
}
```

- [ ] **Step 2: Run tests, confirm failure**

Cmd+U. Expected: build fails ("Cannot find 'CSVLogger' / 'Confidence'").

- [ ] **Step 3: Create `probe/RectoProbe/Confidence.swift`**

```swift
enum Confidence: String {
    case high, med, low

    var label: String { rawValue }

    init(min: Float) {
        switch min {
        case 0.7...:   self = .high
        case 0.4..<0.7: self = .med
        default:        self = .low
        }
    }
}
```

- [ ] **Step 4: Create `probe/RectoProbe/Logging/CSVLogger.swift`**

```swift
import Foundation

final class CSVLogger {
    private let url: URL
    private let queue = DispatchQueue(label: "dev.hoatrinh.recto.probe.csv")
    private var handle: FileHandle?
    private static let header = "t_ms,drift_pct,confidence,event\n"

    init(fileURL: URL) throws {
        self.url = fileURL
        try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: fileURL.path, contents: Self.header.data(using: .utf8))
        handle = try FileHandle(forWritingTo: fileURL)
        handle?.seekToEndOfFile()
    }

    func append(tMs: Int, driftPct: Double, confidence: Confidence, event: String?) {
        let row = String(format: "%d,%.2f,%@,%@\n", tMs, driftPct, confidence.rawValue, event ?? "")
        guard let data = row.data(using: .utf8) else { return }
        queue.async { [weak self] in self?.handle?.write(data) }
    }

    func flush() {
        queue.sync { handle?.synchronizeFile() }
    }

    deinit {
        try? handle?.close()
    }
}
```

- [ ] **Step 5: Run tests, confirm pass**

Cmd+U. Expected: 2 CSVLogger tests + 5 DriftCalculator tests pass.

- [ ] **Step 6: Create `probe/RectoProbe/ProbeViewModel.swift`**

```swift
import Foundation
import SwiftUI
import AVFoundation
import CoreVideo

@MainActor
final class ProbeViewModel: ObservableObject {
    @Published private(set) var driftPct: Double = 0.0
    @Published private(set) var confidence: Confidence = .low
    @Published private(set) var hasBaseline: Bool = false

    private let camera = CameraSession()
    private let detector = PoseDetector()
    private let drift = DriftCalculator(alpha: 0.3)
    private var logger: CSVLogger?
    private var sessionStart = Date()
    private var lastObservation: PoseObservation?
    private var pendingEvent: String?
    private let inferenceQueue = DispatchQueue(label: "dev.hoatrinh.recto.probe.inference")

    func start() {
        sessionStart = Date()
        logger = Self.makeLogger()
        camera.onSampleBuffer = { [weak self] sb in self?.handleSampleBuffer(sb) }
        camera.start()
    }

    func stop() {
        camera.stop()
        logger?.flush()
        logger = nil
    }

    func setBaseline() {
        guard let obs = lastObservation else { return }
        drift.setBaseline(obs)
        hasBaseline = true
        pendingEvent = "baseline_set"
    }

    /// Hotkey dispatcher. Called from KeyCatcher.
    func handleKey(_ key: String) {
        switch key {
        case "B": setBaseline()
        case "S": pendingEvent = "slouch_start"
        case "R": pendingEvent = "recover_start"
        case "L": pendingEvent = "lighting_change"
        default: break
        }
    }

    private func handleSampleBuffer(_ sb: CMSampleBuffer) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sb) else { return }
        inferenceQueue.async { [weak self] in
            guard let self else { return }
            guard let obs = self.detector.detect(on: pixelBuffer) else { return }
            DispatchQueue.main.async {
                self.lastObservation = obs
                let d = self.drift.update(with: obs)
                let c = Confidence(min: obs.minConfidence)
                self.driftPct = d
                self.confidence = c
                let tMs = Int(Date().timeIntervalSince(self.sessionStart) * 1000)
                let event = self.pendingEvent
                self.pendingEvent = nil
                self.logger?.append(tMs: tMs, driftPct: d, confidence: c, event: event)
            }
        }
    }

    private static func makeLogger() -> CSVLogger? {
        // validation/probe-sessions/YYYY-MM-DD-HH-MM_<lighting>.csv
        // The repo root is the parent of the probe/ folder. Resolve via the build's known path.
        let repoRoot = URL(fileURLWithPath: "/Users/kyle/Workspace/Recto")
        let dir = repoRoot.appendingPathComponent("validation/probe-sessions")
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HH-mm"
        let stamp = formatter.string(from: Date())
        // Lighting label is set by the operator via env var; default is "unspecified".
        let lighting = ProcessInfo.processInfo.environment["RECTO_PROBE_LIGHTING"] ?? "unspecified"
        let url = dir.appendingPathComponent("\(stamp)_\(lighting).csv")
        return try? CSVLogger(fileURL: url)
    }
}
```

The repo-root path is hardcoded because the probe is run from Xcode by the author and the validation directory must end up in this specific repo. If the engineer is not the author, they should change this constant to their checkout path or set an env var. This is acceptable hardcoding for a single-author validation tool; do not abstract it.

- [ ] **Step 7: Build and run**

Cmd+R. Expected: app window opens, camera permission dialog fires once, app shows live drift number reacting to body motion. Press B to set baseline; the drift should drop to ~0 immediately.

- [ ] **Step 8: Commit**

```bash
git add probe/RectoProbe probe/RectoProbeTests
git commit -m "feat(probe): CSV logger, view model, hotkey wiring, end-to-end pipeline"
```

### Task B5: Per-session report generator script

**Files:**
- Create: `probe/scripts/analyze-session.swift`

This is a `swift` script that reads a CSV from `validation/probe-sessions/` and emits the matching Markdown report into `validation/probe-reports/` with the four success-criterion metrics computed.

- [ ] **Step 1: Create `probe/scripts/analyze-session.swift`**

```swift
#!/usr/bin/env swift
import Foundation

// Usage: swift probe/scripts/analyze-session.swift validation/probe-sessions/<file>.csv
guard CommandLine.arguments.count == 2 else {
    print("Usage: analyze-session.swift <csv-path>")
    exit(2)
}
let csvPath = CommandLine.arguments[1]
let csvURL = URL(fileURLWithPath: csvPath)
guard let raw = try? String(contentsOf: csvURL, encoding: .utf8) else {
    print("Cannot read \(csvPath)")
    exit(1)
}

struct Row { let tMs: Int; let drift: Double; let conf: String; let event: String }
let rows: [Row] = raw.split(separator: "\n").dropFirst().compactMap { line in
    let cols = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
    guard cols.count == 4, let t = Int(cols[0]), let d = Double(cols[1]) else { return nil }
    return Row(tMs: t, drift: d, conf: cols[2], event: cols[3])
}

func stdDev(_ xs: [Double]) -> Double {
    guard !xs.isEmpty else { return 0 }
    let m = xs.reduce(0, +) / Double(xs.count)
    let v = xs.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(xs.count)
    return v.squareRoot()
}

// 1. Stillness: find the longest 60s window with no events; report drift std-dev.
var stillnessStdDev: Double = .nan
let windowMs = 60_000
var bestSpan: (start: Int, end: Int)? = nil
var spanStart = 0
for (i, r) in rows.enumerated() {
    if !r.event.isEmpty {
        let spanLen = (rows[i-1].tMs) - rows[spanStart].tMs
        let prevLen = bestSpan.map { $0.end - $0.start } ?? 0
        if spanLen > prevLen { bestSpan = (rows[spanStart].tMs, rows[i-1].tMs) }
        spanStart = i + 1
    }
}
// also consider the tail
if spanStart < rows.count {
    let spanLen = rows.last!.tMs - rows[spanStart].tMs
    let prevLen = bestSpan.map { $0.end - $0.start } ?? 0
    if spanLen > prevLen { bestSpan = (rows[spanStart].tMs, rows.last!.tMs) }
}
if let bs = bestSpan, bs.end - bs.start >= windowMs {
    let drifts = rows.filter { $0.tMs >= bs.start && $0.tMs <= bs.start + windowMs }.map(\.drift)
    stillnessStdDev = stdDev(drifts)
}

// 2. Reactivity: for each slouch_start event, drift Δ ≥ 10% within 1s after.
let slouchEvents = rows.enumerated().filter { $0.element.event == "slouch_start" }
let reactivityHits = slouchEvents.filter { (idx, r) in
    let baseline = r.drift
    let window = rows.filter { $0.tMs >= r.tMs && $0.tMs <= r.tMs + 1000 }
    return window.contains { abs($0.drift - baseline) >= 10.0 }
}.count
let reactivityRate = slouchEvents.isEmpty ? 0.0 : Double(reactivityHits) / Double(slouchEvents.count)

// 3. Recovery: for each recover_start event, drift back within 5% of nearest baseline_set drift, within 2s.
let baselineEvent = rows.first(where: { $0.event == "baseline_set" })
let recoveryEvents = rows.enumerated().filter { $0.element.event == "recover_start" }
let recoveryHits = recoveryEvents.filter { (_, r) in
    guard let b = baselineEvent else { return false }
    let window = rows.filter { $0.tMs >= r.tMs && $0.tMs <= r.tMs + 2000 }
    return window.contains { abs($0.drift - b.drift) <= 5.0 }
}.count
let recoveryRate = recoveryEvents.isEmpty ? 0.0 : Double(recoveryHits) / Double(recoveryEvents.count)

// 4. Confidence behavior (only meaningful for backlit sessions).
let lowFrac = Double(rows.filter { $0.conf == "low" }.count) / Double(max(1, rows.count))

// Report path mirrors CSV path.
let reportName = csvURL.lastPathComponent.replacingOccurrences(of: ".csv", with: ".md")
let reportURL = csvURL
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appendingPathComponent("probe-reports")
    .appendingPathComponent(reportName)

let md = """
# Probe Session: \(csvURL.lastPathComponent)

Computed by `probe/scripts/analyze-session.swift`. See `docs/supepowers/specs/RECTO_PRE_MVP_VALIDATION.md` section 5.

## Metrics

| Criterion | Value | Target | Pass |
|---|---|---|---|
| Stillness drift std-dev (longest 60s no-event window) | \(stillnessStdDev.isNaN ? "n/a (no 60s still window)" : String(format: "%.2f%%", stillnessStdDev)) | < 3% | \(stillnessStdDev < 3 ? "yes" : "no") |
| Reactivity (% of slouch_start events with Δ≥10% within 1s) | \(String(format: "%.0f%% (%d/%d)", reactivityRate * 100, reactivityHits, slouchEvents.count)) | ≥ 80% | \(reactivityRate >= 0.8 ? "yes" : "no") |
| Recovery (% of recover_start events back within 5% of baseline within 2s) | \(String(format: "%.0f%% (%d/%d)", recoveryRate * 100, recoveryHits, recoveryEvents.count)) | ≥ 80% | \(recoveryRate >= 0.8 ? "yes" : "no") |
| Confidence low-fraction (relevant for backlit) | \(String(format: "%.0f%%", lowFrac * 100)) | ≥ 30% in backlit | manual |

## Observations

(Author fills in: anomalies, framing notes, lighting notes, anything to revisit.)
"""

try md.write(to: reportURL, atomically: true, encoding: .utf8)
print("Wrote \(reportURL.path)")
```

- [ ] **Step 2: Make it executable and smoke-test on a stub CSV**

```bash
chmod +x probe/scripts/analyze-session.swift
mkdir -p validation/probe-sessions validation/probe-reports
cat > validation/probe-sessions/2026-01-01-09-00_morning.csv <<'EOF'
t_ms,drift_pct,confidence,event
0,0.00,high,baseline_set
500,0.50,high,
1000,0.40,high,
60500,0.30,high,
60600,15.00,high,slouch_start
60900,18.00,high,
61500,2.00,high,recover_start
63000,1.00,high,
EOF
swift probe/scripts/analyze-session.swift validation/probe-sessions/2026-01-01-09-00_morning.csv
cat validation/probe-reports/2026-01-01-09-00_morning.md
```

Expected: report file is created with stillness/reactivity/recovery values. Delete the stub CSV and report afterwards.

```bash
rm validation/probe-sessions/2026-01-01-09-00_morning.csv validation/probe-reports/2026-01-01-09-00_morning.md
```

- [ ] **Step 3: Commit**

```bash
git add probe/scripts/analyze-session.swift
git commit -m "feat(probe): session analyzer script for quantitative criteria"
```

### Task B6: Run the three observation sessions and the demo recording

This task is operational. It's blocked on B1-B5 being green. Each session is ~30 minutes. The author runs all three.

- [ ] **Step 1: Morning natural-light session**

```bash
RECTO_PROBE_LIGHTING=morning open probe/RectoProbe.xcodeproj
```

In Xcode: Cmd+R. Sit at desk, press `B` once normal posture is set. Run for ~30 minutes. Mark ≥10 cycles: each cycle = press `S`, slouch for 5-10s, press `R`, recover. Quit the app cleanly so the CSV flushes.

- [ ] **Step 2: Generate morning report**

```bash
ls validation/probe-sessions/  # find today's morning csv
swift probe/scripts/analyze-session.swift validation/probe-sessions/<the-file>.csv
```

Open the generated report and fill in the Observations section.

- [ ] **Step 3: Overhead artificial-light session**

Repeat step 1 with `RECTO_PROBE_LIGHTING=overhead` under typical room lighting at night. ≥10 cycles. Quit cleanly. Run analyzer. Fill observations.

- [ ] **Step 4: Backlit session**

Repeat with `RECTO_PROBE_LIGHTING=backlit` with a window or bright light source behind you. ≥10 cycles, plus several `L` markers when lighting noticeably shifts. Quit cleanly. Run analyzer. Fill observations - especially confidence behavior.

- [ ] **Step 5: Record the demo video**

Pick the better of morning or overhead. Open QuickTime Player -> File -> New Screen Recording. Record a single continuous 60s take with ≥3 slouch/recover cycles, drift visibly reacting within 1s each, confidence label staying at `med` or `high`. If any cycle is sloppy, re-record. Save to `validation/demo-video.mov`.

If after ~1 hour of attempts you cannot get a clean take that meets all five conditions in section 5's "stable demo video" definition, STOP. Do not proceed to the concept post. Report back with the best CSV/report and discuss whether to retune (more smoothing, face-only mode, different landmark choice) or shelve.

- [ ] **Step 6: Commit session artifacts**

```bash
git add validation/probe-sessions/ validation/probe-reports/
git commit -m "chore(validation): three probe sessions + reports"
# Demo video may be too large for git; either git-lfs it or store outside the repo and link from the concept post.
```

If the video is < 50 MB, commit it directly. Otherwise leave it out of git and note its location in `validation/README.md`.

---

## Track A and B Wrap-Up

After Track A is deployed and Track B has a passing demo video, the operator runs the concept post (spec section 4) and starts maintaining `validation/sentiment-tally.md` as comments arrive. After 14 days, write `validation/gate-evaluation.md` per the template scaffolded in Task C1.

These are operational steps, not implementation tasks, and don't need their own checkboxes here. The spec covers them.

---

## Self-Review

Done after writing this plan, against the spec. Findings and inline fixes (already applied above):

**Spec coverage check:**
- §0 Execution locations -> Track A/B/C split mirrors it. ✓
- §3 Landing (hosting, code location, stack, hosting setup, content, visual identity, email capture, $5 deposit, build constraints) -> Tasks A1-A8. ✓
- §4 Concept post + sentiment tally -> Task C1 scaffolds the tally; the post itself is operational and called out in the wrap-up. ✓
- §5 Probe (scope, deliberately omitted, pipeline targets, logging, success criteria, demo video, timebox) -> Tasks B1-B6. ✓
- §6 Gates -> Task C1 scaffolds `gate-evaluation.md`; gate eval itself is operational and called out in the wrap-up. ✓
- §7 Hosting decision -> reflected in A8 (custom domain `recto.hoatrinh.dev`). ✓
- §8 Deliverables checklist -> every item maps to a task: signups (A6, A8), deposit (A7), CSV logger (B4), hotkey markers (B4), 3 sessions/reports (B6), demo video (B6), sentiment tally (C1), gate-evaluation (C1). ✓
- §9 Out-of-scope -> none of the menu bar / popover / settings work appears in any task. ✓

**Placeholder scan:**
- `REPLACE_WITH_CF_ANALYTICS_TOKEN` and `REPLACE_WITH_LIVE_LINK` are intentional, paired with explicit resolution tasks (A8 and A7) that grep for them. Acceptable.
- The OG image generation (A4) leaves the design tool choice open. That's a real choice, not a placeholder; the constraints (size, palette, content) are concrete.
- The Resend audience setup happens implicitly via env vars in A8. No separate "create Resend account" step. Adding now: assumed prerequisite; if missing, the engineer creates a Resend account and audience before A8 step 2.

**Type consistency:**
- `PoseObservation` shape (nose, leftShoulder, rightShoulder, minConfidence) is identical across PoseDetector, DriftCalculator, and DriftCalculatorTests. ✓
- `Confidence` enum cases (high/med/low) are identical across CSVLogger usage, ProbeViewModel publishing, and ContentView display. ✓
- `CSVLogger` API (`init(fileURL:)`, `append(tMs:driftPct:confidence:event:)`, `flush()`) is the same in tests and in ProbeViewModel. ✓
- ProbeViewModel.handleKey switches on uppercase strings; KeyCatcher uppercases before dispatch. ✓
- `_resetRateLimiterForTests` is exported from `signup.ts` and imported by `signup.test.ts`. ✓

No further inline fixes required.
