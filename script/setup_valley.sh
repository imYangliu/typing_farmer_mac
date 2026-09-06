#!/bin/bash
# Official pinned engine + macOS export template. Nothing runs with admin privileges.
set -euo pipefail
cd "$(dirname "$0")/.."
version=4.7.2
base="https://github.com/godotengine/godot-builds/releases/download/$version-stable"
cache="$PWD/.tools/downloads"
mkdir -p "$cache" .tools/godot
curl -fL --retry 2 "$base/SHA512-SUMS.txt" -o "$cache/SHA512-SUMS.txt"
for asset in "Godot_v$version-stable_macos.universal.zip" "Godot_v$version-stable_export_templates.tpz"; do
  if [[ ! -f "$cache/$asset" ]]; then
    curl -fL --retry 2 "$base/$asset" -o "$cache/$asset.partial"
    mv "$cache/$asset.partial" "$cache/$asset"
  fi
  (cd "$cache"; awk -v asset="$asset" '$2 == asset { print }' SHA512-SUMS.txt | shasum -a 512 -c -)
done
ditto -xk "$cache/Godot_v$version-stable_macos.universal.zip" .tools/godot
python3 - "$cache/Godot_v$version-stable_export_templates.tpz" "$version" <<'PY'
import pathlib,sys,zipfile
location=pathlib.Path.home()/'Library/Application Support/Godot/export_templates'/(sys.argv[2]+'.stable')
location.mkdir(parents=True,exist_ok=True)
with zipfile.ZipFile(sys.argv[1]) as z:
    (location/'macos.zip').write_bytes(z.read('templates/macos.zip'))
PY
.tools/godot/Godot.app/Contents/MacOS/Godot --version
