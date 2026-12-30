# finish.py <raw folder> <Art.xcassets>: develops what bench baked into the app's images.
# base  what is behind the parts: the well they sit in, and how the panel darkens or brightens near them, as
#       black or white of some strength, so it sits on a panel of any colour.
# cover where a part is, which is not only over its well: what stands out hides some of the panel.
# lit   how much light falls on a part, laid over its colour.
# shine the light it mirrors, on top.
# shade what a raised key takes from everything round it.
import json, os, sys
import numpy as np
from PIL import Image

raw, out = sys.argv[1], sys.argv[2]
W, H, PPU = 1206, 780, 300
PANEL = {"day": 214, "night": 44}  # As grey; `Palette` has them.
PALE = {"day": 254, "night": 86}  # The colour of a part before light falls on it; `Enamel` has them.
PART = {"day": 1.12, "night": 4.9}  # How much more of the light a part gives back than the panel does.
CORNER = .13
KNEE = .84
MIDDLING = {"day": .5, "night": 1.5}
Y, X = np.mgrid[0:H, 0:W]
x, y = (X + .5 - W / 2) / PPU, (Y + .5 - H / 2) / PPU


def rounded(hx, hy, r):
    qx, qy = np.abs(x) - hx + r, np.abs(y) - hy + r
    return np.minimum(np.maximum(qx, qy), 0) + np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) - r


def slot(name):
    """How far outside its opening each pixel is."""
    if name.startswith("wheel"):
        n = int(name[5:])
        return rounded(min(1.2 * n, 3.5) / 2, .75, CORNER)
    if name.startswith("bar"): return rounded(1.75, .36, CORNER)
    return np.hypot(x, y) - .75 if name.startswith("key") else rounded(1.75, .5, CORNER)


