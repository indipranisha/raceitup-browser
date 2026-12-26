# RaceItUp

**Game design and development scope** | Review draft 1.3

A single-player driving game for children under five. Build a car, take it through a changing landscape and keep driving after every bump.

**At a glance** | 5 vehicle types | 5 difficulty levels | 4 driving views | 20+ music tracks

This document defines the proposed game. The layouts illustrate interaction and placement. Final vehicle art, software, music and generated logos are future production work.

## 01 / Product brief

### What a child can do
Children can steer with A and D or Left and Right, drive forward with W or Up and back up with S or Down. They can also try a horn, paint a hatchback, pick big tyres or put a homemade badge on a minibus. Both play and customization use the same saved car.

### What stays fixed
Single player only. Every vehicle can finish every route. There are no lives, elimination, lost unlocks, repair bills or compulsory restarts. The five difficulty levels change the driving challenge. A different body, paint or tyre size never buys an advantage.

### Core requirements
| Question | Game behaviour |
| --- | --- |
| Where can I install it? | Clone from GitHub on macOS, Linux or Windows. Windows also gets a downloadable installer that sets up dependencies automatically. |
| What can I see? | Chase, Cockpit, Bonnet and Bumper, each with a live mirror in campaign races and Free Roam. |
| What is a level? | One difficulty tier covering all five maps. Each map takes 2 to 5 minutes of active forward driving. |
| How do I boost? | Hold Shift with W or Up for 20% more speed. The Nitrox tank refills automatically as you drive. |
| What happens after a crash? | Repairs start immediately and take 2 seconds. Respawn, count down for 2 seconds, then drive with 5 seconds of protection. |
| Who can change things? | Everyone can add, edit and use settings, names, uploads and AI logos directly. No account, PIN or permission gate. |
| What gets saved? | Car designs, settings, map stamps and local personal bests, including time, near misses and top speed. |

### Reading guide
Sections 02-05 cover the campaign and routes. Sections 06-10 explain controls, boost, cameras, recovery and records. Sections 11-15 describe the garage, lighting and sound. Sections 16-21 cover development, installation and tests. Values marked as proposals are starting points for playtesting.

## 02 / The first drive

### Start without reading
Open on the saved car in a bright garage. On first launch, supply a finished red hatchback with a star badge. Show three large actions with pictures and optional spoken labels. Show Settings and Records as smaller, always available buttons.

| Home action | Next screen | Result |
| --- | --- | --- |
| Drive | A flag for a race or an open road for Free Roam | The largest Play button starts the suggested map with the last car. |
| My car | A rotatable car and picture tabs | Changes appear immediately. Done saves the car and returns home. |
| My maps | A row of five level badges and a grid of places | Choose any unlocked map, see earned stamps or replay a favourite. |

### A first session
1. Select Drive, then Play. Start on Sunny Coast at Level 1 in Chase view. The car waits for W or Up to move forward. Select assisted cruise for steering-only play.
2. After three soft pulses, show a forward arrow, then left and right arrows for steering. Show a back arrow for reverse. Fade each hint after use and repeat a missed cue once.
3. Pass a striped lighthouse. The flag moves along a simple progress strip. A horn press makes the car honk. Nothing must be collected.
4. Reach the finish arch. The map receives a stamp and the car rolls to a stop. Show any new personal best and offer Next map, Again and Home. The child decides when to continue.

### Interaction rules
- Pair each symbol with a short label and optional voice cue. Keep essential controls at least 64 logical pixels square at a 1280 x 720 reference size. Use shape and position alongside colour.
- Arrow keys or a pointer move menu focus. Enter or a click confirms. Escape goes back. Keep the previous selection in focus on return.
- Offer reduced motion, quiet sound and persistent hints. Anyone can edit settings, manage saved content or clear records. Show what will change before a reset and allow cancellation.

## 03 / Races and Free Roam

### The campaign
Show five rows of map stamps, one row per difficulty. Level 1 starts open with all five maps available in any order. Earning the fifth distinct stamp in a row opens the next row. A new level starts with empty stamps. All previously unlocked combinations stay playable indefinitely.

| Difficulty | Suggested run | Five maps | Main change |
| --- | --- | --- | --- |
| 1 • First drive | 2 minutes | 10 minutes | Steer gently and meet light traffic. |
| 2 • Explorer | 2½ minutes | 12½ minutes | Anticipate a signalled lane change. |
| 3 • Cruiser | 3 minutes | 15 minutes | Read occasional weaving traffic. |
| 4 • Racer | 4 minutes | 20 minutes | Choose gaps with less help. |
| 5 • Champion | 5 minutes | 25 minutes | Handle faster, mixed traffic. |

