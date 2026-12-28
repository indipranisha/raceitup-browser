# Race Against Computer difficulty calibration

RaceItUp 0.9.7 · Desktop and browser · 28 December 2026

The simulated driver won **39.48%, 29.20% and 9.61%** of races on Low, Medium and High. All eight courses passed the target ranges. Results apply to the full-speed setting with default assists and a reference driver who steers, reacts to slower cars and uses Nitrox. Individual results depend on driving skill and settings. Human playtesting remains open.

## Starting fifth

Each front bumper starts on the same line. The game shuffles five clear starting paths independently of the grid numbers. The number sets the initial order on the HUD. It gives no priority when merging, and drivers with equal finish times share a place.

On each map and difficulty, a paired test changed only the player's grid number from first to fifth. All 24 pairs returned the same place and finish time. In the larger sample each slot has 4,000 different races per difficulty. Those samples can produce different rates even when changing the number alone has no effect.

| Starting slot | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 1 | 39.10% | 29.52% | 9.85% |
| 2 | 39.70% | 29.15% | 8.97% |
| 3 | 40.33% | 30.68% | 9.95% |
| 4 | 39.73% | 28.95% | 10.07% |
| 5 | 38.52% | 27.68% | 9.20% |
| Slots 1–4 combined | 39.71% | 29.57% | 9.71% |
| Fifth minus slots 1–4 (percentage points) | -1.19 | -1.90 | -0.51 |

The review limit for fifth versus slots 1–4 is two percentage points in either direction. Every slot and car model also passed the five-point limit against the corresponding difficulty mean.

## Map results

The targets are 40% on Low, 30% on Medium and 10% on High. The benchmark allows a difference of four percentage points on each map and two points overall. Win rates must decrease at each difficulty step on every course. Parentheses show approximate 95% Wilson intervals. A tie for first earns equal shares of one win.

| Course | Low | Medium | High |
| --- | --- | --- | --- |
| Sunny Coast | 39.92% (38.0–41.9) | 29.44% (27.7–31.3) | 10.28% (9.1–11.5) |
| Orchard Hills | 39.04% (37.1–41.0) | 28.52% (26.8–30.3) | 9.44% (8.4–10.6) |
| Pine Valley | 40.24% (38.3–42.2) | 28.84% (27.1–30.6) | 10.24% (9.1–11.5) |
| Rainbow Town | 38.96% (37.1–40.9) | 28.52% (26.8–30.3) | 9.24% (8.2–10.4) |
| Snowcap Pass | 37.80% (35.9–39.7) | 28.56% (26.8–30.4) | 9.60% (8.5–10.8) |
| World Tour | 40.84% (38.9–42.8) | 30.68% (28.9–32.5) | 10.08% (9.0–11.3) |
| Candy Circuit | 37.76% (35.9–39.7) | 28.64% (26.9–30.4) | 8.28% (7.3–9.4) |
| Car World | 41.24% (39.3–43.2) | 30.36% (28.6–32.2) | 9.72% (8.6–10.9) |
| Overall | 39.48% (38.8–40.2) | 29.20% (28.6–29.8) | 9.61% (9.2–10.0) |

## Pace and race configuration

Each CPU driver chooses a target pace before the start using difficulty, course length and speed level. A short sprint offers fewer chances to recover from a missed boost. The controller accounts for this while preserving the shared speed limit. It does not use the player's results or running position to set pace.

| Distance | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 1 km | 40.11% | 28.25% | 7.25% |
| 2 km | 40.59% | 30.22% | 9.14% |
| World Tour lap | 40.84% | 30.68% | 10.08% |
| 3 km | 40.48% | 31.20% | 11.09% |
| 5 km | 35.93% | 26.26% | 10.70% |

| Speed level | Low | Medium | High |
| --- | ---: | ---: | ---: |
| 1 | 38.48% | 30.27% | 8.60% |
| 2 | 40.88% | 30.68% | 9.70% |
| 3 | 39.02% | 28.70% | 10.72% |
| 4 | 40.33% | 28.60% | 9.45% |
| 5 | 38.67% | 27.73% | 9.57% |

| Car | Low | Medium | High |
| --- | ---: | ---: | ---: |
| Hatchback | 38.97% | 29.34% | 9.50% |
| SUV | 39.06% | 28.71% | 9.14% |
| Truck | 39.29% | 28.67% | 9.09% |
| Sedan | 38.66% | 28.71% | 10.13% |
| Minivan | 39.69% | 29.12% | 9.63% |
| Race car GT | 40.44% | 30.36% | 9.63% |
| Formula 1 | 41.43% | 30.86% | 10.08% |
| Renault Scala | 40.23% | 28.58% | 9.81% |
| Creta II | 37.49% | 28.40% | 9.50% |

The target ranges apply to each map averaged over race settings. Individual distances and speed levels can vary. For comparison, the [earlier staggered grid](Computer-Race-Balance.md) yielded 18.63%, 7.73% and 1.46% over 1 km and 52.43%, 45.65% and 20.66% over 5 km.

## Other driving conditions

Two separate checks used 200 starts per difficulty each. These small samples show how different inputs and speed restrictions affect the race. They are excluded from the calibration totals.

| Setting | Low | Medium | High |
| --- | ---: | ---: | ---: |
| Full speed, throttle alone | 0.00% | 0.00% | 0.00% |
| 90 km/h, reference inputs | 62.00% | 42.50% | 23.25% |

## Reproduce the benchmark

All 60,000 starts finished. The test used 2,500 starts per course and difficulty, including 500 per grid slot. Each difficulty used the same scenarios. Five speed levels, nine cars and the available distances were distributed as evenly as possible. World Tour always uses one lap. Validation used a fresh seed range with fixed CPU settings.

Run these commands from either project root with Godot 4.4.1 in a disposable test home after importing the project. To run in parallel, replace the first two arguments after `--` with a zero-based shard index and the total number of shards. Pass all shard logs to the report command together.

```sh
godot --headless --path game --script ../tests/competition_balance.gd -- 0 1 2500 6194000 > full.log
python3 tests/competition_report.py --strict full.log
godot --headless --path game --script ../tests/competition_balance.gd -- 0 1 25 7200000 300 throttle > throttle.log
godot --headless --path game --script ../tests/competition_balance.gd -- 0 1 25 7200000 90 > capped.log
```

The desktop and browser projects use the same simulation code. Each passed 351 competition checks, 3,620 simulation checks and the race menu walkthrough. The 60,000-start benchmark ran once on the shared simulation.
