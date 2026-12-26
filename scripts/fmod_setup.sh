#!/bin/bash
# Pinned release libraries from Utopia-Rise. SDK headers aren't vendored.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .tools game/addons
archive=.tools/fmod-6.0.1.zip
hash=d84c07a8142853a4fe4b318dcd0602e0a3827364844ac4dc3e42cad7b5e57ad2
verify_archive() {
  if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | awk '{print $1}'
}
if [[ ! -f $archive ]] || [[ $(verify_archive "$archive") != "$hash" ]]; then
  curl -fL --retry 3 https://github.com/utopia-rise/fmod-gdextension/releases/download/6.0.1-4.4.0/addons.zip -o "$archive.partial"
  [[ $(verify_archive "$archive.partial") == "$hash" ]] || exit 1
  mv "$archive.partial" "$archive"
fi
unzip -oq "$archive" 'fmod/libs/macos/*' 'fmod/libs/windows/*' 'fmod/libs/linux/*' -d game/addons