<!-- figure:progress -->

### Finish rule
Run a forward-driving clock. Add time while the car is moving forward along the road. Exclude the countdown, stops, reversing, pause and crash recovery. Driving slowly still counts. At the selected duration, pass a finish arch and save the stamp once. A collision on the finish tick gives priority to completion.

Anyone can select a common 2, 3, 4 or 5 minute duration for a session. Shorter runs earn the same stamps. The default campaign contains 25 clears and 82½ minutes of driving before stops or replays. Completing Level 5 awards a garage trophy and leaves every map open.

### Free Roam
Choose any map and any of the five traffic settings, even before campaign unlocks. The scenery loops continuously with changing landmark combinations. There is no finish, countdown to exit or campaign credit. Keep the same controls, mirror, day cycle and automatic recovery. Pause to change route, restart, visit the garage or go home. Show Change route only during Free Roam.

## 04 / Five places to explore

### A map a child can recognise
Each proposed map has its own selection picture, horizon, repeated landmark, sound bed and night lighting. Keep geometry friendly at every level. Difficulty comes from traffic and speed, so the same place stays recognisable on a replay.

| Route | Road and landmark sequence | Evening detail |
| --- | --- | --- |
| Sunny Coast | Mostly straight. Pass a red lighthouse, beach huts and a marina on a long bend. | A sweeping beam points out to sea. The surf stays soft. |
| Orchard Hills | Broad, rolling curves between apple trees, a windmill and a farm bridge. | Warm farmhouse windows and crickets mark the hills. |
| Pine Valley | Gentle climbs through tall trees to a lake, a timber arch and a lookout. | Reflective edge posts outline bends. Owls call in the distance. |
| Rainbow Town | Wide boulevards pass a clock tower, a tram depot and a balloon park. | Shop lights and lanterns outline the skyline. No flashing signs. |
| Snowcap Pass | Banked curves lead past a chalet, a short covered gallery and cable cars. | Amber lamps trace the road. Snow stays beyond the driving surface. |

### How routes repeat
- Build each route from compatible straights, bends and transitions. Provide at least eight interchangeable road sections and three landmark scenes per map. Match lanes, road height, lighting and surface materials at each join.
- Show the signature landmark within the first 30 seconds at assisted speed. Schedule all three during a default short run. Never put a required turn behind the crest of a hill.
- Prepare the next sections beyond sight and retain enough road behind for the mirror and reverse. Reuse sections only when hidden from all four views and the mirror. Keep scenery stable when backing up.
- Keep spectators, people, animals and decorations outside collision paths. Use soft roadside boundaries. Snow, water and tunnels change scenery without introducing slippery roads or sudden darkness.

## 05 / Traffic and difficulty

### Make every encounter avoidable
Use two lanes per direction with a prominent centre marking and forgiving shoulders. Start in the outside lane. Assume left-hand traffic. Oncoming cars normally stay across the centre line. A player can cross it after gentle steering resistance, then follow a return arrow.

| Level | Cruise / cap | Traffic nearby | Lane movement | Preview |
| --- | --- | --- | --- | --- |
| 1 | 25 / 35 km/h | 1-2 cars | Steady lanes. Strong centring and automatic slowing. | 6 s |
| 2 | 30 / 45 km/h | 2-3 cars | One signalled change at a time. Strong assist. | 5 s |
| 3 | 40 / 55 km/h | 3-4 cars | One gentle zigzag per 45 s at most. Medium assist. | 4 s |
| 4 | 45 / 65 km/h | 4-5 cars | One zigzag per 30 s at most. Light assist. | 3.5 s |
| 5 | 55 / 75 km/h | 5-6 cars | One zigzag per 20 s at most. Light edge support. | 3 s |

Nearby counts are targets within 150 metres in either direction. The preview is the minimum time before a new planned conflict at the current closing speed. Reduce density whenever sight lines, available space or performance require it.

### Traffic rules
- Mix slower vehicles travelling with the player and clearly visible oncoming cars. Vary silhouettes, paint and speed. Never spawn a car within the visible road or mirror.
- A zigzag is a smooth drift into the adjacent lane and back within the same carriageway. Signal before each move. Allow one weaving car at once. Cancel a manoeuvre if the gap closes.
- Check projected vehicle paths before each spawn or lane change. Leave one reachable route clear, including steering time and a car-width margin. Delay traffic behind blind bends and crests.
- Keep automatic slowing available at all levels. Anyone can select strong assistance, lower the top speed or disable weaving without losing credit. Plan manoeuvres for the boosted closing speed.

## 06 / Controls and assistance

