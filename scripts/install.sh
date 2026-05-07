#!/usr/bin/env bash
# One-command installer for Recto
# Downloads the latest release from GitHub, installs to /Applications, and opens the app.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/mrth2/Recto/main/scripts/install.sh | bash

set -euo pipefail

REPO="mrth2/Recto"
INSTALL_DIR="/Applications"
APP_NAME="Recto.app"
TMP_DIR=$(mktemp -d)

cleanup() { rm -rf "${TMP_DIR}"; }
trap cleanup EXIT

echo "==> Fetching latest Recto release..."

LATEST=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest")

DOWNLOAD_URL=$(echo "${LATEST}" | python3 -c "
import sys, json
assets = json.load(sys.stdin).get('assets', [])
zips = [a['browser_download_url'] for a in assets if a['name'].endswith('.zip')]
print(zips[0] if zips else '')
")

if [[ -z "${DOWNLOAD_URL}" ]]; then
  echo "error: No .zip asset found in the latest release." >&2
  echo "       Make sure a GitHub Release exists with a .zip attachment." >&2
  exit 1
fi

VERSION=$(echo "${LATEST}" | python3 -c "import sys,json; print(json.load(sys.stdin).get('tag_name',''))")
ZIP_FILE="${TMP_DIR}/Recto.zip"

echo "==> Downloading Recto ${VERSION}..."
curl -fsSL --progress-bar "${DOWNLOAD_URL}" -o "${ZIP_FILE}"

echo "==> Extracting..."
unzip -q "${ZIP_FILE}" -d "${TMP_DIR}"

APP_SRC=$(find "${TMP_DIR}" -name "${APP_NAME}" -maxdepth 3 | head -1)
if [[ -z "${APP_SRC}" ]]; then
  echo "error: ${APP_NAME} not found inside the downloaded archive." >&2
  exit 1
fi

DEST="${INSTALL_DIR}/${APP_NAME}"

if [[ -d "${DEST}" ]]; then
  echo "==> Removing existing installation..."
  rm -rf "${DEST}"
fi

echo "==> Installing to ${DEST}..."
cp -R "${APP_SRC}" "${DEST}"

# Remove quarantine flag so macOS doesn't block the first launch
xattr -dr com.apple.quarantine "${DEST}" 2>/dev/null || true

echo "==> Opening Recto..."
open "${DEST}"

echo ""
echo "Recto ${VERSION} installed successfully."
