# RECTO Release Checklist

- Run `xcodebuild test -project Recto.xcodeproj -scheme Recto -destination 'platform=macOS'`
- Run `./scripts/audit-release.sh`
- Verify pause turns the camera LED off
- Verify denied permission opens Permission Recovery
- Verify baseline capture completes inside 30 seconds in normal light
- Verify Sparkle staging appcast offers the update
- Attach Instruments CPU and memory capture to the release PR