### Keyboard layout
Use WASD, the arrow keys or a mix in all four views and both modes. Steer while driving forward or reversing. For example, hold W with A, or Down with Right. Keep on-screen controls in sync.

| Input | Action | Behaviour |
| --- | --- | --- |
| W / Up arrow | Drive forward | Hold to accelerate forward. Release to coast or return to assisted cruise. |
| Shift + W / Shift + Up | Nitrox boost | Hold either Shift with forward to use N2O. Release either action to end the boost immediately. |
| S / Down arrow | Reverse | Hold to back up at up to 8 km/h. If moving forward, keep holding to brake, stop and reverse in one press. |
| A / Left arrow | Steer left | Apply gradual steering. A tap nudges the car, a hold follows a bend. |
| D / Right arrow | Steer right | Mirror left steering. Release to ease toward the current lane centre with assist. |
| Space | Hard brake | Override throttle and reverse. Illuminate brake lamps and add speed-dependent tyre sound. |
| L | Headlights | Toggle low beams on or off with one click. Show a lamp symbol and update the road lighting. |
| H | Horn | Play the saved horn. Limit a held note to one second and require release to repeat. |
| V | View | Cycle through all four views, then return to Chase. Save the last view. |
| Escape | Pause | Freeze the drive. Offer Resume, Restart, Garage, Sound and Home. |

### Manual driving and optional cruise
Manual driving is the default. Release reverse to stop. When changing direction, stop before moving the other way. Opposite steering keys cancel. Forward and reverse together brake to a stop. Space overrides both. Ignore key repeat for toggles.

Anyone can enable assisted cruise for steering-only play. W or Up still accelerates. S or Down overrides cruise. After reversing, press W, Up or Go to resume cruise.

Clear held inputs when the window loses focus or a menu opens. Pause on focus loss and require an explicit resume. Confirm actions that abandon an unfinished run. Pausing and changing sound settings preserve the exact route, traffic, clock and car.

## 07 / Nitrox boost

### Hold to boost
In campaign races and Free Roam, hold either Shift key with W or Up. Engage as soon as the car travels forward with charge remaining. Steering stays live. Shift alone, assisted cruise alone and reverse cannot trigger Nitrox. Release Shift or forward to stop using charge immediately.

<!-- figure:boost -->

### Speed and charge
| State | Rule |
| --- | --- |
| Boosting | Multiply normal forward speed by 1.20 once. A car travelling at 50 km/h reaches 60 km/h. Use the normal speed before boost on every update so the bonus never compounds. |
| Limits | Normal caps of 35, 45, 55, 65 and 75 km/h become 42, 54, 66, 78 and 90 km/h. A lower user limit and automatic safety braking take priority. |
| Refilling | While driving forward without boost, add 5 percentage points per second, smoothly up to 100%. An empty tank needs 20 seconds. No charge changes during stops, reverse, recovery, countdowns or pause. |
| Consumption | Proposed tuning starts each new run at 100% and spends 20 percentage points per second while boosting. A full tank gives five seconds. Recharge and consumption never overlap. |
| Empty or interrupted | End the bonus at zero, on braking, on impact or when either input ends. After depletion or interruption, require a fresh press of the combination. Preserve remaining charge through a crash. |

### How it feels
Use Need for Speed Most Wanted as a reference for the quick response of an arcade boost. Pair an original segmented gauge with a soft air rush, a slight widening of the view and a subtle exhaust glow in Chase. Restore the normal view on release. Reduced motion keeps the camera steady. Keep the mirror and lane markings clear.

## 08 / Four driving views

Press V or tap the camera icon to cycle through these four views in order. After Bumper, return to Chase. Keep driving at the same speed and save the last view across races, restarts and respawns.

<!-- figure:views -->

### 1 / Chase
Start above and behind the car. Keep the whole vehicle in the lower third so children can see their paint and stickers and judge the gap ahead.

### 2 / Cockpit
Look through the windscreen from the driver’s seat. Keep the steering wheel low, the name decal above the road and the view clear even with dark tint.

### 3 / Bonnet
Look over the painted bonnet without the dashboard. Use its edges to line up with the lane. On a flat-front minibus, show the front sill instead.

### 4 / Bumper
Mount the camera just above the front bumper for a clear, low view of the road. Keep the horizon steady and smooth out bumps and braking motion.

### Shared controls and mirror
Centre the live rear-view mirror at the top in every view. Aim for 26% of screen width and 11% of height. Mirror traffic, landmarks and lights horizontally. Exclude the player's car and recursive reflections. Enlarge and highlight the mirror in reverse.

