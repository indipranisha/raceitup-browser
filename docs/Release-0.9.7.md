# RaceItUp 0.9.7 release notes

## Computer races

All five cars start with their front bumpers on the timing line. The grid number sets the initial display order. Equal finish times share a place. The five starting paths are shuffled independently of grid order. Four opponents choose their pace at setup using difficulty, distance and speed level. They reserve a gap, signal before passing, and check for cut-ins. The HUD updates position immediately and confirms an overtake after 15 stable physics ticks.

Race records use the revised grid category. The previous grid's best time and place remain visible. Solo Race and Free Roam keep their original acceleration and do not add computer racers.

## Cars, drivers and contact

- The Creta II and Renault Scala have revised Blender panels, door returns, cowl seals, wipers and fuel flaps. The Creta has deeper projector assemblies. Paint, glazing and metal shading apply throughout the garage.
- The driver wears a vented helmet with a separate visor finish. The helmet turns with steering and chassis motion. Reduced motion disables the head movement. Closed cabins keep the simpler silhouette on Low. Cockpit views add recessed vents, a rounded instrument surround, glove guards and cuff seams.
- Rivals show steering, lean, brake and passing signals, dents and repair. Distant Blender cars keep tyre silhouettes in a single batch. Bumper impacts produce spreading sparks and scrapes trail along the contact side. Spark budgets remain 18, 42 and 72 per burst on Low, Balanced and High.
- The sound mix distinguishes a slow scuff, sustained scrape, bumper impact and heavier crash. Nearby opponents change pitch as they approach and pass. A short air sound is gated by separation and relative speed. The five new effects are synthesized and stored as uncompressed 16-bit PCM for both audio backends.

## Rebuild

Use a Python environment with Blender bpy and NumPy. Run from the repository root with the Godot 4.4.1 executable on PATH.

```sh
python3 scripts/blender/pilot.py --driver-only
python3 scripts/blender/specials.py --road-only
python3 scripts/render_contacts.py
godot --headless --path game --script ../scripts/bake_models.gd -- --cars --road-only
godot --headless --path game --script ../scripts/boot_logo.gd
godot --headless --path game --import
```

Keep the checked-in WAV import settings. The engine default compression does not meet the native PCM test. Run game tests in a disposable user home. For packaged checks, put a copy of the app in that home and point RACEITUP_TEST_DATA at its isolated RaceItUp/Data directory.

## Pre-release checks

- Both source trees passed 351 competition checks, 3,620 simulation checks and 140 seeded endurance drives. The vehicle matrix rendered all 135 combinations of nine models, three tyre sizes and five cameras on the Mac build and browser source tree.
- Mac FMOD played all 20 music tracks and passed the contact audio tests. The fallback passed the same contact checks. The Mac damage test measured 1,272 bright spark pixels in the standard scene and 770 in the Low reduced-motion scene. Respawn and garage identity checks passed. The menu test isolates initial window input for two draw frames, then restores normal keyboard dispatch. Both editions passed the race, rematch and World Tour flows.
- At 1920 × 1080 on the M3 Max, the 30 fps Low and 60 fps High replays finished in the same order with identical times for all five cars. The measured averages were 29.3 and 53.9 fps with other workloads running. This does not establish lower-end PC performance.
- All 416 game resources matched in local Mac, Windows and Linux exports. The local WebGL export ran in Chrome with chase and cockpit views. Localhost could not load the external analytics script due to CORS.
- The [60,000-race calibration](Computer-Race-Calibration.md) passed on all eight maps. The reference driver won 39.48%, 29.20% and 9.61% on Low, Medium and High. All 24 paired tests produced identical finish times and places when only the grid number changed from first to fifth.
