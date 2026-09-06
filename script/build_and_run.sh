#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="TypingFarmerMac"
BUNDLE_ID="${BUNDLE_ID:-com.typingfarmer.mac}"
MIN_SYSTEM_VERSION="14.0"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"

case "$MODE" in
  --package|package)
    DEFAULT_CONFIGURATION="release"
    ;;
  *)
    DEFAULT_CONFIGURATION="debug"
    ;;
esac
CONFIGURATION="${CONFIGURATION:-$DEFAULT_CONFIGURATION}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_BUNDLE="$DIST_DIR/$APP_NAME.app"
APP_CONTENTS="$APP_BUNDLE/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
APP_BINARY="$APP_MACOS/$APP_NAME"
INFO_PLIST="$APP_CONTENTS/Info.plist"

stage_app() {
  swift build -c "$CONFIGURATION"

  local build_dir
  local build_binary
  local resource_bundle
  build_dir="$(swift build -c "$CONFIGURATION" --show-bin-path)"
  build_binary="$build_dir/$APP_NAME"
  resource_bundle="$build_dir/${APP_NAME}_${APP_NAME}.bundle"

  rm -rf "$APP_BUNDLE"
  mkdir -p "$APP_MACOS" "$APP_RESOURCES"
  cp "$build_binary" "$APP_BINARY"
  chmod +x "$APP_BINARY"

  if [[ -d "$resource_bundle" ]]; then
    cp -R "$resource_bundle" "$APP_RESOURCES/$(basename "$resource_bundle")"
  else
    echo "Missing SwiftPM resource bundle: $resource_bundle" >&2
    exit 1
  fi

  cat >"$INFO_PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleName</key>
  <string>指尖农场</string>
  <key>CFBundleDisplayName</key>
  <string>指尖农场</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>3.0.0</string>
  <key>CFBundleVersion</key>
  <string>3</string>
  <key>LSMinimumSystemVersion</key>
  <string>$MIN_SYSTEM_VERSION</string>
  <key>LSUIElement</key>
  <true/>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
PLIST

  plutil -lint "$INFO_PLIST" >/dev/null
  codesign --force --deep --sign "$CODE_SIGN_IDENTITY" "$APP_BUNDLE"
  codesign --verify --deep --strict "$APP_BUNDLE"
}

open_app() {
  pkill -x "$APP_NAME" >/dev/null 2>&1 || true
  /usr/bin/open -n "$APP_BUNDLE"
}

stage_app

case "$MODE" in
  run)
    open_app
    ;;
  --package|package)
    echo "$APP_BUNDLE"
    ;;
  --debug|debug)
    lldb -- "$APP_BINARY"
    ;;
  --logs|logs)
    open_app
    /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\""
    ;;
  --telemetry|telemetry)
    open_app
    /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\""
    ;;
  --verify|verify)
    open_app
    sleep 2
    pgrep -x "$APP_NAME" >/dev/null
    ;;
  *)
    echo "usage: $0 [run|--package|--debug|--logs|--telemetry|--verify]" >&2
    exit 2
    ;;
esac