Keep horn, light, camera and pause icons fixed. Show race progress or the Free Roam symbol. Put a small Nitrox gauge below the road view, away from the car and controls. Keep boost and charge unchanged when switching cameras. Use direct cuts and a steady horizon for reduced motion.

## 09 / Collisions and recovery

### What counts as a crash
A brush against a soft road edge gives a small nudge. A solid impact with traffic or a barrier starts one recovery. Use a soft thump, a little suspension movement and a friendly repair picture. Avoid injury imagery, shattered glass, alarms, frightening camera shakes or negative scores.

<!-- figure:recovery -->

### Recovery sequence
Recovery starts at impact. The car repairs for two seconds, then counts down for two seconds. Driving resumes exactly four seconds after impact unless the game is paused.

| Time after impact | State and player feedback |
| --- | --- |
| At impact | Save the safe lane and position, progress, camera, lighting, customization and remaining Nitrox. End boost, clear inputs and stop tyre and engine loops. Start repair immediately. |
| 0 to 1 second | Check the saved position and find a safe lane. Fill the repair ring halfway. Freeze movement, the world clock, forward progress and charge. Keep the elapsed race clock running. |
| 1 to 2 seconds | Complete repairs and reserve the lane. Wait for the animation or dismiss it with Skip, Enter or a tap. Skip hides the animation only. The timing stays the same. |
| At 2 seconds | Clear the lane and respawn facing forward at the saved safe point. Move conflicting traffic out of sight. Restore progress and the selected view. |
| 2 to 4 seconds | Show 2 at two seconds, 1 at three seconds and Go at four seconds. Hold the car still. No input can shorten the countdown or consume Nitrox. |
| 4 to 9 seconds | Drive with five seconds of protection. Ignore impacts and near misses, show a fading shield and keep an escape path clear. Restore assisted cruise or accept manual controls. |

### Repeated crashes and pause
Both modes use this sequence indefinitely. Only one recovery can run at a time. Escape or focus loss freezes every timer, including protection and elapsed time. Resume at the saved instant. Let held forward input move the car at Go, but require a fresh boost command. A finish on the impact tick wins priority.

## 10 / Personal bests and race results

### Two clocks for a timed map
The finish arch appears after the selected 2 to 5 minutes of forward driving. The best finish time measures elapsed time from Go to the arch, including stops, reverse, repairs and restart countdowns. Exclude the opening countdown, menus, pause and loss of focus. A two-minute run with two four-second recoveries and no other delays records 2:08.

<!-- figure:record -->

### What the game saves
| Record | Scoring rule |
| --- | --- |
| Best finish | Lowest elapsed time for a completed run. Break ties by greatest forward distance, then fewest impacts. Keep the earlier result if still tied. |
| Fastest 500 m | Time the first 500 metres from Go using net route progress and the elapsed clock. Faster driving and Nitrox can improve this split. Leave it blank if the run ends sooner. |
| Near misses | Count a clean pass within a proposed 0.75 m of another car, measured between body edges. Count once when clear, in forward motion only. Exclude contact, repeated passes of the same encounter and protected driving. |
| Speed and distance | Save peak speed including boost, average forward speed, greatest forward distance, longest clean stretch, impact count and seconds of Nitrox used. Ignore jumps from respawn or road recycling. |

### Where to see results
Show a trophy and a short spoken cue for a new best. Open Records for the full figures. Save each best independently with car, date and run details. Separate records by map, tier, duration and assistance settings. A settings change affecting driving during a run goes into a separate custom category.

Save campaign records only on completion. Keep Free Roam session totals and personal bests separately, with no finish time or stamps. Save on exit or route change. Records stay local across restarts and upgrades. Allow anyone to clear them with confirmation.

## 11 / The custom garage

### Choose a shape, then touch a part
Rotate the car by dragging or using arrows. Offer front, side, rear and roof shortcuts. Selecting a part outlines it and opens a tray of large swatches. A second route through picture tabs makes small parts easy to find. Let the child undo, redo, reset one part or compare with the saved car.

| Control | Choices and boundaries |
| --- | --- |
| Body type | SUV, pickup truck, sedan, hatchback and minibus. Give each a distinct silhouette, interior and seating height. |
| Main paint | At least 24 swatches, a custom colour picker and gloss, metallic or satin finish. Repaint the shell without losing overrides. |
| Gates and panels | Paint each door, sliding door, rear hatch or tailgate independently. Link matching parts or restore body colour. |
| Fenders and bumpers | Separate front and rear fenders on each side. Independent front and rear bumper colours. Keep lights and plates clear. |
| Glass | Clear, light, medium and dark tint, plus hue. Preview in daylight and at night. Keep a clear view from inside. |
| Tyres | Small, standard and large within each model's fit limits. Preview wheel clearance at full steering lock. |
| Horn | Choose and preview friendly beep, double beep, soft trumpet, squeak or little bus. Save the selected sound with the car. |
| Identity | Brand, logo, windscreen name, built-in stickers and imported vinyl. Open the badge studio for personal artwork. |

