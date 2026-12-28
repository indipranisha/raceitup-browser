# Computer racing balance review for the staggered grid

These results describe the earlier staggered grid. See the [0.9.7 release notes](Release-0.9.7.md) for the simultaneous start and revised pace rules.

This review covers the changes developed after the desktop and browser 0.9.6 tags. The public 0.9.6 builds use the original grid. See the [implementation notes](https://github.com/indipranisha/RaceItUp/blob/v0.9.6/docs/Computer-Race-Implementation.md) for the original 2,400 starts.

All 24 map and difficulty combinations passed the proposed win-rate tolerances. Each starting position and car was within five percentage points of the corresponding difficulty average. The simulation is a repeatable gameplay test. It cannot predict a child's odds.

## Changes

- Five separate starting paths feed into four racing lanes. The front bumpers start at 0, −0.6 and −1.2 metres. Path rotation and mirroring vary by seed. Rematches keep the same opponents, grid and pickups.
- All five cars receive equal driving force per kilogram in computer races. Their mass, size and suspension still matter in contact. Solo Race and Free Roam keep their original power settings.
- Drivers indicate a planned pass, wait for the opening, check projected front and rear clearance and reconsider a missed chance. They brake for cut-ins and only return to the old lane when it is safe. A rejoining driver clears its previous plan.
- The live position changes immediately. The overtake cue waits for 15 stable physics ticks. Race setup uses each saved car’s actual body and engine preview. Previous-grid records remain visible separately.
- A custom speed limit applies once. At 35 and 45 km/h the old controller slowed down twice and lost every test race. Very low caps make launch timing especially important.

## Full-speed benchmark

The reference player used steering and timed Nitrox. Each of the 24 map and difficulty combinations had 2,500 starts, exactly 500 from each grid position. Cars, levels and distances were distributed as evenly as possible. The same driver scenarios were paired across difficulties. All 60,000 starts finished. The table shows wins including fractional credit for ties and approximate 95% intervals. These results describe the simulated driver.

| Course | Low | Medium | High |
| --- | --- | --- | --- |
| Sunny Coast | 37.64% (35.8–39.6) | 27.96% (26.2–29.8) | 10.60% (9.5–11.9) |
| Orchard Hills | 37.36% (35.5–39.3) | 27.52% (25.8–29.3) | 9.60% (8.5–10.8) |
| Pine Valley | 38.36% (36.5–40.3) | 27.36% (25.6–29.1) | 10.48% (9.3–11.7) |
| Rainbow Town | 38.40% (36.5–40.3) | 28.72% (27.0–30.5) | 9.72% (8.6–10.9) |
| Snowcap Pass | 38.72% (36.8–40.6) | 28.48% (26.7–30.3) | 10.24% (9.1–11.5) |
| World Tour | 43.00% (41.1–44.9) | 32.52% (30.7–34.4) | 11.16% (10.0–12.5) |
| Candy Circuit | 39.12% (37.2–41.0) | 29.88% (28.1–31.7) | 11.44% (10.3–12.7) |
| Car World | 38.88% (37.0–40.8) | 28.60% (26.9–30.4) | 10.52% (9.4–11.8) |
| Overall | 38.94% (38.3–39.6) | 28.88% (28.3–29.5) | 10.47% (10.1–10.9) |

The reference driver recorded at least one contact in 2,220 of 60,000 races (3.70%). Contact includes player mistakes and incidental brushes. The original 2,400-start sample recorded contact in 193 races (8.04%). The two samples use different seeds.

| Starting position | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 1 | 41.33% | 30.15% | 11.32% |
| 2 | 38.30% | 28.62% | 10.40% |
| 3 | 38.52% | 28.35% | 10.10% |
| 4 | 39.52% | 29.12% | 10.32% |
| 5 | 37.00% | 28.15% | 10.20% |

| Car | Low | Medium | High |
| --- | ---: | ---: | ---: |
| Hatchback | 38.25% | 28.67% | 10.13% |
| SUV | 39.51% | 30.74% | 11.25% |
| Truck | 38.66% | 28.62% | 10.49% |
| Sedan | 39.42% | 28.98% | 10.76% |
| Minivan | 39.38% | 28.13% | 10.17% |
| Race car GT | 38.33% | 27.89% | 10.35% |
| Formula 1 | 38.28% | 28.65% | 10.39% |
| Renault Scala | 39.15% | 29.21% | 10.76% |
| Creta II | 39.42% | 29.03% | 9.95% |

| Level | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 1 | 28.80% | 21.20% | 7.95% |
| 2 | 28.35% | 21.52% | 8.20% |
| 3 | 39.77% | 30.90% | 11.78% |
| 4 | 46.38% | 34.10% | 12.07% |
| 5 | 51.38% | 36.67% | 12.35% |

| Course length | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 1000 m | 18.63% | 7.73% | 1.46% |
| 2000 m | 39.70% | 27.22% | 9.01% |
| 2639 m | 43.00% | 32.52% | 11.16% |
| 3000 m | 42.65% | 32.85% | 10.35% |
| 5000 m | 52.43% | 45.65% | 20.66% |

The short and long races differ substantially. At Low, the reference driver won 18.63% over 1 km and 52.43% over 5 km. The test uses a delayed first boost and a fixed range of recharge intervals. Longer races allow more opportunities to catch up. Measure this difference with players before changing the short-race rules.

## Other driving settings

Each speed limit below used 40 starts per difficulty. These are small diagnostic samples. The full-speed target bands do not apply to the capped tests.

| Maximum speed in km/h | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 35 | 57.50% | 15.00% | 2.50% |
| 45 | 52.50% | 27.50% | 2.50% |
| 55 | 47.50% | 30.00% | 5.00% |
| 65 | 65.00% | 35.00% | 7.50% |
| 75 | 50.00% | 20.00% | 10.00% |
| 90 | 70.00% | 55.00% | 27.50% |
| 105 | 67.50% | 42.50% | 12.50% |
| 120 | 70.00% | 50.00% | 32.50% |

A separate full-speed test held the accelerator without steering or Nitrox. All 480 races finished, with no wins. Check whether younger players use boost in the planned human pilot.

## Repeating the test

Use Godot 4.4.1 with a separate user directory per process. The full-speed run used 13 shards, numbered 0 through 12. A single process can reproduce the same schedule.

```sh
godot --headless --path game --script ../tests/competition_balance.gd -- 0 1 2500 1843000 > full.log
python3 tests/competition_report.py --strict full.log
godot --headless --path game --script ../tests/competition_balance.gd -- 0 1 5 588000 35 > limit35.log
godot --headless --path game --script ../tests/competition_balance.gd -- 0 1 20 804000 300 throttle > throttle.log
```

For a restricted speed K use the seed offset 560000 + 800 × K. Keep the output for each speed and input method separate. The full-speed runs began before the custom-limit correction. At full speed the old and revised expressions both use the selected tier cap times the driver’s pace, bounded by the tier cap. A repeat of the first 120 starts after the correction matched all recorded results exactly.

## Rendering and regression checks

With a fresh isolated QA home, run [competition_replay.gd](../tests/competition_replay.gd) using `--max-fps 30`, `60` and `120`. Pass `-- --low` for Low. Compare the REPLAY lines. The packaged M3 Max test ran at 1920 × 1080 with FMOD, mirror, HUD, four rivals, all five cameras and night lighting. Identical controls produced the same order and exact times for all five cars over 1,413 ticks.

| Cap and preset | FPS | Mirror FPS | Frame time p95 | Physics time p95 |
| --- | ---: | ---: | ---: | ---: |
| 30 Low | 29.8 | 19.8 | 34.92 ms | 0.445 ms |
| 60 High | 59.6 | 59.2 | 17.66 ms | 0.231 ms |
| 120 High | 118.5 | 59.5 | 9.70 ms | 0.190 ms |

The capped frame intervals exceeded the nominal frame budgets at the 95th percentile. The physics time was below 4 ms. These figures do not establish low-end PC performance.

Desktop and browser source passed 298 computer-race checks, 3,610 simulation checks, 140 traffic drives, save retry, Nitrox, engine audio and World Tour tests. The Mac package passed the race UI walkthrough. Windows, Linux and macOS exports matched across 406 game resources. Chromium completed a race and restarted from the same grid before the restricted-speed adjustment. The final browser export compiled and the source passed the additional cap test. The localhost origin blocked the external analytics script. The 120-driver human pilot and native Windows and Linux tests of this revision are still open.
