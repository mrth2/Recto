#!/usr/bin/env bash
set -euo pipefail

if rg -n "writeFrame|saveImage|UIImagePNG|jpegData" Recto/; then
  echo "unexpected frame persistence code found"
  exit 1
fi

if rg -n "URLSession" Recto/ --glob '!Recto/**/Sparkle*'; then
  echo "unexpected network code found outside Sparkle"
  exit 1
fi

plutil -extract NSCameraUsageDescription raw Recto/Info.plist
plutil -extract SUFeedURL raw Recto/Info.plist
plutil -extract SUPublicEDKey raw Recto/Info.plist
