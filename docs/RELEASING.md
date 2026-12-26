# RaceItUp release guide

RaceItUp checks the latest stable GitHub release for a small signed file named `RaceItUp-update.json`. The [updater](../game/src/updater.gd) only accepts a numeric, newer major.minor.patch version and the filename compiled for the current OS. It downloads that version's asset only after confirmation. The signed description supplies its expected length and SHA-256. The embedded public key verifies the signature. A changed package or description fails validation.

## Prepare a release

1. Update the version together in game/project.godot, game/export_presets.cfg, scripts/windows.nsi, tests/package_smoke.gd and the README. Use a fresh version for each release.
2. On macOS run `./scripts/setup.sh test`, `./scripts/setup.sh verify` and `./scripts/setup.sh build` to provision the pinned Godot editor and export templates. Setup also fetches the checksum-pinned FMOD bindings and runtime. Confirm distribution coverage for each release and keep the library files beside the executable on Windows and Linux. Install NSIS 3 and 7-Zip on the build host. Make sure makensis and 7zz are on PATH.
3. Run `./scripts/package_desktop.sh`. Use a fresh output directory. The packaging script exports from isolated staging folders, keeps local saves out of the downloads, verifies the Mac signature and checks the Windows payload when 7zz is present.
4. Commit the reviewed source. Create the source archive, sign the manifest and check the results using the commands below. Only a release maintainer with the matching private key can sign official updates. Keep that file outside the checkout and back it up privately. The default signing location is `~/.config/raceitup/release.pem`. Set `RACEITUP_SIGNING_KEY` to use another secure location. Only the public key is included in the repository.
5. Test the three installers on their respective platforms. Use a disposable writable installation for upgrade tests. Keep ordinary players' saves out of the tests.

```sh
version=0.8.2
out="dist/$version"
git archive --format=zip --prefix=RaceItUp/ -o "$out/RaceItUp-Source.zip" HEAD
python3 scripts/sign_update.py "$out" "$version"
.tools/Godot.app/Contents/MacOS/Godot --headless --path game --script ../tests/update_checks.gd -- "$PWD/$out/RaceItUp-update.json"
(cd "$out" && shasum -a 256 RaceItUp-* >SHA256SUMS && shasum -a 256 -c SHA256SUMS)
```

## Publish on GitHub

Use tag `vMAJOR.MINOR.PATCH` matching the signed version. Upload the three platform packages, source ZIP, signed description and SHA256SUMS to the same draft. Publish as a stable latest release when the asset list is complete. Test an anonymous download and compare all digests. The signing key is separate from both Apple Developer ID and Windows publisher signing.

For a staged upgrade test, publish the signed assets as a prerelease and run the Desktop installation workflow at the candidate tag with the previous version as input. The Windows and Linux runners install that version, verify the candidate manifest, download the published package and check replacement, relaunch, saved data, camera rendering and mixer shutdown. On Mac use a disposable copy under an isolated QA home with the same signed manifest. Promote the release to latest and repeat against the public feed.

## Installation behaviour

- Before updating, the game saves the current profile. The download goes under the installation's Data/Update folder. Failure to save prevents installation.
- On Mac and Linux, a helper rechecks the archive digest, extracts to a temporary sibling, verifies the candidate and waits for the running game to close. It swaps the bundle or executable and launches the replacement. A failed swap restores the previous program. Startup failures after the OS accepts a launch require manual recovery.
- The Windows NSIS package waits for the game process, replaces the game and registers the new version before relaunching. A failed file replacement attempts rollback. The installer uses the normal per-user target. Its executable can remain in Data/Update until a later launch.
- Keep Data intact for manual repairs. For recovery, close the game, back up Data, then reinstall a known good package. If the signing key is lost, the existing client cannot authenticate releases under another key. Distribute a new trusted installer before using a replacement key.