### Save and switch
Offer at least five local car slots and one active car. Done saves a new version. Back offers Keep or Discard when changes exist. Reopen the garage with the last saved configuration. Confirm overwrites and full resets.

When changing body type, transfer shared colours, badge, horn and name. Preview vinyl placements on matching parts. Park unmatched stickers in a tray for reassignment. Preserve the original design until the new one is saved.

## 12 / Badges, names and vinyl

### Three ways to make a badge
Give every car a usable badge on first launch. In the garage, set a fictional brand of up to 20 visible characters and a windscreen nickname of up to 12. Offer symbols and initials so no real name is needed. Preview long or unsupported lettering before saving.

| Source | Workflow |
| --- | --- |
| Built-in | Choose a shape, icon, colours and optional initials. Preview it on the grille, tail and garage card. This path works offline. |
| AI-generated | Choose a theme, motif and colours. Preview the request and press Generate. Show up to four screened original images. Anyone can select, save, retry or remove a badge directly. |
| Own logo or vinyl | Choose a local PNG, JPEG or WebP file. Preview crop, transparency and background removal where available. Import a copy for reuse without changing the original. |

### Placement rules
Allow two vinyl layers per eligible panel, counting built-in and uploaded stickers together. Start with at least 30 playful shapes, animals, stripes and number designs. Support movement, scaling, rotation, flipping, layer order and removal. A third sticker opens Replace or Cancel. A mirrored copy uses a slot on its destination panel.

Clip artwork to doors, bonnet, roof, fenders, bumpers and rear panels. Exclude windows, lamps, wheels and panel gaps. Dedicated badge anchors and the upper windscreen name strip use separate slots. Keep each layer editable after reopening.

### Direct access to personal content
Validate decoded images, reject oversized or damaged files and strip metadata. Propose a 5 MB and 4096 x 4096 input limit. Send only the selected theme, motif and colours for generation. Keep names, uploaded images and driving data local. Show service availability before generation. No separate login or approval is required. If offline, cancelled, rejected or timed out, keep the previous design and offer the built-in editor. Allow deletion of saved art with a preview of affected cars.

## 13 / Vehicle art and realism

### A recognisable car at every distance
Aim for an ultra-realistic finished vehicle in a calm, legible world. Use the requested arcade racing reference for the close garage camera, dramatic reflections and body customization. Create original silhouettes, interfaces, routes, badges and sounds. Avoid copying another game's assets or screen designs.

<!-- figure:car -->

### Production checklist
| Area | Required result |
| --- | --- |
| Exterior | Five detailed models with panel seams, wheel arches, lamps, mirrors, rubber trim, tread and believable paint reflections. Separate materials for every editable part. |
| Interior | Five matching cabins with working steering, readable instrument shapes and correctly placed glass. No dashboard element hides approaching traffic. |
| Motion | Wheels rotate with road speed and steering. Suspension settles during braking and acceleration. Use restrained body roll, stable grip and automatic righting. |
| Lighting | Test paint, glass, decals and badge reflections in the studio, noon sun, low sun and headlight beams. Preserve colour choices between garage and road. |
| Road readability | Keep scenery less detailed than the player car. Distinguish oncoming traffic with silhouette, lamps and direction. Retain contact shadows on lower graphics settings. |

### Sign-off method
Review turntables and stills for all five vehicles at three tyre sizes. Check the garage, all four driving views and the mirror. Reject tyre clipping, floating wheels, shimmering decals, backwards text or a name strip blocking the road. Use consistent driving assistance and fair collision margins for all five shapes.

## 14 / A ten-minute world

### One cycle in 600 seconds
Advance a persistent local world clock by one second for each second of active simulation, including stationary and reverse play. Freeze it in menus, countdowns, recovery and pause. Save the phase between races so short drives eventually reach the moonrise. Begin the first drive at dawn.

<!-- figure:sky -->

| Elapsed time | Phase | What the child sees |
| --- | --- | --- |
| 0:00-1:30 | Dawn | Moonlight and stars fade out as the sun rises. Warm light spreads across the road and lamps dim. |
| 1:30-5:00 | Day | The sun climbs, crosses the sky and moves west. Shadows shorten, then lengthen as the light warms. |
| 5:00-6:30 | Dusk | The sun sets over 90 seconds. Reflections cool, windows glow and the moon rises as daylight fades. |
| 6:30-10:00 | Night | Moonlight and stars strengthen, then fade towards dawn. The moon sinks as the horizon brightens. |

