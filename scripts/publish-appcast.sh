#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="${1:?usage: publish-appcast.sh <version>}"
KEY_ACCOUNT="${SPARKLE_KEY_ACCOUNT:-recto}"
RELEASE_DIR="${REPO_ROOT}/build/Release"
UPDATES_DIR="${REPO_ROOT}/build/appcast"
ZIP_FILE="${RELEASE_DIR}/Recto-${VERSION}.zip"

if [[ ! -f "${ZIP_FILE}" ]]; then
  echo "error: ${ZIP_FILE} not found. Run scripts/package.sh ${VERSION} first." >&2
  exit 1
fi

mkdir -p "${UPDATES_DIR}"
cp "${ZIP_FILE}" "${UPDATES_DIR}/"

GENERATE_APPCAST_TOOL="$(${REPO_ROOT}/scripts/build-sparkle-tool.sh generate_appcast)"

"${GENERATE_APPCAST_TOOL}" \
  --account "${KEY_ACCOUNT}" \
  --download-url-prefix "https://github.com/mrth2/Recto/releases/download/v${VERSION}" \
  -o "${UPDATES_DIR}/appcast.xml" \
  "${UPDATES_DIR}"

echo "Generated appcast at ${UPDATES_DIR}/appcast.xml"
