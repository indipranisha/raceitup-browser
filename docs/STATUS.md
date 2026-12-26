# RaceItUp 0.8.2

The [Candy Circuit renderer](../game/src/candy.gd) shares the road surface, vegetation and night lighting with the other circuits. It adds detailed coiled sweets, glass pavilions, flowering verges and a moving observation wheel. Compare [day](candy-circuit.png) and [night](candy-circuit-night.png).

All five top speeds rose 25%. The packaged Mac game reached 131.25 km/h on Level 5 and 196.875 km/h with Nitrox in sixth gear. The [cockpit](candy-boost.png) rounds that to 197 km/h. Both instruments use a 200 km/h scale.

Local checks passed on Apple M3 Max with Godot 4.4.1, including 1,844 simulation assertions, 120 seeded drives, the profile migration checks, 24 updater checks, graphical verification, packaged driving and FMOD playback tests. The short 1080p Candy Circuit benchmark averaged 118–120 fps on High and 116–120 fps on Low across four camera views. Use the [benchmark](../tests/benchmark.gd) with `-- --candy --preset=3` or `-- --candy --preset=1` to repeat it. The [desktop workflow](https://github.com/indipranisha/RaceItUp/actions/workflows/desktop.yml) checks the released installers and upgrades on Windows and Linux, including four camera views on Sunny Coast and Candy Circuit. These checks do not measure performance on consumer graphics hardware.

## Earlier release 0.8.1

The [fixed-tick simulation](../game/src/run.gd) owns gear, RPM, shift timing and stripe crossings. Upshifts occur at 19, 36, 54, 76 and 98 km/h. Downshifts occur 4 km/h below each threshold. A single gear state drives both displays and the motor pitch. The gearbox preserves the existing acceleration and top speed. The brief transmission and road sounds use the same effects mixer as the horn and brakes.

[Afterburn](../game/src/afterburn.gdshader) draws crossed additive sheets at the exhaust tips. The speed pass masks the cockpit gauges, foreground car and road centre. The circular repair graphic has been removed. The protection highlight cycles every four physics ticks and remains steady with Reduced motion. The number of visible pulses depends on display frame rate.

The local Mac build passed all 1,828 simulation checks and all 108 body, tyre and camera combinations. The graphics tests verify dial positions in the logical viewport, both grips, speed and gear text, and exhaust visibility by camera. Native FMOD tests checked the new effects on live channels alongside the existing 20 music tracks. The packaged drive test covered the bonnet impact and recovery. The Mac bundle passed strict local signature verification. The four driving effects load into the mixer’s bank and are released at shutdown. See [Desktop installation runs](https://github.com/indipranisha/RaceItUp/actions/workflows/desktop.yml) for hosted Windows, Linux and macOS installation tests and the Windows and Linux 0.7.0 upgrade checks.

## Earlier preview 0.8.0

The garage includes nine editable vehicles. [Blender source](../scripts/blender/specials.py) builds the four additions. The Scala and Creta shapes are game interpretations. The new Candy Circuit uses course ID 6 so World Tour retains ID 5. Existing campaign stamps keep their IDs and previously unlocked tiers stay open. Fresh saves require all six stamps per tier.

The [simulation](../tests/simulation.gd) passed 1,547 checks including steering release, lane assistance, old saves and player switching. The [endurance suite](../tests/endurance.gd) passed 120 drives covering all six courses and five tiers. The World Tour checks passed. All 108 combinations of body, tyre size and camera passed the night rendering test. The branding test checked 18 player and traffic configurations. All 28 updater checks passed with the signed 0.7.0 manifest.

The packaged Mac app passed the driving and FMOD checks on Apple M3 Max. The [player UI test](../tests/player_ui.gd) uses a fresh installation inside an isolated QA home. With `-- --live` the test reports version 0.6.3 and checks that the signed public offer triggers the green dot without opening Update. Without the flag it checks appearance and removal of the dot with test events. Both runs verified the first-use prompt, showroom drag, driver change, local rankings using simulated finish times and reload from disk. Neither test installs a release.

The macOS bundle passed strict local signature verification. Windows and Linux archives were checked on the build host. Native Windows and Linux runs and a published 0.8.0 upgrade remain unverified.

## Earlier release 0.7.0

The campaign now ends at the chequered line. The default lap is 2.00 km on each of the five maps at every difficulty. Settings also offers 1, 3 and 5 km. Race progress follows position, so reversing costs distance. The clock includes stops and repairs, freezes during pause and records a best finish for each distance. Stamps and older timed records are retained. Free Roam and the World Tour gate challenge keep their existing rules.

The new instruments use original dial artwork from [instruments.cjs](../scripts/instruments.cjs), backlit 3D pointers, simulated RPM and a speed scale covering the top boosted speed. The 20-track procedural score has a faster tempo and separate drum, bass, chord and lead voices. Five seconds of protection are indicated by a countdown and two gentle glints per second on the body, or a steady glow with Reduced motion.

The Blender pipeline welds scan seams before smoothing the sheet metal and filtering surface normals. It preserves the model triangle budgets, UV layouts and physical vehicle bounds. The paint shader suppresses scanned bumps on glass and painted areas and adds trim, grilles and shaped rear lamps. Some irregularities remain around small details such as mirrors.

Godot 4.4.1 passed 1,478 simulation checks, 100 seeded drives, the World Tour checks and 26 signed updater checks. Native Mac rendering covered 60 combinations of bodies, tyre sizes and views, plus ten branding cases. An isolated Mac install and reinstall retained its test profile. The [native test](../tests/native_audio.gd) checks rendered frames, real FMOD channels for all 20 tracks, motor pitch, mute, crossfade and shutdown. On the M3 Max the 1080p World Tour benchmark sampled 109–120 fps across the four views on Low and 115–120 fps on Auto at High. Each sample covers three seconds. Results on PCs will depend on the GPU and driver.

## Earlier builds

# RaceItUp 0.6.0 development report

World Tour is a road-based exploration mode with a continuous island, ten regions, ten connecting roads and two linked circuits. The geometry uses architectural miniatures and procedural terrain. Exploration stays on the road network. Freely traversable countryside and photographic detail remain outside this build.

[World checks](../tests/world_checks.gd) exercise all five new speed limits, the 1.5× boost, gate laps, shortcut steering, recovery, old speed preference migration and the ten-picture limit with all six optional designs. [Render checks](../tests/tour.gd) visit each district and switch through all four views. The simulation passed 1,094 checks, 100 seeded endurance drives and 22 update checks on the Mac development host.

At 1920×1080 on an Apple M3 Max the World Tour benchmark measured 109–119 fps across the four views on Low and 116–120 fps on Auto at High, sampling three seconds per view. These are short renderer samples. The 20 Hz Low mirror, mesh level of detail, shorter draw range and simpler distant wheels aim to reduce GPU load. Results on integrated Windows graphics are still unmeasured.

The 0.6.0 packaged Mac drive verified the FMOD engine channel, a 5.006 second card shuffle, a 73.5 km/h first-tier boost, a bonnet-view collision at 4.869 m and the four-second recovery. An isolated upgrade from the 0.5.2 Mac ZIP installed the signed update, relaunched and kept the test car, stamps, settings and score. The export also rendered all ten regions on Low with one uploaded picture and one optional poster, then restored both after reloading.

A clean source build on macOS exposed an inconsistent ad hoc signature for the FMOD framework. The setup and packaging scripts now verify the bundle. If necessary they re-seal only local ad hoc exports after checking the nested framework. The first headless import can emit `texture_2d_get` diagnostics from Godot's dummy graphics driver when saving GLB previews. Check the actual rendered assets with `--verify` and [the tour smoke test](../tests/tour.gd).

## Earlier release 0.5.0

This playable alpha continues [scope 1.3](../RaceItUp-Scope.md). The 0.5.0 build adds a saved artwork picker, built-in badge options, a wheel preview and last-drive figures. It tracks the two Shift keys independently, checks save bytes before rotating the backup and recovers interrupted writes. Route sections now cycle in groups with a different landmark order on later laps. Staggered traffic reserves more room for passing, especially near hill crests.

The [endurance suite](../tests/endurance.gd) passed 100 one-minute assisted drives across all five maps and difficulties, using four seeds per combination. It checks lane separation, signal intervals, section reuse in both directions, damaged saves and failed temporary writes. The [installation probe](../tests/install_probe.gd) retained a 0.4.2 test profile after a manual replacement with the 0.5.0 Mac app. The 1080p night benchmark on Apple M3 Max measured 119.0, 120.0, 120.0 and 119.5 fps in Chase, Cockpit, Bonnet and Bumper respectively on Auto with High selected. Mirror updates averaged 59.8–60.0 per second. See the benchmark conditions below.

## Earlier changes

Version 0.4.2 adds live Free Roam scores, a saved rearview mirror toggle, faster card shuffling with sound and traffic plates from 32 Indian cities. Choose **Update** on the home screen and confirm **Update & restart** to upgrade from 0.4.1. Existing profiles keep their cars, records and settings.

## Repository rename

Version 0.4.1 points the in-game updater, installation instructions and release links to [indipranisha/RaceItUp](https://github.com/indipranisha/RaceItUp). Install it over 0.4.0 with **Update** on the home screen. The installation directory and saved data format are unchanged.

## Updates and trackside posters

The [public repository](https://github.com/indipranisha/RaceItUp) contains the game, assets, installers’ source and release tools. The [release page](https://github.com/indipranisha/RaceItUp/releases/latest) hosts binaries. The home screen checks a signed update description, offers a download with confirmation and restarts at Home. Profile files now live inside the installation. The previous Godot save and backup are migration inputs only.

![Update available in a simulated older client](update-available.png)

![Confirm version and size before downloading](update-confirm.png)

Before 0.6.0, five brands appeared on double-sided hoardings and posters on all routes. These local designs include the supplied portrait on Progressive Prateek and LinkedIn panels.

## Fixed branding

The supplied Progressive Prateek emblem is now part of the front, rear and steering wheel. All five player bodies retain the fixed **CITZ. OF INDIA** rear plate. Traffic cars display the same random six-digit number and Indian city on both ends. The editable badge and team name now use the side windows. Existing saves retain their artwork and names. The [branding test](../tests/branding.gd) checks the logo, player inscription, traffic plates and mounting height with personal artwork present.

![Pickup with the fixed emblem and rear plate](bumper.png)

## Random Free Roam

**Random Free Roam** draws from all five saved garage slots and the four cameras in scope 1.3. A car preview and a camera example [shuffle independently](shuffle.png) for five seconds with a short paper sound on each change. The two cards then lock, slide together and start the run. The camera examples are game captures from Sunny Coast. The ride itself uses the selected car's saved styling, a random route, the current tier and a random tick of the ten-minute sky cycle. Reduced motion slows the shuffle and removes card wobble. Escape, Back or switching away during the draw cancels it.

Free Roam shows points, near misses and peak speed in the upper right. One forward metre earns one point and each near miss adds 50. The personal best is saved with the other Free Roam records. Press M during a drive or use the pause menu to toggle the rearview mirror. Hiding it also stops the rear camera from rendering.

Free Roam records use the body that was actually driven. The original car slot, view and world clock survive a random drive. The normal Race and Free Roam flows still use the saved clock and camera.

![The selected pair in the Mac build](random-free-roam.png)

## Bonnet collision

The old fixed contact threshold could let long vehicles overlap before impact. The renderer could also draw ahead of the checked simulation position. The old protection behaviour allowed passage through a vehicle. The exact original play session had no recorded inputs, so the tests cover each of those cases.

- The [contact calculation](../game/src/vehicle_spec.gd) uses length and width for both models. The simulation sweeps relative motion along four oriented axes over each 60 Hz tick and stops all vehicles at first contact. Rendering interpolates between checked positions. Camera selection is independent of collision handling.
- The first two seconds cover repair and lane clearance. Two more seconds count down to Go. During the five protected seconds, conflicting traffic moves out of the way without adding another impact.
- The Bonnet view uses the car's painted surface. The minibus shows a short front sill. The bumper camera stays within the body length.

![The yellow pickup stops against an approaching SUV](bonnet-impact.png)

## Art and rendering

All five cars use textured meshes from [Mint](https://mint.gg/free-realistic-3d-car-models). The minibus uses a passenger minivan. Paint, glass tint, lamps, badges and vinyl use a custom shader. The player's wheels rotate and steer with individual damped vertical movement. Garage clicks trace the actual mesh. The cockpit adds leather grain, stitching, stalks, wipers and wood trim on selected models. The road mixes worn and clean asphalt with wear in the tyre tracks. Rock formations, shrubs, wall lanterns and benches supplement the route scenery. See the [asset register](../game/assets/Scenery.txt).

![Orchard Hills at night in the cockpit test](orchard-night.png)

## Rendering baseline on Apple M3 Max (0.3.0)

The [render benchmark](../tests/benchmark.gd) requested 1920 × 1080 on macOS with the Godot 4.4.1 OpenGL compatibility renderer. It drove Rainbow Town at night with Level 5 traffic, headlights, mirror and protection, using seed 123. Each camera had a one-second warmup and three measured seconds. The test excludes menus, audio and race HUD. It measures rendered frames. Physical input latency and minimum hardware remain unmeasured.

| Quality | Chase fps | Cockpit fps | Bonnet fps | Bumper fps | Mirror updates/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Auto selected High | 120.4 | 119.3 | 120.0 | 120.0 | 59.8–60.2 |
| Balanced | 120.0 | 119.9 | 120.0 | 120.0 | 29.9–30.0 |
| Low | 120.1 | 118.6 | 120.0 | 120.0 | 19.9–20.3 |

High frame times at the 95th percentile ranged from 8.33 to 8.57 ms. Auto downshifts after sustained slow frames. Low and Reduced motion disable radial motion blur. The operating system chooses the GPU.

## Verification

- [Simulation](../tests/simulation.gd) passed 1,094 checks. It covers all 25 map clears, a simulated hour of Free Roam with 205 impacts, day cycle boundaries, assists, save recovery, music bags, Nitrox and records. The collision cases include all 25 body pairs in four views with oncoming, following and reverse approaches, a crossing within one tick, a sideswipe and a protected encounter.
- [Night rendering](../tests/vehicle_matrix.gd) passed 60 body, tyre and camera combinations. It checked saved paint and tint, door selection, camera layers, steering and braking lights, and produced a frame for each combination. This automated check cannot certify visual quality at every angle.
- The graphical verification covered route changes, four cameras, reduced motion, quality switching, keyboard and simulated touch input, garage editing, badge generation, import and save reload. It accelerates the race clock for results.
- In 0.3.1 the [packaged Mac test](../tests/drive_smoke.gd) used an isolated profile. Cards locked at 5.009 seconds on Hatchback and Cockpit, with Orchard Hills at dusk. The test verified the selected drive and advancing clock. In a separate boosted Bonnet run a pickup stopped against an oncoming SUV at 4.868 m between centres. One crash started a 240-tick recovery followed by protected driving. In 0.3.0 the [throttle test](../tests/package_smoke.gd) measured 35 km/h and 42 km/h with Shift and W.
- The macOS app has a verified local ad hoc signature. Archive checks cover the Mac ZIP, Linux tarball and Windows NSIS package, including a byte comparison of the Windows payload against the export. The [Windows and Linux jobs](https://github.com/indipranisha/RaceItUp/actions/runs/51838431408) passed native source builds, installation, save persistence through reinstall, headless driving, simulation, endurance and updater tests. Windows also exercised a failed install with a locked executable, checked the shortcut and removed the program while keeping the profile. The Mac source installation and reinstall passed locally using a disposable home folder and cached, checksum-verified archives.
- In the 0.5.0 Mac export, the shuffle settled at 5.000 seconds. The boosted Bonnet test registered one collision at 4.868 m between vehicle centres, recovered and resumed with protection. A separate hour of simulated play across all five maps with one rendered frame per second of simulation recorded 175 recoveries and 59–61 MB of static memory across map boundaries. This sampled run does not measure an hour of continuous rendering.

## Remaining acceptance work

| Scope | What still needs review |
| --- | --- |
| P01–P09 | Physical touch and keyboard testing, supervised child play, longer rendered drives, more traffic seeds and hill visibility. Check the shuffled landmark groups in long sessions. Traffic placement uses heuristics. |
| V01–V06 | Both Shift keys on each OS, steering feel, near misses, protection and assistance tuning, older real-world saves. |
| V07–V10 | Hands-on Windows and Linux play, offline upgrades from previous releases and rollback after a late install failure. Windows signing, Mac Developer ID and notarization are pending. |
| R01–R05 | Final photorealism and visual review. The glass simulates depth using projected seats. Cockpits share components with different instrument panels and trim. Panel masks approximate seams, so some paint and art can clip. Traffic uses simpler wheels. The local badge generator combines a learned outline with preset motifs. |
| R06–R09 | Speaker listening tests, power loss and storage exhaustion checks, lower-end graphics hardware, long rendered sessions and a final cross-platform acceptance run. |

![Pickup on Pine Valley](pine-valley.png)
