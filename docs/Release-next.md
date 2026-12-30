# Next release after 0.10.1

## Automatic gearbox and engine pitch

Queued for the next desktop and browser releases. The gearbox now follows the lower of the level cap and the selected maximum speed. Sixth gear engages at 80% of that cap, so the engine settles into a lower pitch before the car reaches its limit.

### Verification

- [x] Headless Godot checks passed for all five levels and nine speed settings, including Nitrox and its release. Engine pitch checks passed for all nine cars.
- [x] Headless competition, traffic recovery and cockpit checks passed.
- [ ] Listen on the browser build with audio enabled. With a 90 km/h cap and a clear road, check for sixth at 72 km/h and about 3,000 RPM at 90 km/h. With the speed setting on Full speed, engage and release Nitrox on Level 1. Check that the pitch rises and settles without another gear change.

## Recorded engines

All nine cars now use distinct [CC0 engine recordings](../game/assets/Engine-Recordings.txt). Garage previews, countdowns, driving and nearby opponents use the same recordings. Pitch follows the dashboard over a narrower playback range. Mechanical sounds ease off at the speed limit and return with Nitrox.

The Formula car uses a 2012 Red Bull Renault V8. The SUV uses a Ford Courier, the Scala uses a Renault 19 petrol engine and the Creta II uses an unidentified diesel car. The generic sedan recording has no model information.

### Rebuilding the sounds

Run `python3 scripts/render_engines.py` with NumPy to rebuild the 27 loops from the short source clips in `art/engines`. Only the finished WAVs and credits ship with the game. File names, two-second loop lengths and 24 kHz mono imports stay the same.

### Verification

- [x] Checked the source hashes, regenerated all 27 loops with `python3 scripts/render_engines.py --check` and checked levels, loop joins and tone with `python3 tests/engine_timbre.py`.
- [x] Ran engine, contact, audio shutdown, simulation and competition tests for both projects under headless Godot 4.4.1 WebAssembly. Compared pitch and gain through the garage rev, shifts, 90 km/h cruise, Nitrox and coasting. Checked offline FMOD renders for all nine models and two races with opponents.
- [ ] Listen in the packaged desktop game and exported browser game. Check idle, acceleration through sixth, a sustained cruise, Nitrox, coasting and a nearby opponent. Verify that model changes and muting leave no lingering engine sound.