### Continuous transitions
Fade every phase in and out. Interpolate sky colour, sun and moon position, shadows, ambient light, fog, exposure, reflections, street lamps and ambience throughout each phase. Match both brightness and its rate of change across boundaries, including the loop from 10:00 to 0:00. Avoid cuts, black frames and sudden exposure changes.

### Driving in the dark
Automatic headlights come on during dusk and switch off during dawn. L overrides them until the next transition. Anyone can select fully manual lamps. Brake and reverse lights remain independent. Keep bends legible with lights off, simulate beams on the road and keep the mirror in sync.

### Time example
Three two-minute drives from dawn reach 6:00, with 30 seconds of dusk remaining. Recovery and countdowns add no time to the sky or forward-driving clocks.

## 15 / Music and driving sounds

### A changing, open soundtrack
Ship at least 20 distinct instrumental tracks, available offline. Prefer original compositions released with editable project files under CC0 or CC BY 4.0, or equivalent openly licensed material with source files. Maintain a track register with title, creator, source, licence, attribution, edits and evidence for any samples. Verify each entry before shipping and include credits in Settings and the distribution.

Commission or select four tracks in each of five moods. Use sunny acoustic, playful percussion, gentle electronic, rolling piano and soft evening themes. Aim for 2-3 minutes per track. Individual tracks should remain pleasant during repeated play.

Shuffle all tracks once, play through the bag and reshuffle. Avoid repeating the last track across the boundary. Keep the queue across short races, blend songs over three seconds and keep music quiet under cues. Provide skip, mute and separate music, effects and voice sliders.

### Sound event list
| Trigger | Required behaviour |
| --- | --- |
| Throttle and coast | Blend idle, acceleration, sustained drive and deceleration loops with speed and engine load. Match the vehicle class. |
| Braking and reverse | Gentle brake friction, a distinct hard stop and a quiet reverse motor cue. Stop each loop on release or standstill. |
| Fast turn or hard brake | Use distinct cornering and braking tyre sounds. Trigger above 60% of the level speed cap with strong steering or braking. Fade as grip returns. |
| Nitrox | Fade in a soft air rush during boost. End it on release, depletion, braking or impact. Use a quiet cue when full. |
| Collision and return | One soft impact per incident. Fade road sound, play repair and countdown cues and bring the engine back at Go. |
| Horn and switches | H plays the chosen horn. L produces a small mechanical click on both transitions. Other toggles have a quiet interface click. |
| World and rewards | Blend local ambience with time of day. Use brief, distinct cues for start, map stamp and level completion. |

Default to a quiet mix. Limit simultaneous peaks, avoid abrupt volume jumps and honour mute during previews, transitions, pause and relaunch.

## 16 / Technical design

### Proposed starting point
Prototype a native desktop build in Godot 4 with a simplified arcade vehicle controller. Confirm that the chosen renderer meets the garage and mirror targets on agreed test devices before committing to full art production. Keep game rules independent of graphics presets.

| Component | Responsibility |
| --- | --- |
| Session director | Home, garage, map selection, countdown, driving, recovery, pause, results and records. One active driver and one simulation. Pause remembers its previous state. |
| Vehicle and input | Convert keys and buttons to shared actions. Apply assistance, steering, Nitrox, speed caps, collision handling and recovery protection at a fixed simulation step. |
| World and traffic | Stream road sections from a route seed. Track lane occupancy, closing speed, planned manoeuvres, safe spawn points and the 600-second lighting cycle. |
| Presentation | Four camera presets, one active view, a live mirror, car materials, panel decals, dashboard, boost gauge, audio and large controls. |
| Local storage | Versioned saves for car slots, settings, stamps, records, clock phase, music queue and artwork. Write through a temporary file and keep a last-good backup. |
| Optional AI service | Anyone can request a logo. Send only design choices through a service. Keep provider credentials out of the client. Support cancellation, limits, screening and offline fallback. |

### Save rules
Store progress by difficulty and map ID. Derive unlocks from distinct clears. Store colours by part ID and vinyl transforms in panel coordinates. Reference locally copied art by stable IDs. Save on garage confirmation, map clear, settings change and clean exit. A damaged save falls back to the backup with a visible notice.

### Performance targets to validate
Aim for 60 frames per second at 1080p on the agreed reference desktop and a stable 30 on the minimum device. Keep the mirror updating at 15 frames per second or faster. Reduce reflections, distant detail and shadow resolution before compromising controls, traffic visibility or the mirror.

## 17 / GitHub and desktop installation

