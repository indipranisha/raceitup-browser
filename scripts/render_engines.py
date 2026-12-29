"""Bake RaceItUp's original looping engine effects. Requires Python 3 and NumPy.

Each loop spans 40 four-stroke cycles at 2400 RPM. Cylinder counts and pipe
characteristics are artistic profiles, independent of real vehicle specs.
"""
from pathlib import Path
import wave
import numpy as np

DEST = Path(__file__).resolve().parents[1] / "game/assets/engines"
RATE = 24000
T = np.arange(RATE * 2) / RATE
HZ = np.fft.rfftfreq(len(T), 1 / RATE)
TAU = 2 * np.pi
# Name, firing pulses per two turns, bank imbalance, exhaust and intake
# roll-off (Hz), mechanical texture, gear noise centre (Hz), bank delay.
VOICES = [
    ("hatch", 3, .18, 163, 355, .12, 420, .025),
    ("suv", 6, .48, 121, 245, .10, 350, .09),
    ("truck", 8, .54, 104, 225, .22, 310, .14),
    ("sedan", 4, .09, 142, 310, .07, 390, .01),
    ("van", 5, .23, 126, 265, .14, 325, .04),
    ("gt", 8, .51, 177, 420, .16, 510, .11),
    ("formula", 10, .38, 224, 480, .13, 590, .035),
    ("scala", 4, .16, 171, 365, .10, 455, .04),
    ("creta", 4, .30, 132, 295, .19, 375, .065),
]


def unit(x):
    return x / np.std(x)


def filtered(x, low, high):
    # Circular filtering keeps the join continuous. Broad slopes keep the
    # colour of the pipes from becoming a moving whistle as RPM changes.
    spectrum = np.fft.rfft(x)
    spectrum *= (1 - np.exp(-(HZ / low)**2)) / (1 + (HZ / high)**2)
    spectrum[HZ < 18] = 0
    spectrum[HZ > 3500] = 0
    return unit(np.fft.irfft(spectrum))


def render(name, count, imbalance, pipe, intake, clatter, teeth, uneven):
    rng = np.random.default_rng(sum(name.encode()))

    def noise(low, high):
        return filtered(rng.standard_normal(len(T)), low, high)

    # Use one crank clock for the whole engine. Vary the pressure of each
    # firing instead of modulating the pitch of every cylinder together.
    index = np.arange(40 * count)
    cylinder = index % count
    bank = np.cos(TAU * cylinder * (count // 2) / count)
    # Unequal runners give one pair of firings a little more weight.
    runners = np.cos(TAU * 2 * cylinder / count + .5)
    pressure = (1 + imbalance * bank) * (1 + .24 * runners)
    pressure *= 1 + rng.normal(0, .155, len(index))
    offset = uneven * bank + rng.normal(0, .014, len(index))
    when = np.rint((index + .4 + offset) * RATE / (20 * count)).astype(int)
    impulses = np.zeros_like(T)
    impulses[when] = pressure

    # A short reflection reinforces the low firing orders. Gate turbulent
    # flow and valve noise with the same pressure fronts as the exhaust.
    return_wave = np.roll(impulses, round(RATE * .155 / pipe))
    exhaust = filtered(impulses + .32 * return_wave, 41, pipe)
    pressure_front = filtered(impulses, 115, 450)
    envelope = .64 + .58 * np.maximum(pressure_front, 0)
    rumble = noise(48, pipe * 1.35)
    valves = noise(405, 810) * envelope
    # Composite of the tailpipe and the sharper pulses from the manifold.
    body = exhaust + .29 * pressure_front + .70 * rumble * envelope + clatter * valves

    # Opening the throttle adds a breathier, rougher version of the pulses.
    induction = filtered(impulses, 105, intake)
    load = .92 * induction + noise(110, intake) * envelope + .17 * valves
    # A rolling bearing sound with tooth chatter, no sustained pure tone.
    mesh = noise(teeth * .56, teeth) * (1 + .14 * np.cos(TAU * teeth * T))
    mesh += .52 * noise(85, teeth * .48)

    for layer, x in (("exhaust", body), ("intake", load), ("mesh", mesh)):
        y = filtered(np.tanh(unit(x) * .51), 22, 2600)
        y *= min(.32, .92 / np.max(abs(y)))
        with wave.open(str(DEST / f"{name}_{layer}.wav"), "wb") as stream:
            stream.setparams((1, 2, RATE, 0, "NONE", ""))
            stream.writeframes(np.rint(y * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    DEST.mkdir(exist_ok=True)
    for params in VOICES:
        render(*params)
