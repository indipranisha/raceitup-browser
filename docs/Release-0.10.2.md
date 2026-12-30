## What's new

- All nine cars have distinct recorded engines. The GT uses an AC Cobra 427 and the Formula car uses a Red Bull Renault V8. The Scala uses a Renault 19 recording and the Creta II uses a diesel donor.
- Engine pitch follows RPM over a narrower range. Mechanical sounds ease off at the speed limit and return as Nitrox builds.
- The automatic gearbox now adapts to your speed limit. With a 90 km/h cap, it shifts into sixth at 72 km/h and settles at 3,000 RPM at 90 km/h.

See the [recording credits](https://github.com/indipranisha/raceitup-browser/blob/v0.10.2/game/assets/Engine-Recordings.txt) for all nine sources and donor vehicles.

[Play RaceItUp in the browser](https://raceitup.prateekdubey.in/run/)

## Installation

Reload the game page without clearing site data to keep saved drivers, cars and scores.

## Rebuilding the sounds

Run `python3 scripts/render_engines.py` with NumPy to rebuild the 27 loops from the short source clips in `art/engines`. Only the finished WAVs and credits ship with the game. File names, two-second loop lengths and 24 kHz mono imports stay the same.
