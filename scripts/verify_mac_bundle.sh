#!/bin/bash
# Godot 4.4's built-in ad hoc signer can seal the FMOD framework as a
# directory of loose resources. Apple's verifier expects nested code.
set -eu
app=${1:?Expected the local exported RaceItUp.app}
if ! codesign --verify --deep --strict "$app" 2>/dev/null; then
  # Only re-seal local ad hoc exports. Never replace a publisher's signature.
  codesign -dv "$app" 2>&1 | grep -q '^Signature=adhoc$'
  codesign --verify --deep --strict "$app/Contents/Frameworks/libGodotFmod.macos.template_release.framework"
  codesign --force --sign - --options runtime --preserve-metadata=entitlements "$app"
fi
codesign --verify --deep --strict "$app"
