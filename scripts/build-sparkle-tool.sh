#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SPARKLE_PROJECT="${REPO_ROOT}/build/SourcePackages/checkouts/Sparkle/Sparkle.xcodeproj"
TOOL_NAME="${1:?usage: build-sparkle-tool.sh <generate_keys|sign_update|generate_appcast>}"
BUILD_ROOT="${REPO_ROOT}/build/SparkleTools"

if [[ ! -d "${SPARKLE_PROJECT}" ]]; then
  echo "error: Sparkle checkout not found. Run scripts/build.sh or xcodebuild -resolvePackageDependencies first." >&2
  exit 1
fi

xcodebuild build \
  -project "${SPARKLE_PROJECT}" \
  -scheme "${TOOL_NAME}" \
  -configuration Release \
  -derivedDataPath "${BUILD_ROOT}" \
  -quiet

TOOL_PATH="${BUILD_ROOT}/Build/Products/Release/${TOOL_NAME}"

if [[ ! -x "${TOOL_PATH}" ]]; then
  echo "error: built tool not found at ${TOOL_PATH}" >&2
  exit 1
fi

printf '%s\n' "${TOOL_PATH}"