def soft(a, s):
    r = int(s * 3) + 1
    k = np.exp(-.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum()
    p = np.pad(a, r, mode="edge")
    p = sum(w * p[:, i:p.shape[1] - 2 * r + i] for i, w in enumerate(k))
    return sum(w * p[i:p.shape[0] - 2 * r + i, :] for i, w in enumerate(k))


def srgb(v):
    v = np.clip(v, 0, None)
    return np.where(v <= .0031308, v * 12.92, 1.055 * v ** (1 / 2.4) - .055)


def linear(c): return ((c + .055) / 1.055) ** 2.4


def read(name, look, part):
    a = np.fromfile(f"{raw}/{name}-{look}-{part}.raw", "<f4").reshape(H, W, 4).astype(float)
    return a[..., :3].mean(-1), a[..., 3]


def save(image, title, look, scale=1):
    """One image set per picture, with its day and night in it."""
    folder = f"{out}/{title}.imageset"; os.makedirs(folder, exist_ok=True)
    # A bar is stretched between its corners, so its pictures are told their size: 402 points by 260.
    size = {}
    if title.startswith("bar"): scale, size = (1, {"scale": "3x"}) if scale == 1 else (2 / 3, {"scale": "2x"})
    if scale != 1: image = image.resize((round(W * scale), round(H * scale)), Image.LANCZOS)
    image.save(f"{folder}/{look}.png")
    images = [{"idiom": "universal", "filename": f"{f}.png"} | size | ({"appearances": [{"appearance": "luminosity", "value": "dark"}]} if f == "night" else {})
              for f in ("day", "night") if os.path.exists(f"{folder}/{f}.png")]
    # iOS 26 reads the soft edges of a lossy picture wrongly, and draws them as a white halo.
    json.dump({"images": images, "info": {"author": "xcode", "version": 1}, "properties": {"compression-type": "lossy" if image.mode == "L" else "lossless"}}, open(f"{folder}/Contents.json", "w"), indent=2)


def grey(a): return Image.fromarray((np.clip(a, 0, 1) * 255).round().astype("uint8"), "L")
def veil(tone, alpha): return Image.fromarray((np.clip(np.dstack([tone, alpha]), 0, 1) * 255).round().astype("uint8"), "LA")


ALBEDO = {"day": .795, "night": .056}


def tone(v, look): return srgb(v * linear(PANEL[look] / 255))


def smooth(v): v = np.clip(v, 0, 1); return v * v * (3 - 2 * v)


def reach(d):
    """Shadows run out before the picture does."""
    return smooth(1 - (d - .06) / .46) * smooth((W / 2 / PPU - np.abs(x)) / .2)


def develop(name, look):
    panel, pale, d = PANEL[look] / 255, PALE[look] / 255, slot(name)
    base, bare = read(name, look, "base")
    (lit, cover), (shine, _) = read(name, look, "lit"), read(name, look, "shine")
    far = base[:40].mean()
    cover = np.clip(1 - bare, 0, 1)
    around = np.where(bare > .02, base / np.maximum(bare, .02), 0) / far
    # The panel has no grain.
    t = tone(np.where((d > .05) & (bare > .999), soft(around, 3.2), around), look)
    white = t > panel
    alpha = np.where(white, (t - panel) / (1 - panel) * .8, 1 - t / panel) * reach(d) * (bare > .02)
    inside = d <= 0
    save(veil(np.where(inside, t, white), np.where(inside, 1, alpha)), f"{name}-base", look)
    save(veil(np.ones_like(cover), cover), f"{name}-cover", look)
    # Past its edge a part goes on as it was, so nothing dark creeps in from outside.
    whole = np.maximum(soft(cover, 1.4), 1e-3)
    fell, gleam = (soft(a * PART[look] ** k, 1.4) / whole / far for a, k in ((lit * ALBEDO[look], 1), (shine, 0)))
    if name.startswith("bar"):
        # The few rows that are stretched to make it taller have no grain, or it would show as streaks.
        k = np.ones(61) / 61; ease = smooth(np.minimum(X[0] - 200, 920 - X[0]) / 60)
        for part in (fell, gleam):
            for row in part[441:459]: row += (np.convolve(row, k, "same") - row) * ease
    fell = tone(fell, look) / pale
    # The brightest of it is let down gently, as film does.
    save(grey(np.where(fell > KNEE, KNEE + (1 - KNEE) * (1 - np.exp((KNEE - fell) / (1 - KNEE))), fell)), f"{name}-lit", look, .5)
    # What it mirrors is as strong on any paint, so it is measured on a middling one.
    save(grey((tone(MIDDLING[look] + gleam, look) - tone(MIDDLING[look], look)) / (1 - tone(MIDDLING[look], look))), f"{name}-shine", look, .5)


def shade(look):
    """How much darker today's key makes what is round it, for `week-up`."""
    def all_of(name):
        (base, _), (lit, _), (shine, _) = (read(name, look, part) for part in ("base", "lit", "shine"))
        return soft((base + lit * ALBEDO[look] + shine) / base[:40].mean(), 3)
    was, now = all_of("week-rest"), all_of("week-up")
    dark = 1 - np.clip(tone(now, look) / np.maximum(tone(was, look), .02), 0, 1)
    away = np.hypot(np.maximum(np.abs(x) - .25, 0), np.maximum(np.abs(y) - .5, 0))
    # It stands a little up the panel, and its shadow starts right under it.
    save(veil(np.zeros_like(dark), np.where((np.abs(x) < .25) & (y > -.56) & (y < .5), 0, dark * smooth(1 - (away - .1) / .42))), "week-shade", look, .5)


os.makedirs(out, exist_ok=True)
json.dump({"info": {"author": "xcode", "version": 1}}, open(f"{out}/Contents.json", "w"), indent=2)
done = sorted({tuple(f[:-4].rsplit("-", 2)[:2]) for f in os.listdir(raw) if f.endswith("-base.raw")})
for name, look in done: develop(name, look)
for look in {l for n, l in done if n == "week-up"}: shade(look)
