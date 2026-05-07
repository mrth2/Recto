# RECTO — Posture Drift Calibration

RECTO is a macOS menu bar application that measures ergonomic drift from a user-defined baseline using on-device computer vision. It provides subtle, continuous calibration feedback without the nagging of traditional posture reminders.

## What It Does

RECTO uses Apple Vision (on-device pose estimation) to track your head and body position relative to a baseline you set. It calculates drift percentage and head angle, displaying real-time feedback through a menu bar icon. The app runs entirely locally — no data is transmitted, no images are stored.

## Features

- **Menu Bar Instrument** — Lives in the menu bar with no Dock icon
- **Baseline Calibration** — Set your ideal posture in under 30 seconds
- **Live Monitoring** — Continuous pose estimation at 10–15 Hz
- **Drift Metrics** — View drift percentage, head angle, and confidence level
- **Quick Actions** — Set baseline, pause monitoring, access settings
- **Settings** — Launch at login, auto-resume duration, drift sensitivity
- **Privacy-First** — All processing on-device, no network calls, no data storage

## Requirements

- macOS 15.0+
- Apple Silicon (M-series)
- Camera permission required

## Building

### Run locally now

```bash
bash scripts/build.sh
open build/Release/Recto.app
```

You can also open `Recto.xcodeproj` in Xcode and press `Cmd+R`.

### Install the latest released app

```bash
curl -fsSL https://raw.githubusercontent.com/mrth2/Recto/main/scripts/install.sh | bash
```

This downloads the latest GitHub Release, installs `Recto.app` into `/Applications`, and opens it.

### Local packaging

```bash
bash scripts/build.sh
bash scripts/package.sh 0.1.0
```

This produces:

- `build/Release/Recto.app`
- `build/Release/Recto-0.1.0.zip`

## Release Flow

Recto uses GitHub Releases for distribution and Sparkle for in-app updates.

### One-time setup

1. Enable GitHub Pages for the repository
2. Create a `gh-pages` branch
3. Configure Pages to publish from the `gh-pages` branch root

The release automation publishes `appcast.xml` and update archives to `https://mrth2.github.io/Recto/appcast.xml`.

### Create a release

Run the **Release** GitHub Actions workflow with:

- `version` — app version like `0.1.0`
- `build_number` — bundle build number like `1`

The workflow will:

- run tests
- build and ad-hoc sign the app
- package `Recto.app` as a zip
- configure Sparkle public key metadata
- generate `appcast.xml`
- create a GitHub Release and upload the zip
- trigger appcast publishing to `gh-pages`

## Updating

- First-time installs can use the installer script above
- Installed copies can use **Settings → Check for updates**
- Automatic update checks are managed by Sparkle inside the app

## Project Structure

```
Recto/
├── App/                    # App entry point, lifecycle, permissions
├── UI/                     # SwiftUI views (MenuBar, Popover, Settings, Onboarding, Calibration)
├── State/                 # Monitoring state machine, threshold engine
├── Sensing/               # Vision framework integration, capture session
├── Pipeline/              # Data processing (smoothing, normalization, drift calculation)
├── Persistence/           # Settings and baseline storage
└── RectoTests/            # Unit and snapshot tests

probe/                     # Technical probe for testing pose estimation
```

## Architecture

RECTO uses a pipeline architecture:

1. **Capture** — AVFoundation captures camera frames at 640×480
2. **Inference** — Apple Vision detects human body pose landmarks
3. **Processing** — Normalize landmarks, calculate drift from baseline, apply EMA smoothing
4. **Scoring** — Compute confidence based on landmark quality and variance
5. **State** — Threshold engine determines drift tier with hysteresis protection
6. **UI** — Menu bar icon and popover reflect current state

## Drift Tiers

| Tier     | Drift % | Icon State |
|----------|---------|------------|
| Neutral  | 0–5%    | Good       |
| Subtle   | 6–15%   | Warning    |
| Amber    | 16–30%  | Warning    |
| Strong   | 30%+    | Critical   |

## Privacy

- All processing happens on-device using Apple Vision
- Camera frames are processed in memory and discarded immediately
- No video, images, or biometric data are stored or transmitted
- No third-party analytics or telemetry

## License

Free during MVP. Paid tier deferred to V1.5.
