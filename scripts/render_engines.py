"""Edit the CC0 field recordings into RaceItUp loops with Python 3 and NumPy.

Inputs in art/engines are mono 24 kHz trims. See game/assets/Engine-Recordings.txt
for the original recordings and time ranges. Rebuilding needs no network access.
"""
import argparse
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
TAKES = ROOT / "art/engines"
DEST = ROOT / "game/assets/engines"
RATE = 24000
FRAMES = 2 * RATE
HZ = np.fft.rfftfreq(FRAMES, 1 / RATE)

# Playback rate at 2400 dashboard RPM, rumble cut, body and load roll-offs (Hz).
# The old clip suffixes identify mixer channels, not microphone positions.
PROFILES = {
    "hatch":   (.88,  38, 236, 420),
    "suv":     (.75,  30, 182, 350),
    "truck":   (1.32, 42, 290, 375),
    "sedan":   (1.,   44, 240, 394),
    "van":     (1.72, 73, 235, 358),
    "gt":      (1.17, 39, 330, 465),
    "formula": (1.,   88, 435, 665),
    "scala":   (1.06, 37, 264, 410),
    "creta":   (1.48, 46, 240, 363),
}

# Observed engine harmonics on the accelerating takes. Integrating the
# frequency gives the position of each pulse. Read the original waveform
# at uniform pulse intervals so the car controls the acceleration only once.
# Entries give target Hz, seconds between measurements and measured Hz.
TRACKS = {
    "sedan": (84, .05, [79, 78, 77, 78, 79, 81, 84, 87, 89, 92, 95, 97, 100,
                        102, 105, 108, 113, 118, 122, 126, 134]),
    "sedan_load": (168, .05, [182, 194, 204, 211, 217, 223, 227, 233, 238, 244,
                              249, 256, 265, 275, 285, 295, 303, 312, 316, 322, 327, 330]),
    "truck_load": (71, .05, [81, 79, 82, 85, 91, 95, 99, 105, 110, 115, 114,
                             113, 109, 105, 102, 99, 96, 94, 96, 97, 100, 103,
                             108, 113, 114, 111, 108, 104, 102, 98, 95, 92, 88]),
    "formula": (296, .1, [494, 497, 502, 500, 494, 498, 497, 489, 485, 460, 455,
                          453, 464, 469, 466, 480, 483, 472, 472, 486, 482, 497, 515]),
}


def read_take(name, rate):
    with wave.open(str(TAKES / (name + ".wav")), "rb") as stream:
        if stream.getparams()[:3] != (1, 2, RATE):
            raise ValueError(f"Unexpected recording format for {name}")
        x = np.frombuffer(stream.readframes(stream.getnframes()), "<i2").astype(float)
    # Remove content above the useful range before any speed-up.
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    spectrum = np.fft.rfft(x - x.mean())
    x = np.fft.irfft(spectrum / (1 + (f / 5200)**12), n=len(x))
    frame = np.arange(len(x))
    if name in TRACKS:
        target, step, measured = TRACKS[name]
        hz = np.interp(frame, np.arange(len(measured)) * step * RATE, measured)
        position = (np.cumsum(hz) - hz[0]) / target
    else:
        position = frame / rate
    return np.interp(np.arange(position[-1]), position, x)


def loop(x):
    # Find a join with matching pulse phases near the two-second mark.
    # Short sedan takes repeat twice. Resample the joined cycle to fit the
    # import length exactly, including interpolation across its last frame.
    overlap = int(.085 * RATE)
    repeats = 1 if len(x) >= FRAMES + overlap else 2
    length = FRAMES // repeats
    margin = int(.025 * RATE)
    if len(x) < length + margin + overlap:
        raise ValueError("Recording too short for a clean overlap")
    start = (len(x) - length - margin - overlap) // 2
    x = x[start:]
    head = x[:overlap]
    ends = x[length-margin:length+margin+overlap]
    score = np.correlate(ends, head, "valid")
    energy = np.r_[0., np.cumsum(ends**2)]
    score /= np.sqrt(energy[overlap:] - energy[:-overlap])
    size = length - margin + np.argmax(score)
    cycle = x[:size].copy()
    weight = .5 - .5 * np.cos(np.linspace(0, np.pi, overlap))
    cycle[:overlap] = (1 - weight) * x[size:size+overlap] + weight * head
    return np.tile(np.interp(np.arange(length) * size / length,
                             np.arange(size + 1), np.r_[cycle, cycle[0]]), repeats)


def equalize(x, low, high, texture=False):
    # Circular EQ preserves the seam. Control narrow resonances in the
    # mechanical layer so gear-specific playback cannot produce a whistle.
    spectrum = np.fft.rfft(x)
    spectrum *= (1 - np.exp(-(HZ / low)**4)) / (1 + (HZ / high)**3)
    if not texture:
        # Preserve the rattle and air in close-miked recordings. A single
        # strong firing frequency can otherwise mask everything on a phone.
        mids = HZ > 280
        shelf = 1 - np.exp(-(HZ / 335)**4)
        # Broad high shelf with a cap for recordings with very little treble.
        boost = min(5., .52 * np.linalg.norm(spectrum) / np.linalg.norm(spectrum[mids]))
        spectrum *= 1 + max(0., boost - 1) * shelf
        limit = .40 * np.linalg.norm(spectrum)
        spectrum *= np.minimum(1., limit / np.maximum(abs(spectrum), 1e-9))
    if texture:
        ceiling = np.sqrt(np.convolve(abs(spectrum)**2, np.ones(241) / 241, "same"))
        spectrum *= np.minimum(1., 1.8 * ceiling / np.maximum(abs(spectrum), 1e-9))
    y = np.fft.irfft(spectrum)
    # Slow gain compensation removes level swings from the original run.
    envelope = np.sqrt(np.maximum(0., np.fft.irfft(np.fft.rfft(y*y) * np.exp(-(HZ/3)**2))))
    y /= np.maximum(envelope, .4 * y.std())
    return .91 * np.tanh(.29 * y)


def encode(x):
    data = BytesIO()
    with wave.open(data, "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", ""))
        stream.writeframes(np.rint((x - x.mean()) * 32767).astype("<i2").tobytes())
    return data.getvalue()


def render():
    for name, (rate, low, body, load) in PROFILES.items():
        base = loop(read_take(name, rate))
        pulling = base
        if name + "_load" in TRACKS:
            pulling = loop(read_take(name + "_load", rate))
        yield name + "_exhaust.wav", encode(equalize(base, low, body))
        yield name + "_intake.wav", encode(equalize(pulling, low * 2.8, load))
        yield name + "_mesh.wav", encode(equalize(pulling, 490, 1750, texture=True))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verify the shipped edits without writing")
    args = parser.parse_args()
    for line in (TAKES / "SHA256SUMS").read_text().splitlines():
        digest, filename = line.split()
        if sha256((TAKES / filename).read_bytes()).hexdigest() != digest:
            raise SystemExit("Unexpected source recording " + filename)
    DEST.mkdir(exist_ok=True)
    for filename, data in render():
        path = DEST / filename
        if args.check:
            if data != path.read_bytes():
                raise SystemExit("Recording edit mismatch for " + filename)
        else:
            path.write_bytes(data)
    print("Verified" if args.check else "Wrote", 3 * len(PROFILES), "engine loops")


if __name__ == "__main__":
    main()
