"""Bake original CC0 driving effects with Python 3 and NumPy.

Short layered, non-looping PCM for both Godot and FMOD. No source recordings.
"""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'game/assets/driving'
RATE = 32000
T = np.arange(RATE) / RATE
TAU = 2 * np.pi


def noise(rng, low, high):
    """Rounded band edges avoid whistle tones in the friction layers."""
    f = np.fft.rfftfreq(len(T), 1/RATE)
    shape = (1 - np.exp(-(f/low)**2)) * np.exp(-(f/high)**2)
    x = np.fft.irfft(np.fft.rfft(rng.normal(size=len(T))) * shape)
    return x / x.std()


def envelope(start, decay, attack=.001):
    t = np.maximum(0., T-start)
    return (1-np.exp(-t/attack))*np.exp(-t/decay)


def write(name, signal, seconds):
    signal = signal[:round(seconds*RATE)].copy()
    signal[-640:] *= np.linspace(1., 0., 640)**2
    signal = np.tanh(signal)
    data = np.round(signal * (24000 / max(abs(signal)))).astype('<i2')
    with wave.open(str(OUT / (name+'.wav')), 'wb') as stream:
        stream.setparams((1, 2, RATE, len(data), 'NONE', 'PCM'))
        stream.writeframes(data.tobytes())


def impact(rng, hard):
    # Tyre loading, bumper compression and the suspension settling back.
    x = np.zeros_like(T)
    for start, strength in [(0., 1.), (.043, .55), (.123, .23)] if hard else [(0., .8), (.056, .28)]:
        t = np.maximum(0., T-start)
        sweep = (57 if hard else 92)*t + 2.25*(1-np.exp(-37*t))
        pulse = np.sin(TAU*sweep) + .27*np.sin(TAU*1.87*sweep)
        x += strength * (pulse*envelope(start, .083 if hard else .046)
                         + .41*noise(rng, 90, 840)*envelope(start, .04)
                         + .19*noise(rng, 720, 4150)*envelope(start, .012))
    # Short independent metal panel modes and delayed plastic fastener clicks.
    for f in (168, 264, 413, 587, 973):
        x += .104*np.sin(TAU*f*T)*envelope(.008, 26/f)
    if hard:
        for t in (.018, .047, .072, .092, .145, .205, .281, .41):
            x += .22*noise(rng, 320, 3800)*envelope(t, .022)*np.exp(-4*t)
    write('impact' if hard else 'bumper', x, .68 if hard else .34)


def friction(rng):
    # Uneven metal contact and successive ricochets from the road.
    chatter = .62+.21*np.sin(TAU*(34*T+17*T*T))+.13*np.sin(TAU*72*T)
    rub = .23*noise(rng, 420, 4000)+.19*noise(rng, 80, 820)
    for f in (371, 619, 1380):
        rub += .11*np.sin(TAU*f*(T+.05*T*T)+.47*np.sin(120*T))
    write('grind', rub*chatter*envelope(0., .42, .007)*np.clip((.41-T)*11, 0, 1), .415)
    flecks = np.zeros_like(T)
    for t in np.sort(rng.uniform(.025, .49, 19)):
        f = rng.uniform(640, 3200)
        flecks += (.35*noise(rng, 800, 5400)+np.sin(TAU*f*T))*envelope(t, .011)*np.exp(-4*t)
    write('flecks', flecks, .57)
    # A short air wake crossing the driver when a fast opponent passes.
    wake = .31*noise(rng, 60, 510)+.07*noise(rng, 420, 2400)
    write('wake', wake*np.exp(-((T-.13)/.094)**2)*np.minimum(1., T/.025), .39)


if __name__ == '__main__':
    rng = np.random.default_rng(970)
    impact(rng, False)
    impact(rng, True)
    friction(rng)
