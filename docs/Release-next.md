# Next release after 0.10.1

## Automatic gearbox and engine pitch

Queued for the next desktop and browser releases. The gearbox now follows the lower of the level cap and the selected maximum speed. Sixth gear engages at 80% of that cap, so the engine settles into a lower pitch before the car reaches its limit.

### Verification

- [x] Headless Godot checks passed for all five levels and nine speed settings, including Nitrox and its release. Engine pitch checks passed for all nine cars.
- [x] Headless competition, traffic recovery and cockpit checks passed.
- [ ] Listen on the browser build with audio enabled. With a 90 km/h cap and a clear road, check for sixth at 72 km/h and about 3,000 RPM at 90 km/h. With the speed setting on Full speed, engage and release Nitrox on Level 1. Check that the pitch rises and settles without another gear change.
