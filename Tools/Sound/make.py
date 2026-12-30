# make.py <folder>: the app's six small sounds, each a mechanism and not a melody. Needs numpy; afconvert packs them.
import subprocess, sys, tempfile, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(3)


def decay(n, attack, d): t = np.arange(n) / SR; return np.minimum(t / attack, 1) * np.exp(-t / d)
def tone(n, f, d): return np.sin(2 * np.pi * f * np.arange(n) / SR) * np.exp(-np.arange(n) / SR / d)
def noise(n, low, high):
    f = np.fft.rfft(rng.standard_normal(n)); w = np.fft.rfftfreq(n, 1 / SR); f[(w < low) | (w > high)] = 0
    y = np.fft.irfft(f, n); return y / np.abs(y).max()


def tick():
    """A pawl slipping off a tooth."""
    n = int(.06 * SR); return .42 * noise(n, 1800, 7000) * decay(n, .0004, .004) + .25 * tone(n, 2350, .006) + .18 * tone(n, 1240, .010)
def land():
    """A drum seating: a low knock and a small rattle."""
    n = int(.22 * SR); y = .55 * tone(n, 196, .030) + .3 * tone(n, 410, .018) + .28 * noise(n, 700, 4200) * decay(n, .0006, .010)
    k = int(.028 * SR); y[k:] += .16 * noise(n - k, 1500, 5200) * decay(n - k, .0004, .006); return y
def press():
    """A key bottoming out."""
    n = int(.14 * SR); return .6 * tone(n, 150, .022) + .34 * noise(n, 400, 3200) * decay(n, .0005, .007) + .2 * tone(n, 620, .009)
def graze():
    """The scale dropping into its next line: stiff, low and over at once, like the collar of a good grinder."""
    n = int(.03 * SR); return .55 * tone(n, 720, .005) + .3 * noise(n, 900, 4200) * decay(n, .0003, .003) + .15 * tone(n, 1650, .003)
def lift():
    """A key let up by its spring: the press again, smaller and higher."""
    n = int(.10 * SR); return .45 * tone(n, 262, .014) + .3 * noise(n, 900, 5200) * decay(n, .0004, .005) + .2 * tone(n, 990, .007)
def done():
    n = int(1.6 * SR); y = np.zeros(n)
    for i, (f, g) in enumerate([(392, .2), (587.3, .18)]):
        k = int(i * .13 * SR); m = n - k
        y[k:] += g * (tone(m, f, .42) + .35 * tone(m, f * 2.01, .18) + .12 * tone(m, f * 3.9, .05)) * np.minimum(np.arange(m) / SR / .003, 1)
    return y


for make, loud in ((tick, .16), (land, .4), (press, .38), (done, .32), (graze, .11), (lift, .2)):
    y = make(); y = y / np.abs(y).max() * loud
    with tempfile.NamedTemporaryFile(suffix=".wav") as file:
        w = wave.open(file.name, "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y * 32767).astype("<i2").tobytes()); w.close()
        subprocess.run(["afconvert", "-f", "caff", "-d", "LEI16", file.name, f"{sys.argv[1]}/{make.__name__}.caf"], check=True)
