#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash scripts/fmod_setup.sh
root=$PWD
tools=$root/.tools
mkdir -p "$tools" dist/linux
prefix=Godot_v4.4.1-stable
url=https://github.com/godotengine/godot-builds/releases/download/4.4.1-stable
case "$(uname -s)" in
  Darwin) os=macOS; editor=macos.universal.zip; exe="$tools/Godot.app/Contents/MacOS/Godot";;
  Linux) os=Linux; editor=linux.x86_64.zip; exe="$tools/${prefix}_linux.x86_64"
    [[ $(uname -m) == x86_64 ]] || { echo 'This Linux build targets x86_64.'; exit 1; };;
  *) echo "Use setup.ps1 for Windows."; exit 1;;
esac
for program in curl unzip awk; do
  command -v "$program" >/dev/null || { echo "Install $program and rerun setup."; exit 1; }
done
check_hash() {
  if command -v sha512sum >/dev/null; then sha512sum "$1"; else shasum -a 512 "$1"; fi | awk '{print $1}'
}
download() {
  local name=${prefix}_$1 path=$tools/$2 hash
  hash=$(awk -v name="$name" '$2==name { print $1 }' scripts/SHA512SUMS)
  if [[ ! -f $path ]] || [[ $(check_hash "$path") != "$hash" ]]; then
    curl -fL --retry 3 "$url/$name" -o "$path.partial"
    [[ $(check_hash "$path.partial") == "$hash" ]] || { echo "Unexpected checksum for $name"; exit 1; }
    mv "$path.partial" "$path"
  fi
}
if [[ ! -x $exe ]]; then
  download "$editor" godot.zip
  unzip -oq "$tools/godot.zip" -d "$tools"
  chmod +x "$exe"
fi
if [[ $os == Linux ]] && command -v ldd >/dev/null; then
  missing=$(ldd "$exe" | grep 'not found' || :)
  if [[ -n $missing ]]; then echo "Install these system libraries and rerun setup: $missing"; exit 1; fi
fi
"$exe" --headless --path game --import
case "${1:-install}" in
  run) exec "$exe" --path game;;
  test) exec "$exe" --headless --path game --script ../tests/simulation.gd;;
  verify) exec "$exe" --path game -- --verify;;
  build|install) ;;
  *) echo "Usage: $0 [run|test|verify|build|install]"; exit 1;;
esac
download export_templates.tpz export.tpz
unzip -oq "$tools/export.tpz" templates/macos.zip templates/linux_release.x86_64 templates/windows_release_x86_64.exe -d "$tools"
"$exe" --headless --path game --export-release "$os"
if [[ $os == macOS ]]; then bash scripts/verify_mac_bundle.sh dist/RaceItUp.app; fi
[[ ${1:-install} == install ]] || exit 0
if [[ $os == macOS ]]; then
  mkdir -p "$HOME/Applications/RaceItUp"
  ditto dist/RaceItUp.app "$HOME/Applications/RaceItUp/RaceItUp.app"
  echo "Open ~/Applications/RaceItUp/RaceItUp.app"
else
  mkdir -p "$HOME/.local/opt/RaceItUp" "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/icons"
  install -m 755 dist/linux/RaceItUp.x86_64 "$HOME/.local/opt/RaceItUp/RaceItUp.x86_64"
  install -m 755 dist/linux/*.so* "$HOME/.local/opt/RaceItUp/"
  ln -sfn "$HOME/.local/opt/RaceItUp/RaceItUp.x86_64" "$HOME/.local/bin/raceitup"
  install -m 644 game/assets/icon.svg "$HOME/.local/share/icons/raceitup.svg"
  cat > "$HOME/.local/share/applications/raceitup.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=RaceItUp
Categories=Game;
Exec="$HOME/.local/opt/RaceItUp/RaceItUp.x86_64"
Icon=$HOME/.local/share/icons/raceitup.svg
Terminal=false
DESKTOP
  echo "Run ~/.local/bin/raceitup or use your application menu."
fi
