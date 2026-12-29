# Next release after 0.10.1

## Automatic gearbox and engine pitch

Queued for the next desktop and browser releases. The gearbox now follows the lower of the level cap and the selected maximum speed. Sixth gear engages at 80% of that cap, so the engine settles into a lower pitch before the car reaches its limit.

### Verification

- [x] Headless Godot checks passed for all five levels and nine speed settings, including Nitrox and its release. Engine pitch checks passed for all nine cars.
- [x] Headless competition, traffic recovery and cockpit checks passed.
- [ ] Listen on the browser build with audio enabled. With a 90 km/h cap and a clear road, check for sixth at 72 km/h and about 3,000 RPM at 90 km/h. With the speed setting on Full speed, engage and release Nitrox on Level 1. Check that the pitch rises and settles without another gear change.

## Engine sound

All nine engines use new exhaust, intake and gearbox loops. The exhaust leads during acceleration. The intake fades as speed reaches the limit and comes back as Nitrox builds. Nearby rivals sit lower in the mix so the player can hear their own shifts.

### Verification

- [x] Checked all 27 loops for level, loop joins and high-pitched tones with `python3 tests/engine_timbre.py` (NumPy).
- [x] Ran the headless Godot engine, contact and shutdown tests. Compared offline FMOD renders using the game's pitch and gain changes for acceleration, shifts, cruising and Nitrox.
