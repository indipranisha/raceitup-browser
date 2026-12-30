"""Check the baked loops at their 2400 RPM reference. Run with Python and NumPy."""
from pathlib import Path
import wave

import numpy as np


def check(path):
    with wave.open(str(path), "rb") as stream:
        assert stream.getparams()[:4] == (1, 2, 24000, 48000), path
        signal = np.frombuffer(stream.readframes(48000), "<i2") / 32768
    assert .2 < signal.std() < .4 and abs(signal).max() < .95, path
    assert abs(signal[-1] - signal[0]) <= abs(np.diff(signal)).max(), path

    assert abs(signal.mean()) < .0001, f"DC offset in {path.name}"
    levels = signal.reshape(16, -1).std(axis=1)
    assert levels.max() < 1.8 * levels.min(), f"pulsing level in {path.name}"
    assert "edit/loop_mode=2" in Path(str(path) + ".import").read_text(), path

    # Two seconds of periodic PCM gives 0.5 Hz per bin. The firing pulses
    # should lead the exhaust, with the intake broad and the gears unpitched.
    hz = np.fft.rfftfreq(len(signal), 1 / 24000)
    power = abs(np.fft.rfft(signal))**2
    power /= power.sum()
    if path.stem.endswith("_mesh"):
        assert power.max() < .03, f"gear whistle in {path.name}"
    elif path.stem.endswith("_exhaust"):
        assert power.max() < .35, f"single frequency dominates {path.name}"
        assert power[(hz >= 40) & (hz < 300)].sum() > .70, f"thin exhaust in {path.name}"
    else:
        assert power[hz >= 400].sum() < .45, f"bright intake in {path.name}"


if __name__ == "__main__":
    directory = Path(__file__).resolve().parents[1] / "game/assets/engines"
    files = sorted(directory.glob("*.wav"))
    motors = "hatch suv truck sedan van gt formula scala creta".split()
    expected = {f"{name}_{layer}" for name in motors for layer in ("exhaust", "intake", "mesh")}
    assert {file.stem for file in files} == expected, "incomplete recorded fleet"
    credits = (directory.parent / "Engine-Recordings.txt").read_text()
    for name in motors:
        assert f"({name})" in credits, f"missing recording credit for {name}"
    for file in files:
        check(file)
    print(f"Checked {len(files)} engine loops")
