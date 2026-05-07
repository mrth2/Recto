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

1. Open `Recto.xcodeproj` in Xcode
2. Select the `Recto` scheme
3. Build and run (Cmd+R)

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