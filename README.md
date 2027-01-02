[![RaceItUp](https://raw.githubusercontent.com/indipranisha/RaceItUp/main/branding/social/banner.png)](https://raceitup.prateekdubey.in/run/)

# RaceItUp Browser

[Play RaceItUp in your browser](https://raceitup.prateekdubey.in/run/)

## 0.11.0 · Fairer racing lines

In computer races, the marked route can start on either side of the road. The same pickup chain guides every driver and stays in place for a rematch. Missing a marked exit costs less speed, with the same penalty in each other lane. Opponents choose their pace before the start.

If the browser loses graphics or startup stops progressing, you can reload the game from the recovery message. A slow launch can still finish while you wait. Reloading returns to the last save and may lose unsaved progress. Avoid clearing site data.

[Release notes](docs/Release-0.11.0.md)

## 0.10.5 · Cinematic starts, racing lines and Champion Cup

The six-shot opening uses the cars and lighting from your race. Skip to the countdown or choose Reduced motion for a shorter, steady view.

Follow the pickup trail through bends, watch rivals change lanes and challenge the same grid again without waiting for the lineup. Completed computer races now count toward Collection.

Earn optional Solo medals, open the Champion Cup after all 35 stamps, try a timed Free Roam challenge or follow the World Tour star guide. Existing stamps stay unlocked.

[Release notes](docs/Release-0.10.5.md) · [Gameplay checks](GAMEPLAY.md)

## 0.10.4 · Save recovery and stability

- When a profile is damaged, RaceItUp rebuilds it from the last valid backup and keeps both the backup and damaged file. If repair fails, the recovered profile opens read-only.
- Older profiles with a missing unlock level can resume. Migration also checks interrupted saves.
- Rotating a phone while holding a driving control pauses the race. Returning from a hidden tab requires a fresh press after Resume.
- Browser storage warnings now cover asynchronous save failures. Keep the tab open if a save fails, free device space and try saving again. Use one tab per game.
- Backgrounding an unchanged profile keeps the previous backup. Name entry picks up keyboard suggestions that arrive as the field loses focus.

[Release notes](docs/Release-0.10.4.md)

## 0.10.3 · Smoother drives and interruption recovery

- Driving across a road section now updates only the incoming piece of road. Auto graphics starts on Low when it detects the Apple software renderer.
- An interruption during the starting lineup pauses the race before the countdown. After resuming, press a control again to steer or accelerate.
- All nine recorded engines respond more smoothly to the accelerator. Passing cars fade into the distance and the Nitrox rush is quieter.
- An interrupted startup download gets a fresh retry. The loader supports browsers without streaming pack readers, and name entry works without ResizeObserver.
- The game page no longer loads external metrics. Profiles and pictures stay in browser storage. The picture picker passes only the file type and contents to the game.

[Release notes](docs/Release-0.10.3.md)

## 0.10.2 · Recorded engines and automatic shifts

- All nine cars have distinct recorded engines. The GT uses an AC Cobra 427 and the Formula car uses a Red Bull Renault V8. The Scala uses a Renault 19 recording and the Creta II uses a diesel donor.
- Engine pitch follows RPM over a narrower range. Mechanical sounds ease off at the speed limit and return as Nitrox builds.
- The automatic gearbox now adapts to your speed limit. With a 90 km/h cap, it shifts into sixth at 72 km/h and settles at 3,000 RPM at 90 km/h.

[Engine sources and credits](game/assets/Engine-Recordings.txt) · [Release notes](docs/Release-0.10.2.md)

## 0.10.1 · Road rendering, mirrors and touch controls

- The game now reuses the shape of each road section while you drive through it, cutting repeated work on hills and bends.
- The rear-view mirror refreshes immediately when switched back on. Uneven frame times no longer discard small amounts of time between updates.
- Dark paint catches a little more light along the edges at night.
- If the system cancels one touch, that control releases while your other fingers keep steering or accelerating.

## 0.10.0 · Four-car pacing and safer recovery

- Four-car races use new opponent pacing for Low, Medium and High. Rivals choose their pace before the lights change. The game keeps the same speed and Nitrox limits for everyone.
- Traffic leaves more space for a lane change at high speed. A signalling car checks the gap again before swinging back, and the extra clearance on hills now includes Candy Circuit and Car World.
- Drivers look ahead as respawn protection wears off. Opponents start leaving room before your shield ends. A repaired car stays in its current lane when several gaps are equally safe.
- In Free Roam and Solo Race, recovery takes account of a rising Nitrox boost and steering across lanes. World Tour checks the path around the ring as well.

## 0.9.9 · Speed choices and night driving

- **Settings → Random Free Roam speed** saves your choice of 90, 120 or 150 km/h. The shuffle shows your selection and any lower global limit. Regular Free Roam keeps its own level.
- **Race Against Computer** offers all three starting speeds immediately. Solo Race unlocks 180 and 210 km/h at Levels 4 and 5.
- Dark paint catches more light at night. During respawn protection the whole car blinks twice per second in Chase and Far Chase while the road stays lit. Reduced motion keeps the car visible throughout.
- Choose settings, edit a car or set up a race while the browser downloads cars and tracks. A failed car download can be retried from the menu.

## New in 0.9.8 · Four-car races

You and three computer drivers line up side by side, one car per lane. A 6.4-second cinematic follows your front wheel, sweeps over the four cars and drops into chase view on your chosen map. Restarts and rematches go directly to the countdown. Select **Skip** or press **Space**, **Enter** or **Esc** to go straight to the countdown. Reduced motion uses a short, steady shot. Four-car races have their own records. The [0.9.7 benchmark](docs/Computer-Race-Calibration.md) applies to the previous five-car format.

![Four cars arriving at the Candy Circuit starting line](docs/four-car-arrival.png)

## Race Against Computer

**Speed level** offers 90, 120 and 150 km/h from your first race. Unlock Levels 4 and 5 in Solo Race to add 180 and 210 km/h. All four cars use the same speed level.

Choose **Drive → Race Against Computer** to race three CPU drivers on any map. Pick Low, Medium or High, choose your car and select **Start Race**. On World Tour, follow the outer ring through ten gates. The other seven courses offer 1, 2, 3 or 5 km.

**Rematch** keeps the same grid. **New Race** reshuffles it. Check **Race records** in setup for your best results. Solo Race and Free Roam keep their own progress.

## Previous versions

**0.9.5** added smoother bodywork, new wheels and brake hardware, a seated driver, revised cockpit trim and a version label on the loading logo. The browser build shares the desktop vehicle assets. Low uses simplified window shading while driving.

In **0.9.4**, you can retry a failed save or continue with changes held for the session. A later successful save includes those changes. Keep this tab open until the save succeeds. Traffic allows more room at speed, rechecks lane changes and handles simultaneous contacts in World Tour.

Version **0.9.3** shares the [desktop release](https://github.com/indipranisha/RaceItUp/releases/tag/v0.9.3) gameplay updates. Hold Shift with W or Up for Nitrox. Traffic assistance pauses boost when needed and resumes it once the road clears.

Press **V** or tap the camera button to cycle through Chase, Cockpit, Bonnet, Bumper and Far Chase. The new high view gives you a wider look down the road. In World Tour, try the four pink crossings on the minimap. Each turns green and adds 250 points the first time you cross its midpoint.

Desktop and browser builds share the same traffic prediction, impact response, assisted braking, shield timing and vehicle assets. Regional ambience fades between locations. Browser audio uses Godot.

Choose **Drive → Solo Race → Car World → Play** for the tyre arch, pit garages and moving coaster. The other six courses are Sunny Coast, Orchard Hills, Pine Valley, Rainbow Town, Snowcap Pass and Candy Circuit. World Tour remains separate. Returning players keep their stamps and unlocked levels.

### Engine sounds

Listen for a short rev when a car rolls in, when you switch models in **My car**, and during the countdown. Each model has a different [CC0 field recording](game/assets/Engine-Recordings.txt). The GT uses an AC Cobra 427 and the Formula car uses a Red Bull Renault V8. The Scala uses a Renault 19 recording and the Creta II uses a diesel car recording of unspecified make. Engine pitch follows RPM. Acceleration brings out more mechanical detail, which fades when you lift off or reach the speed limit. Lower **Music** in Settings to hear the shifts more clearly.

The automatic gearbox uses the lower of the level’s top speed and your **Maximum speed** setting. It shifts into sixth at 80% of that speed. With a 90 km/h cap, you’ll hear the last upshift at 72 km/h and settle at 3,000 RPM at 90 km/h. Nitrox raises the revs in sixth without changing the shift points.

### Collectibles

Open the **trophy** on Home, then choose **Collection**. Select a card to see it up close and learn where to find it. Each driver has ten cards. Eight show the best pickup count for each route, one shows the best World Tour star count, and one celebrates a personal best in a completed race. Only saved drives count. Earlier records without pickup or star counts will fill in as you drive. Clearing personal records also clears card progress.

The 640 × 640 artwork is rendered offline with Blender Cycles. Run `python3 scripts/blender/collectibles.py` with Python 3.13 and `bpy==5.2.6` to rebuild it. The game uses camera-facing images with mipmaps on the road and a foil effect in the collection.

Look below health for your score and pickup count. Each 100 m of road has one collectible, for **10 per kilometre**. Six appear in your lanes and four in oncoming lanes, in random order. World Tour shortcuts keep globes in the centre. Drive through one for **100 points**. Gold diamonds on the minimap mark nearby items.

Collect shells on Sunny Coast, apples in Orchard Hills, trees in Pine Valley, prisms in Rainbow Town, snowflakes on Snowcap Pass, wrapped toffees on Candy Circuit and miniature cars in Car World. World Tour adds globes alongside its separate star challenge. Reduced motion keeps the collectibles still.

### What's new since 0.8.4

- Each car has its own steering, weight and suspension. Hills and banked curves affect handling. Watch for potholes and kerbs, and brake earlier on wet roads. Sand, grass and gravel change the grip at the road edges.
- The live map above the steering buttons shows traffic direction and the approaching finish. In World Tour it shows loops, stars and the next gate.
- Scrapes slow you down and can leave dents. Watch the health bar below the distance counter. At zero health the car stops for repairs, then gets five seconds of protection after the restart countdown.
- Inspect the rebuilt Creta II and Renault Scala in **My car**. Try the five horn sounds, including Creta Signature, and listen for new ambient sounds in Candy Circuit and Car World.

Hold the **Go** button for normal acceleration. Hold the **orange bolt** above it to accelerate with Nitrox using just one finger. You can slide between the two buttons while steering with your other hand. On a keyboard, hold W or Up to accelerate and add Shift for Nitrox.

At Full speed, levels 1–5 reach 90, 120, 150, 180 and 210 km/h. Full Nitrox adds up to 60 km/h, with a peak of 270 km/h. Both dashboard and cockpit gauges read up to 300 km/h.

Car customization, local driver profiles, races, Free Roam, World Tour, traffic, touch controls and keyboard controls are retained. New browser profiles start with Low graphics, motion blur off and the rearview mirror off. Players can enable the mirror with M. Browser rendering is capped at Balanced quality and a 1280 × 720 canvas, with a 60 fps limit. Actual frame rate depends on the device.

Audio uses Godot's browser backend. Saves and uploaded pictures stay in this browser's IndexedDB storage. Clearing site data removes them. Private browsing and storage restrictions can prevent persistence. Desktop saves are separate. The native updater is inactive on the web.

From Home, open **Settings → Posters** to see which designs are on the road. The six optional designs have individual switches. Uploaded pictures join the rotation automatically and use their own ten slots. These choices stay in the current browser profile.

After a repair, the car blinks twice per second in Chase and Far Chase during the five-second shield. The headlights keep illuminating the road. Turn on **Settings → Reduced motion** for a steady glow. The shield countdown appears in every camera view.

## Build

The driving controls in `game/src/main.gd` are shared by touch browsers and future native Android exports of this project. Both use the larger buttons and single-button Nitrox. Run `godot --path game --audio-driver Dummy --disable-render-loop --script ../tests/touch_controls.gd` to check input behavior after changes.

The [brand kit](https://github.com/indipranisha/RaceItUp/tree/main/branding) lives in the desktop repository. Sync `game/assets/icon.svg` and `game/assets/wordmark.png` from that project. The web build regenerates `game/assets/boot.png` with the version from `game/project.godot` under the U. Home and About read the same setting.

Run `bash scripts/setup_web.sh` on macOS or Linux x86_64. It downloads checksum-verified Godot 4.4.1 and its matching single-threaded export template, then exports the game to `dist/run/`. The initial download includes the full official export-template archive.

With Godot and the template already available, run `GODOT_BIN=/absolute/path/to/godot bash scripts/build_web.sh`. The template must be at `.tools/templates/web_nothreads_release.zip`.

Preview with `python3 -m http.server 8765 --directory dist`, then open `http://localhost:8765/run/`. Click Play to load. Keep the tab focused when driving.

## Host at /run/

Copy the contents of `dist/run/` into the existing website's `run/` directory. Keep every generated filename together. The game uses relative asset paths and can be served beneath `/run/`.

Serve HTTPS, `.wasm` as `application/wasm` and `.pck` as `application/octet-stream`. Enable gzip or Brotli for WebAssembly and the game pack. The included `.htaccess` configures Apache MIME types, dynamic gzip when available and revalidation to prevent mismatched cached builds. GitHub Pages ignores `.htaccess` and manages compression itself. Precompressed `.gz` files are supplied for hosts configured to negotiate them, and must be returned with the original Content-Type plus `Content-Encoding: gzip` and `Vary: Accept-Encoding`.

Upload each build as a complete unit. For repeat deployment, stage it in a separate directory and atomically replace the live directory where the host supports that operation. `build.json` records the generated files' sizes and SHA-256 hashes. The export is single-threaded with native extensions disabled, so it needs no cross-origin isolation headers or game server.

Keep `cache-worker.js` at the same level as `index.html` and serve it as JavaScript. On HTTPS or localhost the worker checks `build.json` on repeat visits and reuses downloaded files by SHA-256 across game versions. A change inside a pack replaces that pack as a whole. Old copies are removed after the replacement is verified and stored. The cache is scoped to the game path and separate from saved profiles. If storage is blocked, cleared or evicted, the game can download the missing files again.

The GitHub Actions browser workflow produces a downloadable `raceitup-browser-run` artifact. Repository Actions must be enabled to run it. The inherited desktop release and website workflows have `.disabled` extensions.

## Device expectations

Use a current hardware-accelerated browser with WebAssembly and WebGL 2. Start with Low graphics on ordinary laptops and phones. Landscape orientation gives touch controls more room. The 30 fps at 720p performance target and 400–800 MB memory estimate require validation on physical low-end devices. Desktop Chromium and mobile viewport emulation do not establish physical phone performance or Safari compatibility.

The first launch downloads the engine and `index.pck` (about 16 MB combined with gzip in 0.9.7). The browser fetches `fleet.pck` and `tracks.pck` in the background as the menu initializes. All three packs are required for a complete deployment.

You can change settings, customize your car and choose race options while cars load. The hatchback is available immediately. Other car previews and map badges appear when their downloads finish. If a car download fails, select **Retry car download** to keep editing. Starting a drive still waits for the required assets, and Random Free Roam needs the cars for its shuffle.

The build uses the Godot 4.4 PCK format. It preserves the original resource bytes, checks every entry and puts the pack hashes into the generated page for cache reuse. After the web build, run `python3 tests/web_packs.py` to verify the packs and `node tests/web_menus.cjs` to test delayed downloads and retries in the headless web engine. Check a fresh profile, a saved car, garage changes, map selection and a race with network throttling.

The inherited desktop documentation is preserved in [docs/DESKTOP-README.md](docs/DESKTOP-README.md). Its installer and native audio instructions apply to the original desktop edition.

### Check browser upgrades

Keep a copy of the 0.9.8 browser export and run these checks with Node.js 22 or later. Replace the first path with the folder containing the old `index.pck`.

```sh
PREVIOUS=0.9.8 node tests/web_upgrade.cjs /path/to/0.9.8/run dist/run
PREVIOUS=0.9.9 node tests/web_upgrade.cjs /path/to/0.9.9/run dist/run
PREVIOUS=0.10.1 node tests/web_upgrade.cjs /path/to/0.10.1/run dist/run
PREVIOUS=0.10.3 node tests/web_upgrade.cjs /path/to/0.10.3/run dist/run
node tests/web_cache.cjs /path/to/0.10.3/run dist/run
node tests/web_loader.cjs
node tests/web_menus.cjs dist/run nitrox
node tests/web_menus.cjs dist/run touch_controls
```

The first test creates two drivers in the old game, transfers the save to the candidate engine, completes a four-car race and reloads the result in another engine. It uses disposable profiles in memory. The second runs the exported cache worker against both sets of files and simulates an interrupted download. It reports uncompressed asset sizes.

These tests use the headless game and simulated browser storage. Before release, check the rendered game, IndexedDB persistence and service worker registration in a browser over HTTPS or localhost.
