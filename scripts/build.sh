#!/usr/bin/env bash
# Build Recto.app via xcodebuild and ad-hoc sign it
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${REPO_ROOT}/build"
SIGN_IDENTITY="${RECTO_SIGN_IDENTITY:--}"

echo "==> Resolving packages..."
xcodebuild -resolvePackageDependencies \
  -project "${REPO_ROOT}/Recto.xcodeproj" \
  -clonedSourcePackagesDirPath "${BUILD_DIR}/SourcePackages" \
  -quiet

echo "==> Building Recto.app..."
xcodebuild build \
  -project "${REPO_ROOT}/Recto.xcodeproj" \
  -scheme Recto \
  -configuration Release \
  -derivedDataPath "${BUILD_DIR}/DerivedData" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="${SIGN_IDENTITY}" \
  CODE_SIGNING_ALLOWED=YES \
  -quiet

APP_PATH=$(find "${BUILD_DIR}/DerivedData" -name "Recto.app" -maxdepth 6 | head -1)

if [[ -z "${APP_PATH}" ]]; then
  echo "error: Recto.app not found after build" >&2
  exit 1
fi

# Copy to a predictable output location
mkdir -p "${BUILD_DIR}/Release"
rm -rf "${BUILD_DIR}/Release/Recto.app"
cp -R "${APP_PATH}" "${BUILD_DIR}/Release/Recto.app"

echo "==> Verifying signature..."
codesign --force --deep --sign "${SIGN_IDENTITY}" "${BUILD_DIR}/Release/Recto.app"
codesign --verify --deep --strict "${BUILD_DIR}/Release/Recto.app"

echo "==> Built: ${BUILD_DIR}/Release/Recto.app"
