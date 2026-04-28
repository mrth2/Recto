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
sparkle_public_ed_key="$(plutil -extract SUPublicEDKey raw Recto/Info.plist)"

if [[ -z "${sparkle_public_ed_key}" || "${sparkle_public_ed_key}" == "REPLACE_WITH_GENERATE_KEYS_OUTPUT" ]]; then
  echo "SUPublicEDKey is not configured. Set Recto/Info.plist SUPublicEDKey to the output from ./bin/generate_keys before running release audit." >&2
  exit 1
fi

echo "${sparkle_public_ed_key}"
