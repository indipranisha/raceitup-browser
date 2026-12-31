# RaceItUp gameplay changes for 0.10.5

This browser build is based on 35990926d6daa93c0826f6b1d2c72e14e6d7c817. Open game/project.godot in Godot 4.4.1, let Godot import the assets, then run the main scene. Use a separate driver for testing. A browser export also needs the fleet and tracks packs. The headless tests use an isolated profile.

## What to try

- **Cinematic start.** Start a new computer race. The six shots use the live starting grid. Skip during the wheel close-up, then test the short version with Reduced motion enabled. The race clock and cars wait for the countdown.

- **Race Against Computer.** Start with Candy Circuit, High, 2 km. Read the indicated lane from left to right, follow the item chains and wait for space when another car is beside you. The marked line starts after the opening pair of items. All four cars lose some exit speed when running wide. The effect is smallest on Low, largest on High. Use short Nitrox bursts and release Shift before boosting again. Rematch keeps the grid and goes directly to the countdown.
- **Solo Race.** Finish to keep your stamp, with assistance if you wish. Earn up to three medals for each map and level. Make a clean overtake after changing lanes, collect at least five items per kilometre or change lanes and beat the displayed pace target. Medals accumulate across drives. Once you have all 35 stamps, open the podium for Medal Hunt, replay or a three-race Champion Cup. The cup uses High difficulty and Champion speed. Standings are for the current session. Each finish still goes into Race records.
- **Free Roam.** Take a 60-second challenge, then use Pause to start another or hide it. Try the Rejoin button after a crash. Computer races retain their fixed repair duration and offer Hide. Random Free Roam adds Drive now and Reroll.
- **World Tour.** Follow the star guide along the outer and inner roads. Tap toward a junction when prompted. Junction help is independent of lane centring. Turn it off in Settings → Driving aids to steer through the turn yourself. The same menu controls free-drive goals and keyboard-only display. Show hints controls route guidance.
- **Progress.** Collection now reads completed computer drives and keeps the highest item count for each card. Old saves may contain only the most recent race's item count and a finish total. Earlier unrecorded items cannot be reconstructed. Prior computer times stay visible under Previous rules. New records keep the fastest time with its place and the best place with its time.

## Retest

From this directory with Godot 4.4.1 on the path, after asset import, use an isolated QA home. The new checks use temporary profile names.

```sh
godot --headless --path game --script ../tests/gameplay_review.gd
godot --headless --path game --script ../tests/gameplay_records.gd
godot --headless --path game --script ../tests/campaign_review.gd
godot --headless --path game --script ../tests/review_matrix.gd
```

For a shorter comparison append `-- pulse 2000` or `-- attack 2000` to the matrix command. Each covers 120 computer races. The full script prints 1,471 records. R rows give style, route, level, car, seed, opponent tier, metres, place, finish microseconds, first-to-second gap in microseconds, contacts, items, steering ticks and a rival lane-change flag. S rows give style, route, level, car, seed, configured metres, elapsed ticks, contacts, repairs, items, score, steering ticks, gate circuits, stars and regions. The clock runs at 60 physics ticks per second.

The full matrix covers 1,155 computer races, 210 Solo runs, 70 regular Free Roam drives, 21 Random Free Roam configurations and 15 World Tour samples. Random Free Roam offers 90, 120 and 150 km/h. World Tour uses a fixed outer lap for competition and its own exploration route for free driving.

## Gameplay verification against the 0.10.4 baseline

Godot 4.4.1 headless WebAssembly ran the desktop and browser sources with isolated saves. All 1,471 unique results matched across projects. The first 575 rows came from the distance sweep. Separate batches completed the other 896 cases. Duplicate work was stopped after comparison. Checks covered finish times, places, elapsed ticks, scenario counts and matching results. The runs did not measure native rendering, mobile latency, audio or human preferences.

| Review finding | Change and observed result |
|---|---|
| Fixed Nitrox timing | Marked exit lanes affect all four cars. High wins without steering fell from 123/145 to 25/145. |
| Passive rivals | Rivals changed lanes in 419/435 timed races. Contacts rose from 0 to 20. |
| Lost computer rewards | Two identical Candy Circuit wins retained the trophy and a best of 19 items after reload. |
| Completion alone | Cruise and throttle each retained 35 stamps without medals. An active Solo run earned all three medals. |
| Slow opening | Passing cues and faster starter traffic reduced mean Level 1 throttle time from 163.6 to 92.9 seconds over 2 km. |
| Cruiser transition | Brake instruction and optional automatic slowing accompany manual driving. Cruise had zero contacts across 35 drives. Level 3 throttle alone still had 56 contacts over seven maps. |
| Pickup disadvantage | Active steering won 22/40 High races, all 22 without contact. Fixed timing won 6/40. Active wins were 24/40 before the change. |
| Similar courses | Roads use distinct bend and sweep periods with marked pickup chains. Human recognition remains untested. |
| Tour direction | The planned route collected 30 stars and four passes at all five levels. |
| Junction controls | Taps reached 14 junctions at every level with lane centring on and off. |
| Campaign ending | The last stamp opens the podium path. A three-round cup saved all finishes. |
| Locked boost | A full locked tank displays a release prompt. |
| Repair delay | Casual Rejoin restored control in two ticks after selection. Computer repair timing stayed fixed. |
| Repeat starts | Rematch kept the grid and countdown. Random reroll and instant launch worked. |
| Free drive goals | The timed goal could be hidden, restarted and earned. |
| Gap clarity | The HUD named the adjacent rival and keyboard-only mode hid driving pads. |
| Record context | Reload preserved fastest time with place and best place with time. Solo details named improvements. |

The gameplay flow, record, competition, simulation, traffic recovery and save recovery suites passed 42, 19, 326, 4,028, 4,089 and 114 checks respectively per project. Scene checks ran without screenshots using local imported assets. Renderer-dependent replay benchmarks and packaged application checks remain outside this run.
