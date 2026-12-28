#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Supply a Godot 4.4.1 executable and matching official export templates.
godot_bin=${GODOT_BIN:-godot}
mkdir -p dist/run
"$godot_bin" --headless --path game --script "$PWD/scripts/boot_logo.gd"
"$godot_bin" --headless --path game --import
"$godot_bin" --headless --path game --export-release Web
cp web/hosting.htaccess dist/run/.htaccess
python3 scripts/web_packs.py
