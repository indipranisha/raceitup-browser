"""Bake RaceItUp's original looping engine effects. Requires Python 3 and NumPy.

The voices are artistic profiles, independent of real vehicle specifications.
All sources are periodic over two seconds at the 2400 RPM reference. Vary pulse
timing and pressure over many cycles so a held throttle doesn't sound static.
"""
from pathlib import Path
import wave
import numpy as np

DEST = Path(__file__).resolve().parents[1] / "game/assets/engines"
RATE = 24000
T = np.arange(RATE * 2) / RATE
HZ = np.fft.rfftfreq(len(T), 1 / RATE)
TAU = 2 * np.pi
# Name, apparent firing pulses per two turns, pulse imbalance, pipe and intake
# resonances (Hz), mechanical clatter, tooth frequency, uneven exhaust spacing.
VOICES = [
    ("hatch", 3, .18, 170, 430, .18, 472, .025),
    ("suv", 6, .48, 82, 184, .14, 395, .11),
    ("truck", 8, .52, 75, 175, .38, 335, .15),
    ("sedan", 4, .07, 151, 325, .09, 513, .008),
    ("van", 5, .20, 101, 212, .23, 365, .035),
    ("gt", 8, .41, 145, 495, .22, 642, .105),
    ("formula", 10, .18, 335, 695, .17, 782, .01),
    ("scala", 4, .14, 225, 480, .12, 566, .033),
    ("creta", 4, .32, 110, 345, .42, 428, .075),
]


def unit(x):
    return x / np.std(x)


def band(centre, width):
    return 1 / (1 + ((HZ - centre) / width) ** 2)


def filter_band(x, response):
    spectrum = np.fft.rfft(x) * response
    spectrum[HZ < 17] = 0
    # Leave headroom for resampling at redline.
    spectrum[HZ > 3500] = 0
    return unit(np.fft.irfft(spectrum))


def render(name, count, imbalance, pipe, intake, clatter, teeth, uneven):
    rng = np.random.default_rng(sum(name.encode()))

    def noise(centre, width):
        return filter_band(rng.standard_normal(len(T)), band(centre, width))

    # Each cylinder has a stable signature plus cycle-to-cycle variation.
    phase = TAU * T
    cycles = 20*T + .012*np.sin(phase*2.5) + .006*np.sin(phase*6)
    index = np.arange(40*count)
    cylinder = index % count
    weight = 1 + imbalance*np.cos(TAU*cylinder/count*max(1, count//2))
    weight += rng.normal(0, .135, len(index))
    offset = uneven*np.where(cylinder % 2, 1, -1) + rng.normal(0, .026, len(index))
    impulses = np.zeros_like(T)
    when = np.interp((index+.4+offset)/count, cycles, np.arange(len(T)))
    impulses[when.round().astype(int)] = weight

    # Unequal primary pipes, a return wave, and a noisy pressure front.
    pulses = impulses + .45*np.roll(impulses, round(RATE*.39/pipe))
    exhaust = filter_band(pulses, band(pipe, pipe*.65)+.42*band(pipe*2.6, pipe))
    growl = noise(pipe*1.6, pipe*.85)
    valve = filter_band(impulses, band(1150, 390))
    # The engine mount and exhaust headers transmit lower orders of the shaft.
    shaft = np.sin(TAU*cycles*2) + .63*np.sin(TAU*cycles*3+.8)
    mount = (.24 + imbalance)*shaft*(1+.22*noise(25, 18))
    body = exhaust + .31*growl + clatter*valve + mount
    body += .14*noise(640, 330)*(.7+.3*exhaust)
    # Induction becomes more audible as the driver opens the throttle.
    induction = filter_band(impulses, band(intake, intake*.39)+.34*band(2.3*intake, intake*.47))
    air = noise(intake*1.45, intake*.9)
    load = induction + (.56+.21*induction)*air + .18*noise(1320, 580)
    load += .44*growl + .25*valve + .34*mount
    # The gear mesh has a narrow whine, shaft sidebands and bearing noise.
    tooth_phase = teeth*phase + .25*np.sin(phase*40) + .35*np.sin(phase*3)
    mesh = np.sin(tooth_phase) + .23*np.sin(2*tooth_phase)
    mesh += .43*noise(teeth, 44) + .26*noise(teeth*.52, 100)
    for layer, x in (("exhaust", body), ("intake", load), ("mesh", mesh)):
        y = filter_band(np.tanh(unit(x)*.72), np.ones_like(HZ))
        y *= min(.32, .92 / np.max(abs(y)))
        with wave.open(str(DEST / f"{name}_{layer}.wav"), "wb") as stream:
            stream.setparams((1, 2, RATE, 0, "NONE", ""))
            stream.writeframes(np.rint(y*32767).astype("<i2").tobytes())


if __name__ == "__main__":
    DEST.mkdir(exist_ok=True)
    for params in VOICES:
        render(*params)
