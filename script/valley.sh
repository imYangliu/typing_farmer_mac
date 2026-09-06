#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT_BIN="${GODOT_BIN:-$PWD/.tools/godot/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$GODOT_BIN" ]]; then
  echo "Godot 4.7.2 is required. Run ./script/setup_valley.sh or set GODOT_BIN." >&2
  exit 1
fi
# Godot may return zero after a script runtime error. Treat diagnostics as failed checks.
run_checked() {
  local check_log check_status
  check_log="$(mktemp /tmp/valley-check.XXXXXX)"
  if "$@" > "$check_log" 2>&1; then check_status=0; else check_status=$?; fi
  cat "$check_log"
  if rg -q 'SCRIPT ERROR:|^ERROR:' "$check_log"; then check_status=1; fi
  rm "$check_log"
  return "$check_status"
}
case "${1:-run}" in
  test)
    swiftc -O game/native/InputBridge.swift -o game/native/ValleyInputBridge -framework AppKit -framework ApplicationServices
    game/native/ValleyInputBridge --selftest
    "$GODOT_BIN" --headless --path game --import > /tmp/valley-import.log 2>&1
    run_checked "$GODOT_BIN" --headless --path game --script tests/state_test.gd
    run_checked "$GODOT_BIN" --headless --path game --script tests/music_test.gd
    run_checked "$GODOT_BIN" --headless --path game --script tests/sprite_test.gd
    run_checked "$GODOT_BIN" --headless --path game -- --smoke
    ;;
  package)
    swiftc -O game/native/InputBridge.swift -o game/native/ValleyInputBridge -framework AppKit -framework ApplicationServices
    "$GODOT_BIN" --headless --path game --import > /tmp/valley-import.log 2>&1
    mkdir -p dist
    "$GODOT_BIN" --headless --path game --export-release macOS "$PWD/dist/ValleyFarmer.app"
    cp game/native/ValleyInputBridge dist/ValleyFarmer.app/Contents/MacOS/ValleyInputBridge
    mkdir -p dist/ValleyFarmer.app/Contents/Resources/Licenses
    cp -R game/assets/fonts/LICENSES dist/ValleyFarmer.app/Contents/Resources/Licenses/font-components
    cp game/assets/fonts/OFL.txt dist/ValleyFarmer.app/Contents/Resources/Licenses/FusionPixel-OFL.txt
    cp game/assets/models/LICENSE-kenney-*.txt dist/ValleyFarmer.app/Contents/Resources/Licenses/
    codesign --force --sign - dist/ValleyFarmer.app/Contents/MacOS/ValleyInputBridge
    codesign --force --deep --sign - dist/ValleyFarmer.app
    codesign --verify --deep --strict dist/ValleyFarmer.app
    echo "Packaged: $PWD/dist/ValleyFarmer.app"
    ;;
  snapshot)
    "$GODOT_BIN" --path game -- --snapshot="${2:-/tmp/valley-farm.png}"
    ;;
  run)
    swiftc -O game/native/InputBridge.swift -o game/native/ValleyInputBridge -framework AppKit -framework ApplicationServices
    exec "$GODOT_BIN" --path game
    ;;
  demo)
    exec "$GODOT_BIN" --path game -- --demo
    ;;
  *) echo "Usage: $0 {run|demo|test|package|snapshot [path]}" >&2; exit 2 ;;
esac
