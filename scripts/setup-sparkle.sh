#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INFO_PLIST="${REPO_ROOT}/Recto/Info.plist"
KEY_ACCOUNT="${SPARKLE_KEY_ACCOUNT:-recto}"

GENERATE_KEYS_TOOL="$(${REPO_ROOT}/scripts/build-sparkle-tool.sh generate_keys)"
PUBLIC_KEY="$(${GENERATE_KEYS_TOOL} --account "${KEY_ACCOUNT}" -p 2>/dev/null || true)"

if [[ -z "${PUBLIC_KEY}" ]]; then
  ${GENERATE_KEYS_TOOL} --account "${KEY_ACCOUNT}" >/tmp/recto-generate-keys.txt
  PUBLIC_KEY="$(${GENERATE_KEYS_TOOL} --account "${KEY_ACCOUNT}" -p)"
fi

/usr/libexec/PlistBuddy -c "Set :SUPublicEDKey ${PUBLIC_KEY}" "${INFO_PLIST}"

echo "Configured SUPublicEDKey for account '${KEY_ACCOUNT}'"
echo "Public key: ${PUBLIC_KEY}"
