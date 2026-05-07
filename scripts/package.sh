#!/usr/bin/env bash
# Package build/Release/Recto.app into a zip for GitHub Releases
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RELEASE_DIR="${REPO_ROOT}/build/Release"
APP="${RELEASE_DIR}/Recto.app"

if [[ ! -d "${APP}" ]]; then
  echo "error: ${APP} not found. Run scripts/build.sh first." >&2
  exit 1
fi

VERSION="${1:-$(date +%Y%m%d)}"
ZIP_NAME="Recto-${VERSION}.zip"
ZIP_PATH="${RELEASE_DIR}/${ZIP_NAME}"

echo "==> Packaging ${ZIP_NAME}..."
cd "${RELEASE_DIR}"
ditto -c -k --sequesterRsrc --keepParent "Recto.app" "${ZIP_NAME}"

echo "==> Package: ${ZIP_PATH}"