### Two ways to install
Publish a versioned GitHub repository with game source, editable assets, a dependency manifest, locked tool versions, build scripts and a README. A release tag must identify the same game version for all platforms. The Windows download must work without cloning the repository.

| Platform | Install from a fresh GitHub clone |
| --- | --- |
| macOS | Provide a setup script for the supported Mac architectures. Check required tools, obtain the pinned engine and export templates, build the app bundle, install it in Applications for the current user and provide launch instructions. |
| Linux | Provide a shell setup script and a tested distribution list. Detect missing system libraries, explain required package installs and build a native executable with a desktop launcher. |
| Windows | Provide a PowerShell setup script that checks the build toolchain, restores pinned dependencies, exports the native game and builds or runs the same setup package offered in Releases. |

The README must include copyable clone, setup, run and uninstall commands per platform. Document minimum OS and graphics requirements, any network downloads and how to rerun setup after an interruption.

### Windows download and installation
1. Select the signed RaceItUp-Setup.exe asset on GitHub Releases. Show its version, architecture, file size and checksum alongside the download.
2. Double-click the installer and choose Install. Bundle the game, assets and all required redistributable runtimes. Detect existing compatible versions and install missing ones automatically without separate downloads, Git, an editor or a package manager.
3. Verify the installation, add a Start menu entry and offer Launch. If a required step fails, show a readable error and roll back partial changes. Keep the previous working installation available.
4. Support upgrades and uninstall through Windows settings. Store saves outside the installation folder. Preserve cars, artwork, records and settings by default. Offer a separate confirmed data removal option.

## 18 / Delivery plan

### Build in playable stages
Each stage has a demonstration that determines whether the next investment makes sense. The first playable build is a limited prototype. Release requires the full set of features and tests.

| Stage | Demonstration and exit condition |
| --- | --- |
| 1 / Driving prototype | Drive a hatchback using both key sets. Test direction changes, assisted cruise, boost, braking, focus loss, recovery, protection and continuous looping. |
| 2 / Finished example | Finish one vehicle and Sunny Coast. Show all four views, mirror, day cycle, basic paint, a timed stamp, Free Roam and representative sound on the target devices. |
| 3 / Complete garage | Deliver five vehicles and cabins, all part controls, vinyl limits, uploads, direct AI logo creation, editable saves and five horns. |
| 4 / Full game | Add four maps, five traffic settings, all 25 clears, records, endless play, level celebrations, 20+ cleared tracks and every driving sound. |
| 5 / Release review | Test offline play, content, credits, save recovery, all three source installs and the self-contained Windows setup. Publish a tagged GitHub release with the installer and platform guides. |

### What the team hands over
Provide source and build instructions, editable vehicle and map assets, audio projects and licence register, test results, default tuning tables, service setup instructions and a local data guide. Record which devices passed each quality preset and any remaining limitations.

### Decisions before production
Confirm device minimums, Linux distributions, processor support, touch hardware, camera framing and road side. Select an AI provider and service budget. Playtest the proposed boost consumption and near-miss threshold. The pickup is the proposed truck style.

Exclude multiplayer, online leaderboards, public uploads, ads, purchases, realistic injury and permanent vehicle damage. Mobile ports, open-city navigation and online accounts would require separate estimates. Estimate staffing and delivery time after measuring the first finished vehicle and route.

## 19 / Acceptance tests for play

### Run on macOS, Linux and Windows
Record the build, device, map, vehicle, difficulty and traffic seed with any failure. Verify keyboard and on-screen actions against the same saved game.

| ID | Test and pass condition |
| --- | --- |
| P01 | Start without a name or setup. Test steering with W or Up held, then hold S or Down to stop and reverse in one press. Finish an assisted run with steering alone. |
| P02 | Clear four unique Level 1 maps, then repeat one. The next tier stays closed. Clear the fifth and verify one unlock, persisted after restart. Repeat through Level 5. |
| P03 | Run every default duration and a custom 2-minute run. Stop, reverse, pause and crash. Only forward driving advances the finish. A hit on the finish tick awards one stamp. |
| P04 | Drive Free Roam for 60 minutes. Cross repeated road joins, switch views and recover repeatedly. Check for gaps, duplicated props, traffic popping, memory growth or accidental campaign credit. |
| P05 | Test all five traffic settings with repeatable seeds. Confirm oncoming cars, signalling, zigzag frequency, clear escape paths, reduced density at crests and user settings. |
| P06 | Test WASD, arrows and mixed keys in forward and reverse. Check opposing keys, Space, L, H, V, Escape and focus loss. No stuck inputs or double toggles. |
| P07 | In both modes, press V four times while turning. Verify the order, wraparound and uninterrupted driving. Check the mirror on both sides and in reverse in every view. Keep the last view after respawn and relaunch. |
| P08 | Crash in both modes. Verify immediate repair, clear respawn lane at 2 s, Go at 4 s and protection ending at 9 s. Test Skip, pause, crowded lanes, repeated hits, progress and remaining charge. |
| P09 | Run two complete cycles. Check smooth fades at 1:30, 5:00, 6:30 and 10:00, including sunrise, sunset, moon movement, lamps and mirror. Resume the saved phase across short drives. |

