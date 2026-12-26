#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .tools
prefix=Godot_v4.4.1-stable
url=https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable
case "$(uname -s)" in
  Darwin) archive=macos.universal.zip; binary="$PWD/.tools/Godot.app/Contents/MacOS/Godot" ;;
  Linux) archive=linux.x86_64.zip; binary="$PWD/.tools/${prefix}_linux.x86_64" ;;
  *) echo 'Run this script in macOS, Linux x86_64 or WSL.'; exit 1 ;;
esac
download() {
  local suffix=$1 target=$2 expected actual
  expected=$(awk -v name="${prefix}_$suffix" '$2==name {print $1}' scripts/SHA512SUMS)
  test -n "$expected"
  if [[ ! -f $target ]]; then curl -fL --retry 3 "$url/${prefix}_$suffix" -o "$target"; fi
  actual=$(shasum -a 512 "$target" | awk '{print $1}')
  [[ "$actual" == "$expected" ]] || { echo "Checksum mismatch for $target"; exit 1; }
}
if [[ ! -x $binary ]]; then
  download "$archive" .tools/editor.zip
  unzip -oq .tools/editor.zip -d .tools
  chmod +x "$binary"
fi
if [[ ! -f .tools/templates/web_nothreads_release.zip ]]; then
  download export_templates.tpz .tools/export.tpz
  unzip -oq .tools/export.tpz templates/web_nothreads_release.zip -d .tools
fi
GODOT_BIN="$binary" bash scripts/build_web.sh
