#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "$0")/.."

# --- Read app name + version from pubspec.yaml ---------------------------
# Override the name with: APP_NAME=MyApp ./scripts/build_release.sh
PUBSPEC="pubspec.yaml"
PKG_NAME="$(grep -E '^name:' "$PUBSPEC" | head -1 | awk '{print $2}' | tr -d "\"'\r")"
FULL_VERSION="$(grep -E '^version:' "$PUBSPEC" | head -1 | awk '{print $2}' | tr -d "\"'\r")"
VERSION_NAME="${FULL_VERSION%%+*}"   # 1.2.3
BUILD_NUMBER="${FULL_VERSION#*+}"    # 4 (equals full string if no '+')
[[ "$BUILD_NUMBER" == "$FULL_VERSION" ]] && BUILD_NUMBER="0"

APP_NAME="${APP_NAME:-$PKG_NAME}"
BASENAME="${APP_NAME}-v${VERSION_NAME}+${BUILD_NUMBER}"

DEBUG_INFO_DIR="$PWD/build/debug-info"
DIST_DIR="dist"

echo "==> Building ${BASENAME}"

rm -rf "$DEBUG_INFO_DIR" "$DIST_DIR"
mkdir -p "$DEBUG_INFO_DIR" "$DIST_DIR"

# --- Build ----------------------------------------------------------------
# --obfuscate + --split-debug-info : smaller symbols in the AOT snapshot
# --split-per-abi                  : one slim APK per architecture
# --tree-shake-icons               : drop unused icon glyphs (default in release, explicit here)
flutter build apk --release \
  --split-per-abi \
  --target-platform android-arm,android-arm64 \
  --obfuscate \
  --split-debug-info="$DEBUG_INFO_DIR" \
  "$@"

# --- Rename outputs -------------------------------------------------------
OUT_DIR="build/app/outputs/flutter-apk"

declare -A ABI_MAP=(
  ["armeabi-v7a"]="arm32"
  ["arm64-v8a"]="arm64"
)

for abi in "${!ABI_MAP[@]}"; do
  src="${OUT_DIR}/app-${abi}-release.apk"
  dst="${DIST_DIR}/${BASENAME}-${ABI_MAP[$abi]}.apk"
  if [[ -f "$src" ]]; then
    cp "$src" "$dst"
  else
    echo "    WARNING: missing $src" >&2
  fi
done

# --- Archive debug symbols (needed to de-obfuscate crash stack traces) ----
if [[ -n "$(ls -A "$DEBUG_INFO_DIR" 2>/dev/null)" ]]; then
  tar -czf "${DIST_DIR}/${BASENAME}-debug-info.tar.gz" -C "$DEBUG_INFO_DIR" .
else
  echo "WARNING: no debug symbols found in $DEBUG_INFO_DIR" >&2
fi

echo "==> Done. Artifacts in ${DIST_DIR}/:"
ls -1 "$DIST_DIR"