### Supervised playtest
Observe short sessions with caregiver consent. Check whether the child can recognise Drive, steer, sound the horn and resume after a bump. Record confusion, repeated missed controls or distress as design issues. Stop any session on request.

## 20 / Feature and installation tests

### Verify the new behaviours
Run gameplay checks in both modes on all three platforms. Use fixed simulation steps and save the inputs and measurements with each result.

| ID | Test and pass condition |
| --- | --- |
| V01 | Test each Shift key with W and Up, including steering. At a normal 50 km/h, observe 60 km/h. Release either action and verify the bonus ends. No activation with Shift alone, reverse or hard brake. |
| V02 | From empty, drive unboosted for 10 and 20 seconds. Verify 50% and 100%. At proposed consumption, boost for two seconds and verify 60% remains. Check identical results at 30 and 60 frames per second. |
| V03 | Empty the tank. Confirm no rapid reactivation while holding both keys. Test pause, impact and camera changes. Check the gauge, air rush, reduced motion and any user speed cap. |
| V04 | Complete a two-minute drive with two crashes and no other delays. Expect 2:08 elapsed. Pause for 30 seconds and repeat. Verify unchanged time and a separately recorded first 500 m split. |
| V05 | Pass once at 0.5 m clearance and once at 1 m. Count only the first. Exclude collisions and protected passes. Verify actual peak speed, distance, impacts and no respawn speed spike. |
| V06 | Replay the same and different map, tier and duration combinations. Keep independent records across restarts. Verify ties, abandoned races, Free Roam separation and confirmed reset. |
| V07 | Clone the release tag on clean macOS, Linux and Windows machines. Follow only the README. Install, launch, save, relaunch and remove the game on each. |
| V08 | Download the Windows installer, disconnect the network and run it on a clean supported PC without development tools or optional runtimes. Setup must install dependencies and launch a playable race. |
| V09 | Repeat setup with existing runtimes, simulate an installation failure, then upgrade a previous release. Check rollback, no duplicate shortcuts and intact saves after upgrade and uninstall. |
| V10 | From a fresh install, use every setting, change a name, import a badge and request an AI logo directly. Confirm no account or PIN prompt and no transmission of names, uploaded art or records. |

## 21 / Acceptance tests for release

### Garage, sound and reliability
| ID | Test and pass condition |
| --- | --- |
| R01 | Save and reload every body type. Change the main colour, individual doors or gates, four fenders, both bumpers, tint and finish. Confirm that untouched parts keep their colours. |
| R02 | Check all four views on all 15 body and tyre combinations at full lock, braking and at night. Check garage materials and road visibility. |
| R03 | Apply two stickers to a door. Try a third, mirror onto a full panel, undo, switch bodies and reopen the save. No silent replacement, lost art or paint spilling outside its part. |
| R04 | Set a brand, windscreen name and local logo. Move the original file, restart offline and check the saved copy. Reject malformed and oversized images without losing the car. |
| R05 | On a fresh install, directly edit all settings, names and uploads, generate and save a logo without a login or PIN. Test rejection, cancellation, offline fallback, timeout and outgoing design fields. |
| R06 | Preview all five horns. Trigger acceleration, coasting, braking, reverse, both tyre sounds, collision, repair and lamp clicks. Check mute and independent levels after restart. |
| R07 | Log two complete music shuffles. Verify at least 20 unique tracks per bag, no immediate boundary repeat, smooth transitions, offline playback and a matching source and licence entry for each. |
| R08 | Interrupt a save and damage a test copy. Recover the prior version. Test deleting local art, cancelling a reset and confirming a reset without changing unrelated local files. |
| R09 | Measure heavy traffic at night in all four views. Check frame rate, mirror rate, legibility, steering response and visibility with lights off. Verify all gameplay works offline except new AI requests. |

### Release decision
Require passing results for P01-P09, R01-R09 and V01-V10 on the agreed devices, documented visual and audio approval, and tested platform guides. Treat lost progress, inaccessible controls, unavoidable collisions, unexpected data transfers or a broken recovery loop as release blockers.
