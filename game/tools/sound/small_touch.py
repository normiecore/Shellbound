"""Touch, steps, crabs and pastimes: the small sounds of Teacup Tide, and their table audio/small_touch.json.

Run: python3 game/tools/sound/small_touch.py [names...]   Without names it makes everything (about a minute).
Each function makes take number k (from 0) as a mono array; finish() gives it air, a soft end and its loudness.
Pitched things use only C D E G A. Outside recordings are read from SOUND_SOURCES (see REC); each is named in the table under "from".
"""
import json, os, sys
from fractions import Fraction
import numpy as np
from scipy import signal
import kit
from kit import SR, secs, noise, filt, shelf, bell, fade, put, hz, db

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "audio", "small")
TABLE = os.path.join(HERE, "..", "..", "audio", "small_touch.json")
DL = os.environ.get("SOUND_SOURCES", "sound_sources")
N = kit.note

# ---------- recordings ----------

_seen, _using = {}, set()


def rec(name, a=0.0, b=None, speed=1.0):
    """Part of a recording, mono, peak near 1. 'earshot: step-mud', 'fmsfx: foley-paper-slide', 'mav: Drip-Single'. speed 1.1 is higher and shorter."""
    _using.add(name)
    if name not in _seen:
        pack, f = name.split(": ")
        if pack == "earshot":
            p = os.path.join(DL, "earshot/x/package/files", f + ".mp3")
        else:
            root = os.path.join(DL, pack, "x/package")
            p = next(os.path.join(d, x) for d, _, fs in os.walk(root) for x in fs if x.rsplit(".", 1)[0] == f and x.endswith((".ogg", ".flac")))
        x = kit.load(p, True)
        _seen[name] = x - x.mean()
    x = _seen[name]
    x = fade(x[secs(a):secs(b) if b else None], 0.002, 0.02)
    if speed != 1.0:
        q = Fraction(1 / speed).limit_denominator(60)
        x = signal.resample_poly(x, q.numerator, q.denominator)
    return x / (np.abs(x).max() + 1e-9)


def begin(x, least=0.04):
    """Cut off whatever is quieter than `least` of the peak before the first real sound."""
    m = np.abs(x)
    i = int(np.argmax(m > least * m.max()))
    return fade(x[max(0, i - secs(0.002)):], 0.0015, 0.0)


# ---------- raw material ----------

def rng(name, k):
    return np.random.default_rng([ord(c) for c in name] + [k])


def T(s):
    return np.arange(secs(s)) / SR


def hump(n, at, a, d):
    """A soft push: rises over about a seconds, dies with time constant d. Peak near 1."""
    t = np.arange(n) / SR - at
    y = np.where(t > 0, (1 - np.exp(-np.maximum(t, 0) / a)) ** 2 * np.exp(-np.maximum(t, 0) / d), 0.0)
    return y / (y.max() + 1e-9)


def grains(env, per_second, band, r, rough=1.0, order=2):
    """Many tiny contacts, more of them and stronger where env is high: sand, earth, leaves."""
    n = len(env)
    hit = r.random(n) < np.clip(per_second * env, 0, SR * 0.9) / SR
    size = np.minimum(np.exp(0.62 * rough * r.standard_normal(n)), 3.0)  # A few bigger ones, but none that stands out as a click.
    x = hit * size * r.choice([-1.0, 1.0], n) * np.maximum(env, 0) ** 0.85
    y = filt(x, "band", band, order)
    return y / (np.sqrt((y ** 2).max() if n else 1) + 1e-9)


def hiss(env, band, r, order=2):
    y = filt(r.standard_normal(len(env)), "band", band, order)
    return fade(y / (4 * y.std()) * env, 0, min(0.006, len(env) / SR / 5))


def modes(parts, seconds, r, soft=0.0012, wander=0.0):
    """Struck body: (hertz, loudness, seconds to fall 60 dB). soft is how long the striker takes to push."""
    t = T(seconds)
    y = np.zeros(len(t))
    for f, a, d in parts:
        if f > 15000:
            continue
        a *= 1 + wander * r.uniform(-1, 1)
        y += a * np.sin(2 * np.pi * f * t) * np.exp(-6.9078 * t / d)
    return fade(y * (1 - np.exp(-t / soft)), 0, min(0.02, seconds / 4))


def drop(f, seconds, rise=0.12, r=None, half=None):
    """One bubble in water: a pure note that climbs a little as it reaches the surface. f is what it is heard as: the middle of the climb."""
    d = half or 13.0 / f + 0.006
    t = T(max(seconds, 5.5 * d))  # Let it die by itself: a bubble cut short clicks.
    up, e = 1 - np.exp(-t / (2.2 * d)), np.exp(-2 * t / d)
    ph = 2 * np.pi * np.cumsum(f * (1 + rise * (up - (up * e).sum() / e.sum()))) / SR
    return fade(np.sin(ph) * np.exp(-t / d) * (1 - np.exp(-t / 0.0014)), 0, 0.01)


def tick(f, r, ms=9.0, soft=0.0004, seconds=0.06):
    """A small hard thing touching another: shell, wood, a claw."""
    p = [(f, 1, ms / 1000 * 6.9), (f * r.uniform(1.52, 1.68), 0.5, ms / 1000 * 4.6), (f * r.uniform(2.2, 2.5), 0.22, ms / 1000 * 3)]
    return modes(p, seconds, r, soft, 0.3)


def cup(m, seconds, r, hard=0.5, ring=1.0, wood=0.25):
    """A tuned glazed cup touched by a small wooden stick. The two halves of its rim ring a hair apart, so it breathes."""
    f = float(hz(m))
    k = (523.0 / f) ** 0.35 * ring
    p = [(f, 1.0, 1.25 * k), (f * 1.0022, 0.28, 1.0 * k), (f * 2.0, 0.16 + 0.10 * hard, 0.62 * k), (f * 3.0, 0.05 + 0.10 * hard, 0.30 * k),
         (f * 5.02, 0.035 * hard, 0.12 * k)]
    y = modes(p, seconds, r, 0.0016, 0.15)
    if wood:
        c = modes([(415, 1, 0.055), (890, 0.7, 0.035), (1480, 0.35, 0.02)], 0.09, r, 0.0005, 0.3)
        y[:len(c)] += wood * c
    return y


_ir = {}


def air(x, seconds=0.6, under=15.0, bright=4200.0, pre=0.009, more=None):
    """The hint of the same small outdoor place on everything."""
    key = (seconds, bright, pre)
    if key not in _ir:
        _ir[key] = kit.space(seconds, 1.0, 0.45, pre, 1.0, bright, 11, 0.25)[:, 0]
    w = signal.fftconvolve(x, _ir[key])
    w = filt(w, "high", 180, 1)
    y = np.zeros(max(len(w), len(x)))
    y[:len(x)] += x
    y[:len(w)] += w * db(kit.loudest(x) - kit.loudest(w) - under)
    return y


def finish(x, target, low=70.0, top=7500.0, tame=0.0, wet=(0.6, 15.0), longest=None, tail=0.05, floor=-56.0, start=True, ceiling=-6.3, early=0.04):
    x = filt(x, "high", low, 2)
    x = filt(x, "low", top, 2)
    if tame:
        x = bell(x, 3400, -tame, 0.8)
    if start:
        x = begin(x, early)
    if wet:
        x = air(x, *wet)
    # The end: where it has fallen under the floor, or the longest it may be.
    h = secs(0.01)
    e = np.array([np.sqrt((x[i:i + h] ** 2).mean()) for i in range(0, max(1, len(x) - h), h)])
    last = np.nonzero(e > e.max() * db(floor))[0]
    n = (last[-1] + 2) * h if len(last) else len(x)
    if longest:
        n = min(n, secs(longest))
    x = fade(x[:n], 0.0008, min(max(tail, 0.25 * n / SR), n / SR * 0.5))
    return kit.level(x, target, kit.loudest, ceiling)


# ---------- interface ----------

def tap(k):
    """A fingertip on a glazed cup: the soft pad cannot wake much above a kilohertz, and it stays on the cup and damps it."""
    r = rng("tap", k)
    f = float(hz([N("G5"), N("A5"), N("E5"), N("C6"), N("D5"), N("C5")][k]))
    where = [0.35, 0.25, 0.4, 0.5, 0.7, 0.95][k]
    y = modes([(f, 1.2, 0.11 + 0.06 * where), (f * 1.53, 0.16 * r.uniform(0.3, 1), 0.05), (f * 2.42, 0.10 + 0.16 * where, 0.05), (f * 4.1, 0.05, 0.022),
               (f * 0.5, 0.55, 0.06), (r.uniform(300, 350), 0.9 - 0.5 * where, 0.05)], 0.26, r, 0.0021, 0.2)
    n = secs(0.03)
    y[:n] += 0.35 * hiss(hump(n, 0, 0.0012, 0.004), (350, 1700), r)
    return finish(y, -30, 160, 5000, wet=(0.45, 17), longest=0.4)


def _leather(k, seed):
    r = rng(seed, k)
    x = rec("earshot: leather-grab", speed=[0.72, 0.8, 0.66, 0.76][k])
    return filt(x, "low", 2300, 2), r


def open_(k):
    """The satchel: a wooden toggle slips out of its loop, then the flap of cloth and leather folds back."""
    x, r = _leather(k, "open")
    y = np.zeros(secs(0.75))
    put(y, tick(r.uniform(560, 680), r, 11), 0.0, 0.5)
    put(y, tick(r.uniform(700, 800), r, 8), 0.035 + 0.02 * r.random(), 0.25)
    put(y, x, 0.05 + 0.02 * k, 0.5)
    put(y, filt(rec("fmsfx: foley-fabric-slide", speed=0.85 + 0.08 * k), "low", 2600), 0.10, 0.7)
    return finish(y, -29, 120, 5200, 3, (0.5, 16), 0.72)


def close(k):
    """The flap comes down soft, and the toggle goes home."""
    r = rng("close", k)
    y = np.zeros(secs(0.7))
    put(y, filt(rec("fmsfx: foley-fabric-slide", 0.08, speed=1.05 + 0.1 * k), "low", 2300), 0.0, 0.55)
    at = 0.17 + 0.02 * k
    put(y, filt(rec("fmsfx: foley-fabric-touch", speed=0.75 + 0.06 * k), "low", 1800), at, 1.0)
    put(y, modes([(178, 1, 0.09), (322, 0.7, 0.07), (540, 0.35, 0.05)], 0.15, r, 0.004, 0.2), at + 0.005, 0.45)
    put(y, tick(r.uniform(500, 600), r, 12), at + 0.13 + 0.02 * r.random(), 0.34)
    return finish(y, -29, 120, 5000, 3, (0.5, 16), 0.62)


def page(k):
    """A real page each time, with the hiss taken off the top and the bump of the hand off the bottom."""
    n, a, b, v = [("earshot: page-turn", 0.22, 0.66, 0.82), ("earshot: slide-paper", 0.08, None, 0.60), ("earshot: book-open", 0.46, 0.92, 0.78),
                  ("fmsfx: props-page-turn", 0, None, 0.92), ("earshot: book-open", 0.12, 0.62, 0.90)][k]
    x = fade(rec(n, a, b, v), 0.002, 0.18)
    y = np.zeros(len(x) + secs(0.05))
    put(y, x, 0)
    put(y, filt(rec("fmsfx: foley-paper-slide", speed=0.7 + 0.05 * k), "band", (500, 1900)), 0.02, 0.35)
    y = shelf(filt(fade(y, 0, 0.18), "low", 2200, 2), 2200, -7)
    return finish(filt(y, "high", 300, 2), -29, 200, 5000, 5, (0.5, 16), 0.72, early=0.10)


def letter(k):
    """Thick paper, folded in three: one fold opened, then the other, then a thumb smoothing it."""
    y = np.zeros(secs(1.15))
    put(y, begin(rec("earshot: flick-paper", 0.14 + 0.02 * k, 0.46, speed=0.78 - 0.05 * k), 0.12), 0.0, 0.7)
    a = [0.22, 0.48, 0.80][k]
    put(y, rec("earshot: paper-ball", a, a + 0.26, speed=0.74 + 0.05 * k), [0.36, 0.42, 0.31][k], 0.55)
    put(y, filt(rec("fmsfx: foley-paper-slide", speed=0.72 + 0.07 * k), "low", 2000), [0.62, 0.66, 0.56][k], 0.30)
    y = shelf(filt(y, "low", 2300, 2), 2200, -7)
    return finish(filt(y, "high", 300, 2), -29, 200, 4800, 5, (0.5, 16), 1.1, early=0.10)


def gift(k):
    """String pulled through its bow, then brown paper folded back, and something small and wooden settles in the box."""
    r = rng("gift", k)
    y = np.zeros(secs(1.5))
    n = secs(0.30)
    e = np.sin(np.pi * np.linspace(0, 1, n)) ** 1.2 * (0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(np.linspace(34, 70, n)) / SR) ** 2)
    put(y, hiss(e, (500, 2100), r), 0.0, 0.55)
    put(y, filt(rec("earshot: paper-ball", [0.15, 0.40, 0.70][k], [0.60, 0.85, 1.15][k], speed=0.72 + 0.05 * k), "low", 2200, 2), 0.24, 0.95)
    put(y, filt(rec("fmsfx: foley-paper-touch", speed=0.75), "low", 2200), 0.72 + 0.04 * k, 0.5)
    put(y, tick(float(hz(N("C5"))), r, 22, 0.001, 0.2), 1.0 + 0.04 * k, 0.3)
    put(y, tick(float(hz(N("G4"))), r, 22, 0.001, 0.2), 1.09 + 0.05 * k, 0.18)
    return finish(shelf(shelf(y, 2600, -5), 300, -6, False), -27, 170, 4800, 4, (0.5, 16), 1.45, early=0.12)


def photo(k):
    """A card is laid down, and a rubber stamp is pressed on it, softly: a postcard, not a camera."""
    r = rng("photo", k)
    y = np.zeros(secs(0.95))
    put(y, begin(filt(rec("fmsfx: foley-card-slide", speed=0.95 + 0.07 * k), "low", 2100, 2), 0.2), 0.0, 0.36)
    at = 0.31 + 0.02 * k
    put(y, modes([(205, 1.0, 0.10), (392, 0.8, 0.09), (640, 0.4, 0.05), (1050, 0.15, 0.03)], 0.2, r, 0.003, 0.2), at, 0.75)
    put(y, hiss(hump(secs(0.08), 0, 0.003, 0.012), (300, 1500), r), at, 0.5)
    put(y, cup(N("G5"), 0.5, r, 0.2, 0.35, 0.0), at + 0.10, 0.16)
    return finish(y, -28, 120, 4800, 3, (0.5, 15), 0.95, early=0.08)


def done(k):
    """Three tuned cups and a wooden bar under the last one."""
    r = rng("done", k)
    tune = [("G4", "C5", "E5"), ("C5", "E5", "G5"), ("E4", "G4", "C5")][k]
    under = ["C4", "C4", "G3"][k]
    y = np.zeros(secs(2.4))
    at = [0.0, 0.135, 0.285]
    for i, m in enumerate(tune):
        put(y, cup(N(m), 2.0, r, 0.45, 1.0, 0.22), at[i] + r.uniform(0, 0.008), [0.62, 0.72, 0.9][i])
    f = float(hz(N(under)))
    put(y, modes([(f, 1, 0.75), (f * 2, 0.35, 0.5), (f * 4, 0.28, 0.16), (f * 9.6, 0.05, 0.03)], 1.6, r, 0.002), at[2], 0.42)
    return finish(y, -21, 110, 6000, 2, (0.9, 13), 1.75, 0.4)


def found(k):
    """Something for the book: two light cups, a step up, and the page settling."""
    r = rng("found", k)
    a, b = [("G5", "C6"), ("E5", "G5"), ("A5", "C6"), ("D5", "G5")][k]
    y = np.zeros(secs(1.4))
    put(y, cup(N(a), 0.9, r, 0.4, 0.75, 0.25), 0.0, 0.6)
    put(y, cup(N(b), 1.2, r, 0.35, 0.85, 0.22), 0.115 + 0.01 * k, 0.85)
    put(y, cup(N(b) - 12, 1.0, r, 0.2, 0.6, 0.0), 0.118 + 0.01 * k, 0.25)
    return finish(y, -23, 150, 5600, 3, (0.8, 13), 1.15, 0.3)


def arrive(k):
    """A new place: G, D, G, slowly, on low wooden bars with a cup ringing inside each."""
    r = rng("arrive", k)
    y = np.zeros(secs(3.0))
    for i, (m, at) in enumerate([("G3", 0.0), ("D4", 0.42 + 0.02 * k), ("G4", 0.86 + 0.03 * k)]):
        f = float(hz(N(m)))
        put(y, modes([(f, 1, 1.5), (f * 2, 0.45, 1.0), (f * 4, 0.25, 0.32), (f * 9.8, 0.03, 0.04)], 2.2, r, 0.0024, 0.1), at, [0.75, 0.75, 0.8][i])
        put(y, cup(N(m) + 12, 2.0, r, 0.25, 1.0, 0.16), at + 0.004, [0.34, 0.36, 0.42][i])
    return finish(y, -21, 100, 5200, 2, (1.1, 13), 2.45, 0.8)


# ---------- steps: the bare feet of a small person ----------

def _foot(name, k, second=0.075, long=0.40):
    """When heel and ball come down, as two soft pushes."""
    r = rng(name, k)
    n = secs(long)
    gap = second * r.uniform(0.8, 1.3)
    heel, ball = r.uniform(0.8, 1.0), r.uniform(0.45, 0.75)
    roll = 0.45 * hump(n, 0.25 * gap, 0.5 * gap, 0.045)  # The sole rolls from one to the other, so it is one step and never two.
    e = roll + heel * hump(n, 0.0, 0.004 + 0.003 * r.random(), 0.030 * r.uniform(0.8, 1.3)) + ball * hump(n, gap, 0.012, 0.050 * r.uniform(0.75, 1.35))
    return r, n, gap, e / e.max()


def _sole(n, gap, r, f=165.0, loud=1.0):
    """The weight of a small foot: skin and flesh, dull and quick."""
    y = np.zeros(n)
    for at, a in [(0.0, 1.0), (gap, 0.55)]:
        put(y, modes([(f * r.uniform(0.92, 1.08), 1, 0.07), (f * r.uniform(1.9, 2.2), 0.6, 0.05), (f * 3.4, 0.25, 0.03)], 0.12, r, 0.003, 0.2), at, a * loud)
    return y


def step_sand(k):
    r, n, gap, e = _foot("sand", k, 0.095, 0.42)
    y = 0.95 * grains(e, 9000, (420, 1900 + 120 * k), r, 0.9)
    y += 0.25 * grains(np.roll(e, secs(0.02)) * 0.6, 1500, (900, 3000), r, 1.1)
    y += 0.16 * _sole(n, gap, r, 150)
    put(y, filt(rec("earshot: step-powder", 0.30 + 0.02 * k, 0.62, speed=0.78 + 0.05 * k), "low", 1500, 2), 0.0, 0.25)
    return finish(filt(y, "low", 2600, 1), -33, 130, 4200, 5, (0.45, 18), 0.42)


def step_wet(k):
    r, n, gap, e = _foot("wet", k, 0.085, 0.44)
    y = 0.6 * grains(e, 7000, (260, 1300), r, 0.8) + 0.30 * _sole(n, gap, r, 175)
    put(y, filt(rec("earshot: step-mud", 0.02, speed=0.72 + 0.06 * k), "low", 1700, 2), 0.0, 0.45)
    # The foot lets go: a little water pulls back into the print.
    at = gap + r.uniform(0.07, 0.11)
    for i in range(3 + k % 3):
        put(y, drop(r.uniform(420, 980), 0.08, 0.25), at + r.uniform(0, 0.07), 0.16 * r.uniform(0.5, 1))
    put(y, hiss(np.sin(np.pi * np.linspace(0, 1, secs(0.09))) ** 2, (500, 1600), r), at - 0.02, 0.22)
    return finish(y, -33, 130, 4200, 3, (0.45, 17), 0.42)


def step_wood(k):
    r, n, gap, e = _foot("wood", k, 0.08, 0.40)
    a = [1.33, 4.86, 5.38, 10.57, 13.53, 18.75][k]
    y = np.zeros(n)
    f = [212, 236, 198, 224, 205, 245][k]
    for at, v in [(0.0, 1.0), (gap, 0.5)]:
        put(y, modes([(f, 1, 0.12), (f * 1.62, 0.7, 0.10), (f * 2.55, 0.5, 0.07), (f * 3.9, 0.22, 0.04)], 0.2, r, 0.0035, 0.35), at, v * 0.6)
    y += 0.30 * hiss(e, (300, 1300), r)
    x = begin(rec("mav: Footsteps-Floorboards", a, a + 0.24, 1.12), 0.12)[:secs(0.19)]
    x = fade(x, 0, 0.06)
    put(y, shelf(x, 260, -8, False), 0.0, 0.45)
    return finish(y, -33, 130, 3600, 2, (0.45, 17), 0.40)


def step_grass(k):
    r, n, gap, e = _foot("grass", k, 0.09, 0.42)
    a = [0.06, 0.76, 1.44, 2.21, 3.0, 3.74][k]
    y = 0.22 * _sole(n, gap, r, 150)
    x = begin(rec("mav: Footsteps-Grass-Boots", a, a + 0.42, 1.10 + 0.02 * k), 0.08)
    put(y, shelf(x, 330, -11, False), 0.0, 0.55)
    put(y, filt(rec("earshot: step-lawn", speed=0.86 + 0.06 * k), "band", (260, 2200)), 0.0, 0.32)
    # Blades bending and springing back.
    y += 0.42 * grains(e, 2600, (700, 2500), r, 1.0)
    late = hump(n, gap + 0.06, 0.02, 0.05)
    y += 0.14 * grains(late, 900, (900, 2900), r, 1.1)
    return finish(filt(y, "low", 2500, 1), -33, 130, 4200, 5, (0.45, 18), 0.42)


def step_earth(k):
    r, n, gap, e = _foot("earth", k, 0.08, 0.38)
    y = 0.42 * _sole(n, gap, r, 158) + 0.55 * grains(e, 5000, (240, 1050), r, 0.9)
    put(y, shelf(filt(rec("earshot: land-dirt", speed=1.05 + 0.06 * k), "low", 1600), 250, -7, False), 0.0, 0.5)
    y += 0.16 * grains(np.roll(e, secs(0.03)), 380, (700, 2200), r, 1.2)
    return finish(y, -33, 130, 3800, 2, (0.45, 18), 0.38)


def step_stone(k):
    """Skin on stone: a small dry pat, no heel click."""
    r, n, gap, e = _foot("stone", k, 0.07, 0.34)
    y = 0.36 * _sole(n, gap, r, 205)
    for at, v in [(0.0, 1.0), (gap, 0.6)]:
        put(y, hiss(hump(secs(0.09), 0, 0.0016, 0.011 * r.uniform(0.8, 1.3)), (380, 1500 + 90 * k), r), at, v)
    put(y, filt(begin(rec("earshot: land-concrete", 0.0, 0.07, speed=0.9 + 0.05 * k), 0.15), "band", (260, 1500)), 0.0, 0.26)
    y += 0.10 * grains(np.roll(e, secs(0.015)), 500, (900, 2600), r, 1.1)
    return finish(y, -33, 130, 3800, 5, (0.6, 15), 0.36)


def step_shell(k):
    """Skin on glazed shell: the pat of stone, and under it a big thick plate that answers dully."""
    r, n, gap, e = _foot("shell", k, 0.075, 0.42)
    f = [466, 503, 440, 520, 484, 455][k]
    y = np.zeros(n)
    for at, v in [(0.0, 1.0), (gap, 0.55)]:
        put(y, modes([(f, 1, 0.13), (f * 1.57, 0.55, 0.10), (f * 2.31, 0.30, 0.07), (f * 0.52, 0.8, 0.09), (f * 3.3, 0.08, 0.04)], 0.25, r, 0.0022, 0.35), at, 0.55 * v)
        put(y, hiss(hump(secs(0.09), 0, 0.0016, 0.010), (380, 1500), r), at, 0.7 * v)
    return finish(y, -33, 130, 4200, 2, (0.55, 16), 0.40)


def step_water(k):
    """Ankle deep: the foot goes in, water closes over it, a few drops fall back."""
    r, n, gap, e = _foot("water", k, 0.10, 0.62)
    y = np.zeros(n)
    a = [0.03, 0.18, 0.05, 0.20, 0.03, 0.19][k]  # Two different steps through a puddle, and two places in a small splash.
    put(y, filt(begin(rec("earshot: step-puddle", a, a + 0.24, speed=0.66 + 0.04 * k), 0.12), "low", 1700, 2), 0.0, 0.50)
    a = [0.11, 0.31, 0.11, 0.38, 0.31, 0.11][k]
    put(y, filt(begin(rec("earshot: splash-plunge", a, a + 0.18, speed=0.86 - 0.04 * k), 0.12), "low", 1700, 2), 0.03 + 0.02 * r.random(), 0.32)
    y += 0.50 * hiss(hump(n, 0.0, 0.006, 0.05), (260, 1300), r)
    for i in range(4 + k % 3):
        put(y, drop(r.uniform(420, 1150), 0.09, 0.2), 0.03 + 0.36 * r.random() ** 1.3, 0.10 * r.uniform(0.4, 1))
    return finish(y, -32, 140, 4400, 3, (0.5, 16), 0.60)


def step_snow(k):
    r, n, gap, e = _foot("snow", k, 0.09, 0.46)
    y = np.zeros(n)
    a = 0.24 + 0.03 * k  # The middle of a real step in snow, pressed down once by the heel and once by the ball.
    x = filt(rec("earshot: step-powder", a, a + 0.34, speed=0.70 + 0.05 * k), "low", 2000, 2)
    m = min(n, len(x))
    y[:m] += 0.8 * x[:m] * np.sqrt(e[:m])
    y += 0.6 * grains(e, 1500, (450, 1700), r, 1.2) + 0.15 * _sole(n, gap, r, 150)
    return finish(filt(y, "low", 2600, 1), -33, 130, 4000, 5, (0.4, 20), 0.46)


# ---------- crabs ----------

def voice(f0, amp, formants, r, breath=0.05, purr=24.0, depth=0.35, slope=0.75, top=26, rough=0.10):
    """A hum in a big shell. f0 and amp are curves; formants are (hertz, width, gain); purr is a flutter that many slow pulses a second."""
    n = len(f0)
    t = np.arange(n) / SR
    ph = 2 * np.pi * np.cumsum(f0) / SR
    slow = lambda s: np.interp(t, np.arange(0, t[-1] + 2 * s, s), r.standard_normal(int(t[-1] / s) + 3)[:len(np.arange(0, t[-1] + 2 * s, s))])
    y = np.zeros(n)
    for k in range(1, top + 1):
        f = k * f0
        g = sum(v / (1 + ((f - F) / B) ** 2) for F, B, v in formants) * k ** -slope
        y += g * (1 + rough * slow(0.07)) * np.sin(k * ph + r.uniform(0, 2 * np.pi) * (k > 1))
    y /= np.abs(y).max()
    p = 2 * np.pi * np.cumsum(purr * (1 + 0.03 * slow(0.12))) / SR
    flutter = 1 - depth + depth * (0.5 + 0.5 * np.cos(p)) ** 1.3
    b = filt(r.standard_normal(n), "band", (260, 1100), 1)
    y = y * flutter + breath * b / b.std() * flutter ** 2
    return y * amp


SHELL = [(130, 90, 0.62), (400, 130, 1.0), (790, 170, 0.68), (1350, 260, 0.16)]
C3 = 130.813


def _hum(k, points, louds, seconds, seed, purr=23.0, depth=0.38, breath=0.045, formants=SHELL, wob=0.0035):
    r = rng(seed, k)
    n = secs(seconds)
    t = np.arange(n) / SR
    from scipy.ndimage import gaussian_filter1d
    semis = gaussian_filter1d(kit.curve(points, n), secs(0.035), mode="nearest")
    amp = gaussian_filter1d(kit.curve(louds, n), secs(0.018), mode="nearest") ** 1.4
    f0 = C3 * 2 ** (semis / 12) * (1 + wob * np.sin(2 * np.pi * r.uniform(4.0, 4.8) * t + r.uniform(0, 6)))
    F = [(a * r.uniform(0.95, 1.05), b, c * r.uniform(0.85, 1.15)) for a, b, c in formants]
    return voice(f0, amp, F, r, breath, purr * r.uniform(0.94, 1.06), depth)


def crab(k):
    """Exactly C3 from start to end, so that it can be bent into a tune."""
    s = [0.95, 0.90, 1.0, 0.93][k]
    y = _hum(k, [(0, 0), (s, 0)], [(0, 0.0), (0.09, 0.85), (0.25 + 0.05 * k, 1.0), (0.5, 0.85), (s - 0.02, 0.0)], s, "crab", wob=0.002)
    return finish(y, -23, 75, 3500, 0, (0.8, 13), 1.25, 0.25)


def crab_ask(k):
    s = 0.95
    to = [4, 7, 4][k]
    y = _hum(k, [(0, 0), (0.38, 0), (0.62, to), (s, to + 0.15)], [(0, 0), (0.08, 0.8), (0.3, 0.72), (0.44, 0.62), (0.62, 1.0), (0.78, 0.6), (s - 0.02, 0)], s, "ask", 26, 0.28)
    return finish(y, -23, 75, 3600, 0, (0.8, 13), 1.25, 0.25)


def crab_yes(k):
    s = [0.95, 1.0, 0.9][k]
    a, b = [(4, 0), (7, 0), (0, 0)][k]
    y = _hum(k, [(0, a), (0.27, a), (0.36, b), (s, b)], [(0, 0), (0.06, 0.8), (0.2, 0.7), (0.31, 0.22), (0.42, 1.0), (0.62, 0.75), (s - 0.02, 0)], s, "yes", 24, 0.36)
    return finish(y, -23, 75, 3500, 0, (0.8, 13), 1.25, 0.25)


def crab_sleepy(k):
    s = [2.5, 2.8, 2.3][k]
    F = [(130, 90, 0.6), (390, 130, 1.0), (680, 170, 0.52), (1150, 260, 0.13)]
    y = _hum(k, [(0, [4, 2, 4][k]), (0.5, [4, 2, 4][k]), (1.4, 0), (s, -0.3)], [(0, 0), (0.45, 0.9), (0.9, 1.0), (1.5, 0.62), (s - 0.05, 0)], s, "sleepy", 15, 0.5, 0.10, F)
    return finish(y, -24, 70, 2800, 0, (0.9, 12), 3.0, 0.7, start=False)


def _stone(r, f, soft=0.002):
    return modes([(f, 1, 0.07), (f * r.uniform(1.4, 1.7), 0.6, 0.05), (f * r.uniform(2.1, 2.7), 0.25, 0.03)], 0.14, r, soft, 0.3)


def _creak(seconds, r, f=420.0, start=26.0, end=48.0):
    """Shell plates sliding: they catch and let go, each time knocking the hollow of the shell."""
    n = secs(seconds)
    y = np.zeros(n + secs(0.2))
    t = 0.0
    while t < seconds:
        x = t / seconds
        put(y, modes([(f, 1, 0.045), (f * 1.83, 0.55, 0.03), (f * 2.9, 0.18, 0.02)], 0.07, r, 0.0012, 0.3), t, np.sin(np.pi * x) ** 1.3 * r.uniform(0.35, 1))
        t += 1.0 / (start + (end - start) * x) * r.uniform(0.7, 1.4)
    return y / np.abs(y).max()


def rumble(k):
    """The crab shifts its weight: a low roll, stones turning over in sand, one slow creak."""
    r = rng("rumble", k)
    s = 2.7
    n = secs(s)
    t = np.arange(n) / SR
    e = np.sin(np.pi * np.clip(t / s, 0, 1) ** 0.8) ** 1.5
    wob = 0.65 + 0.35 * np.interp(t, np.arange(0, s + 0.4, 0.16), r.uniform(-1, 1, len(np.arange(0, s + 0.4, 0.16))))
    y = 0.75 * hiss(e * wob, (65, 230), r) + 0.24 * hiss(e * wob ** 2, (230, 600), r)
    y += 0.30 * grains(e * wob, 1700, (380, 1500), r, 1.1)
    for i in range(12):
        at = float(np.clip(r.normal(1.15, 0.5), 0.12, 2.25))
        put(y, _stone(r, r.uniform(250, 720), 0.003), at, 0.70 * r.uniform(0.3, 1) * e[secs(at)])
    put(y, filt(rec("earshot: step-pebbles", 0, 0.4, speed=0.55 + 0.05 * k), "band", (150, 1100)), 0.7 + 0.2 * k, 0.26)
    put(y, _creak(0.9, r, r.uniform(330, 400), 34, 62), 0.7 + 0.25 * k, 0.28)
    return finish(y, -26, 55, 3200, 0, (0.8, 14), 2.9, 0.7, early=0.12)


def chirp(k):
    """Two shell ticks and a bubbly squeak. The strongest squeak is C6 in every take, so that bending it by semitones makes a tune;
    the others are short pick-ups. Low enough to stay kind at 1.5 and clear at 0.5."""
    r = rng("chirp", k)
    y = np.zeros(secs(0.5))
    call = [[("C6", 0.0, 1.0), ("E6", 0.10, 0.40)], [("G5", 0.0, 0.35), ("G5", 0.06, 0.35), ("C6", 0.125, 1.0)], [("A5", 0.0, 0.45), ("C6", 0.075, 1.0)],
            [("C6", 0.0, 1.0), ("G5", 0.09, 0.40), ("C6", 0.165, 0.55)], [("C6", 0.0, 1.0)]][k]
    for m, at, v in call:
        f = float(hz(N(m)))
        d = r.uniform(0.055, 0.085)
        t = T(d + 0.03)
        up = r.uniform(0.10, 0.22)
        shake = filt(r.standard_normal(len(t) + 2000), "low", 130)[2000:]
        e = (1 - np.exp(-t / 0.005)) * np.exp(-t / (d * 0.33)) * (0.72 + 0.28 * np.cos(2 * np.pi * r.uniform(48, 66) * t))
        g = (1 - up * np.exp(-t / 0.014)) * (1 + 0.010 * shake / shake.std())
        g *= f * (e ** 2).sum() / (g * e ** 2).sum()  # Heard on the note, however it slides.
        ph = 2 * np.pi * np.cumsum(g) / SR
        x = (np.sin(ph) + 0.20 * np.sin(2 * ph + 0.4) + 0.06 * np.sin(3 * ph)) * e
        wet = filt(r.standard_normal(len(t)), "band", (f * 0.8, f * 1.35))
        x += 0.16 * wet / wet.std() * e
        put(y, fade(x, 0.001, 0.012), at + 0.008, 0.55 * v)
        put(y, tick(r.uniform(1150, 1600), r, 4.5, 0.0004), at, 0.34 * v)
        put(y, drop(f * r.uniform(0.62, 0.7), 0.05, 0.3), at + 0.012, 0.18 * v)
    put(y, tick(r.uniform(1300, 1750), r, 4, 0.0004), call[-1][1] + r.uniform(0.07, 0.10), 0.20)
    return finish(y, -27, 250, 6000, 3, (0.5, 15), 0.45, 0.08)


def scuttle(k):
    """Eight small feet over sand: quick uneven pats with a run and a stop."""
    r = rng("scuttle", k)
    s = [0.75, 0.62, 0.85, 0.7][k]
    y = np.zeros(secs(s + 0.15))
    t = 0.0
    while t < s - 0.05:
        e = 0.45 + 0.55 * np.sin(np.pi * min(1, (t + 0.05) / s)) ** 0.8
        n = secs(0.05)
        put(y, grains(hump(n, 0, 0.0015, 0.007), 9000, (600, 1900), r, 0.8), t, 0.5 * e * r.uniform(0.35, 1))
        put(y, tick(r.uniform(620, 1050), r, 4, 0.0007), t, 0.22 * e * r.uniform(0.3, 1))
        t += r.choice([r.uniform(0.012, 0.024), r.uniform(0.028, 0.056)]) * (1.0 + 0.5 * (t / s) ** 3)
    y += 0.05 * hiss(np.sin(np.pi * np.linspace(0, 1, len(y))) ** 1.5, (500, 1900), r)
    return finish(y, -29, 200, 4400, 5, (0.45, 17), 0.95)


def snip(k):
    """A claw closes: a small dry slide, then shell on shell."""
    r = rng("snip", k)
    y = np.zeros(secs(0.3))
    n = secs(0.045)
    put(y, hiss(np.linspace(0, 1, n) ** 1.5, (700, 2400), r), 0.0, 0.16)
    f = [880, 784, 988 * 0.99, 830][k]
    put(y, tick(f, r, 9, 0.0006, 0.12), 0.042, 1.0)
    put(y, tick(f * 0.55, r, 9, 0.001, 0.12), 0.042, 0.5)
    put(y, tick(f * 1.12, r, 6), 0.042 + r.uniform(0.018, 0.03), 0.3)
    return finish(y, -28, 180, 5200, 3, (0.45, 16), 0.32, early=0.08)


def bubbles(k):
    """A crab blowing bubbles: wet little pips, close together, no two the same."""
    r = rng("bubbles", k)
    s = [1.0, 0.8, 1.15][k]
    y = np.zeros(secs(s + 0.2))
    t = 0.0
    while t < s:
        f = 2 ** r.uniform(np.log2(620), np.log2(1900))
        put(y, drop(f, 0.04, r.uniform(0.10, 0.3), half=5.0 / f + 0.003), t, (700 / f) ** 0.5 * r.uniform(0.25, 1) ** 1.5 * (0.5 + 0.5 * np.sin(np.pi * t / s)))
        if r.random() < 0.3:
            put(y, hiss(hump(secs(0.02), 0, 0.0006, 0.002), (900, 2800), r), t + 0.02, 0.18)
        t += r.exponential(0.026) + 0.006
    put(y, filt(rec("earshot: straw-bubbles", 0.0, s, speed=1.1), "band", (350, 1500)), 0.0, 0.16)
    return finish(y, -28, 220, 4800, 2, (0.45, 16), 1.4, early=0.15)


def _walk(k):
    r = rng("walk", k)
    n = secs(1.6)
    y = np.zeros(n)
    f = r.uniform(74, 88)
    t = T(0.6)
    ph = 2 * np.pi * np.cumsum(f * (0.72 + 0.4 * np.exp(-t / 0.05))) / SR
    y[:len(t)] += 0.50 * (np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.25 * np.sin(3.1 * ph)) * hump(len(t), 0, 0.010, 0.085 * r.uniform(0.85, 1.2))
    # Sand giving way under it, then running back.
    e = hump(n, 0.012, 0.022, 0.10 * r.uniform(0.8, 1.2)) + 0.32 * hump(n, 0.25 + 0.08 * r.random(), 0.07, 0.16)
    y += 0.85 * grains(e, 9000, (230, 1250), r, 0.9) + 0.18 * grains(e, 1300, (700, 2400), r, 1.1)
    put(y, filt(rec("mav: Thud-Heavy-Dirt", 0.42, 0.62, speed=0.8 + 0.04 * k), "band", (110, 900)), 0.004, 0.25)
    # The shell above takes up the weight.
    put(y, _creak(r.uniform(0.32, 0.52), r, r.uniform(330, 470), 46, 92), r.uniform(0.42, 0.70), 0.20 * r.uniform(0.6, 1.2))
    for i in range(r.integers(1, 4)):
        put(y, _stone(r, r.uniform(420, 800), 0.0015), r.uniform(0.15, 0.8), 0.08 * r.uniform(0.5, 1))
    return y


def walk(k):
    return finish(_walk(k), -28, 55, 3400, 0, (0.7, 15), 1.55, 0.4, floor=-60)


def walking(k):
    """Sixteen seconds, twelve steps, joined to itself: what runs past the end comes in again at the start."""
    r = rng("walking", 0)
    s = 16.0
    y = np.zeros(secs(s + 4))
    order = [0, 5, 2, 7, 4, 1, 6, 3, 5, 0, 7, 2]
    for i, j in enumerate(order):
        put(y, walk(j), 0.25 + i * s / 12 + r.uniform(-0.05, 0.05), [1.0, 0.72][i % 2] * r.uniform(0.9, 1.05))
    n = secs(s)
    y[:len(y) - n] += y[n:]
    y = y[:n]
    # A breath of air between the steps, made by adding whole waves only, so that it joins as well.
    f = np.fft.rfftfreq(n, 1 / SR)
    g = (f > 0) * np.maximum(f, 30.0) ** -0.7 / (1 + (90 / np.maximum(f, 1)) ** 4) / (1 + (f / 700) ** 4)
    b = np.fft.irfft(g * np.exp(2j * np.pi * r.random(len(f))), n)
    b *= 1 + 0.35 * np.sin(2 * np.pi * 3 * np.arange(n) / n)
    y += b * db(kit.lufs(y) - 13 - kit.lufs(b))
    return kit.level(y, -32, kit.lufs, -6.3)


# ---------- pastimes ----------

def skip(k):
    """A flat stone kisses the water: a quick clean slap, the stone itself, a thread of drops."""
    r = rng("skip", k)
    y = np.zeros(secs(0.5))
    n = secs(0.12)
    put(y, hiss(hump(n, 0, 0.0012, 0.013 * r.uniform(0.8, 1.2)), (600, 2100), r), 0.0, 1.0)
    put(y, tick(r.uniform(900, 1150), r, 5, 0.0005), 0.0, 0.34)
    put(y, drop(r.uniform(620, 860), 0.12, 0.35), 0.012, 0.42)
    put(y, filt(begin(rec("earshot: splash-plunge", 0.11, 0.30, speed=1.0 + 0.08 * k), 0.12), "band", (500, 2000)), 0.004, 0.36)
    for i in range(5):
        put(y, drop(r.uniform(900, 1900), 0.05, 0.2), 0.05 + 0.22 * r.random(), 0.13 * r.uniform(0.3, 1))
    return finish(y, -26, 250, 5200, 5, (0.7, 14), 0.5)


def plop(k):
    """Goes under: the water opens, closes with one round note, and a second bubble follows."""
    r = rng("plop", k)
    y = np.zeros(secs(0.8))
    f = float(hz([N("E4"), N("G4"), N("D4"), N("A4")][k]))
    n = secs(0.12)
    put(y, hiss(hump(n, 0, 0.0025, 0.014), (350, 1700), r), 0.0, 0.32)
    put(y, drop(f, 0.35, 0.45, half=0.052), 0.028, 0.9)
    put(y, drop(f * 1.6, 0.2, 0.35), 0.10 + 0.02 * r.random(), 0.28)
    put(y, drop(f * 2.4, 0.12, 0.3), 0.16 + 0.05 * r.random(), 0.14)
    put(y, filt(rec("earshot: water-plop", 0.10, 0.9, speed=0.85 + 0.08 * k), "band", (300, 1900)), 0.02, 0.24)
    return finish(y, -26, 170, 4600, 2, (0.7, 14), 0.7)


def drip(k):
    r = rng("drip", k)
    f = float(hz([N("C6"), N("A5"), N("D6"), N("G5"), N("E6")][k]))
    y = np.zeros(secs(0.4))
    put(y, hiss(hump(secs(0.02), 0, 0.0005, 0.002), (900, 3200), r), 0.0, 0.18)
    put(y, drop(f, 0.2, 0.02, half=0.026), 0.006, 1.0)
    put(y, drop(f * 1.5, 0.1, 0.12), 0.055 + 0.03 * r.random(), 0.16)
    put(y, drop(f * 0.5, 0.15, 0.2), 0.004, 0.25)
    return finish(y, -26, 250, 6000, 2, (0.9, 12), 0.6)


def clink(k):
    """Two bits of broken china meet: two small bodies ring, one on the note and one under it, with one or two tiny second touches."""
    r = rng("clink", k)
    a, b = [("C6", "G5"), ("D6", "G5"), ("E6", "A5"), ("G5", "C6"), ("A5", "E5"), ("E6", "C6"), ("G6", "C6"), ("A5", "D6")][k]
    fa, fb = float(hz(N(a))), float(hz(N(b)))
    y = np.zeros(secs(0.8))
    long = r.uniform(0.85, 1.2)

    def touch(v, bright):
        u = lambda f, x: [(f, 1.0 * x, 0.30 * long * (1000 / f) ** 0.5), (f * 1.0045, 0.12 * x, 0.24 * long), (f * 0.9955, 0.12 * x, 0.24 * long), (f * 2.0, 0.17 * bright * x, 0.10), (f * 1.52, 0.10 * x, 0.06),
                          (f * 2.72, 0.16 * bright * x, 0.05), (f * 3.63, 0.09 * bright * x, 0.028)]
        z = modes(u(fa, 0.8) + u(fb, 0.55) + [(fb * 0.5, 0.35, 0.045)], 0.6, r, 0.0011, 0.18)
        c = hiss(hump(secs(0.02), 0, 0.0005, 0.0016), (900, 2600), r)
        z[:len(c)] += 0.30 * bright * c
        return z * v
    put(y, touch(1.0, 1.0), 0.0)
    gap = r.uniform(0.034, 0.062)
    put(y, touch(r.uniform(0.28, 0.42), 0.7), gap)
    if k % 2:
        put(y, touch(r.uniform(0.10, 0.17), 0.5), gap * 1.65)
    # The rattle of a real glass being touched. It rings at 2254 Hz, so it is slowed until that falls on the higher note (or an octave under).
    x = begin(rec("earshot: glass-tap", 0.095, 0.22, speed=max(fa, fb) / 2254.0 * (0.5 if k == 6 else 1.0)), 0.2)
    put(y, filt(x, "band", (500, 2100)), 0.0, 0.16)
    return finish(y, -26, 300, 6200, 4, (0.7, 14), 0.68, 0.15)


def chime(k):
    """C5 exactly. One take, so that a tune made of it is one instrument."""
    r = rng("chime", 0)
    f = float(hz(N("C5")))
    y = modes([(f, 1, 1.9), (f * 2, 0.20, 1.1), (f * 3, 0.10, 0.55), (f * 4, 0.035, 0.30), (f * 5.4, 0.012, 0.10)], 2.0, r, 0.003)
    c = hiss(hump(secs(0.03), 0, 0.0012, 0.004), (500, 1800), r)
    y[:len(c)] += 0.08 * c
    return finish(y, -26, 200, 6500, 0, (1.0, 13), 1.9, 0.7)


def needles(k):
    """One stitch: the points cross, the wool slips over, the needles part."""
    r = rng("needles", k)
    y = np.zeros(secs(0.5))
    f = r.uniform(820, 980)
    put(y, tick(f, r, 7, 0.0006), 0.0, 0.55)
    n = secs(r.uniform(0.10, 0.15))
    put(y, hiss(np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5, (600, 2100), r), 0.05, 0.16)
    put(y, tick(f * r.uniform(1.1, 1.25), r, 6, 0.0006), r.uniform(0.18, 0.24), 0.36)
    if k % 2:
        put(y, tick(f * 0.9, r, 6, 0.0006), r.uniform(0.27, 0.31), 0.16)
    return finish(y, -31, 220, 5000, 3, (0.45, 17), 0.42)


def sand(k):
    """A finger drawn through wet sand, slowly there and back. Built on a circle, so the end is the beginning."""
    r = rng("sand", 0)
    n = secs(6.4)
    x = np.arange(n) / n
    e = 0.60 + 0.22 * np.sin(2 * np.pi * 3 * x) + 0.10 * np.sin(2 * np.pi * 7 * x + 1.0) + 0.08 * np.sin(2 * np.pi * 11 * x + 2.2)
    hit = (r.random(n) < 7000 / SR * e) * np.minimum(np.exp(0.6 * r.standard_normal(n)), 3) * r.choice([-1.0, 1.0], n) * e
    few = (r.random(n) < 90 / SR * e) * np.minimum(np.exp(0.5 * r.standard_normal(n)), 2.5) * r.choice([-1.0, 1.0], n)
    f = np.fft.rfftfreq(n, 1 / SR)

    def round_(z, lo, hi):
        g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
        return np.fft.irfft(np.fft.rfft(z) * g, n)
    a = round_(hit, 380, 1150)
    b = round_(hit * r.standard_normal(n), 1200, 2300)
    c = round_(few, 450, 1500)
    y = a / a.std() + 0.16 * b / b.std() + 0.15 * c / c.std()
    # Begin the circle where hardly anything moves.
    m = np.convolve(np.abs(np.concatenate([y, y[:441]])), np.ones(441), "valid")[:n]
    y = np.roll(y, -(int(m.argmin()) + 220))
    return kit.level(y, -31, kit.lufs, -6.3)


def bubble(k):
    """A soap bubble: hardly anything, a wet tick and its tiny round echo."""
    r = rng("bubble", k)
    y = np.zeros(secs(0.25))
    f = float(hz([N("G5"), N("A5"), N("C6"), N("E5")][k]))
    put(y, hiss(hump(secs(0.03), 0, 0.0007, 0.0035), (700, 2600), r), 0.0, 0.42)
    put(y, drop(f, 0.09, 0.4, half=0.014), 0.001, 1.0)
    for i in range(4):
        put(y, drop(r.uniform(1300, 2100), 0.03, 0.1), r.uniform(0.02, 0.10), 0.07 * r.random())
    return finish(y, -27, 250, 5200, 3, (0.5, 14), 0.3)


def cast(k):
    """The rod goes over, line runs out through the air, and far away the float touches down."""
    r = rng("cast", k)
    s = 1.35
    n = secs(s)
    t = np.arange(n) / SR
    y = np.zeros(n)
    x = r.standard_normal(n)
    e = np.interp(t, [0, 0.10, 0.17, 0.34, s], [0.05, 0.6, 1.0, 0, 0]) ** 1.5
    c = np.interp(t, [0, 0.17, 0.4, s], [350, 1150 + 90 * k, 420, 300])
    y += 0.62 * filt(kit.sweep_low(filt(x, "high", 260), c), "low", 2600) * e
    whir = np.interp(t, [0, 0.16, 0.26, 0.6, 0.92 + 0.03 * k, 1.0 + 0.03 * k], [0, 0, 1, 0.55, 0.12, 0]) ** 1.2
    rate = np.interp(t, [0, 0.2, 1.0], [95, 90, 40])
    y += 0.42 * filt(r.standard_normal(n), "band", (650, 1900)) * whir * (0.55 + 0.45 * np.cos(2 * np.pi * np.cumsum(rate) / SR))
    put(y, drop(r.uniform(640, 760), 0.15, 0.35), 0.99 + 0.03 * k, 0.09)
    put(y, hiss(hump(secs(0.06), 0, 0.001, 0.010), (600, 2000), r), 0.985 + 0.03 * k, 0.08)
    return finish(y, -28, 200, 4800, 3, (0.7, 14), 1.35, 0.2, early=0.08)


def reel(k):
    """A small wooden reel with a wooden pawl, turned by hand."""
    r = rng("reel", k)
    s = [0.85, 0.95, 0.75][k]
    y = np.zeros(secs(s + 0.15))
    t = 0.0
    i = 0
    while t < s:
        e = 0.45 + 0.55 * np.sin(np.pi * t / s) ** 0.7
        put(y, tick([610, 655, 590, 630][i % 4] * r.uniform(0.985, 1.015), r, 6, 0.0009), t, 0.5 * e * r.uniform(0.7, 1.0) * [1, 0.7, 0.85, 0.65][i % 4])
        t += (0.047 + 0.016 * np.cos(np.pi * t / s) ** 2) * r.uniform(0.93, 1.07)
        i += 1
    y += 0.07 * hiss(np.sin(np.pi * np.linspace(0, 1, len(y))), (420, 1500), r)
    return finish(y, -29, 200, 4600, 3, (0.5, 16), 1.05)


def float_(k):
    """The float is pulled under and comes up again."""
    r = rng("float", k)
    y = np.zeros(secs(0.7))
    f = float(hz([N("C5"), N("A4"), N("D5")][k]))
    put(y, drop(f, 0.2, 0.30, half=0.034), 0.0, 1.0)
    put(y, drop(f * 1.33, 0.15, 0.30), 0.13 + 0.02 * r.random(), 0.42)
    put(y, tick(f * 1.5, r, 8, 0.001), 0.0, 0.15)
    e = np.sin(np.pi * np.linspace(0, 1, secs(0.4))) ** 2
    put(y, hiss(e, (380, 1400), r), 0.06, 0.12)
    return finish(y, -27, 200, 4500, 2, (0.7, 14), 0.6)


# ---------- stories ----------

def whale(k):
    """Units of a humpback's song, far down: long moans that bend, a cry, a low groan. The sea carries them and rounds them off."""
    r = rng("whale", k)
    song = [  # start, length, [(part of the length, hertz)...], loud, flutter, brightness
        [(0.0, 1.7, [(0, 196), (0.35, 262), (0.8, 330), (1, 300)], 0.9, 0.05, 0.9), (1.95, 1.0, [(0, 523), (0.5, 640), (1, 392)], 0.5, 0.03, 0.5),
         (3.15, 1.9, [(0, 330), (0.3, 262), (1, 147)], 1.0, 0.18, 1.0)],
        [(0.0, 1.3, [(0, 262), (0.6, 392), (1, 440)], 0.7, 0.04, 0.8), (1.5, 1.2, [(0, 262), (0.6, 392), (1, 523)], 0.75, 0.04, 0.7),
         (2.95, 2.2, [(0, 440), (0.25, 392), (0.7, 220), (1, 165)], 1.0, 0.12, 1.0)],
        [(0.0, 2.2, [(0, 147), (0.5, 196), (1, 220)], 1.0, 0.24, 1.1), (2.4, 0.8, [(0, 392), (0.7, 587), (1, 620)], 0.5, 0.03, 0.5),
         (3.35, 0.8, [(0, 440), (0.7, 659), (1, 587)], 0.5, 0.03, 0.5), (4.35, 1.4, [(0, 294), (0.4, 262), (1, 196)], 0.85, 0.10, 0.9)]][k]
    from scipy.ndimage import gaussian_filter1d
    y = np.zeros(secs(6.2))
    for at, long, pts, loud, flut, br in song:
        n = secs(long)
        x = np.linspace(0, 1, n)
        f0 = np.exp(gaussian_filter1d(np.interp(x, [p[0] for p in pts], np.log([p[1] for p in pts])), secs(0.11), mode="nearest"))
        f0 *= 1 + 0.006 * np.sin(2 * np.pi * 3.1 * x * long + r.uniform(0, 6))
        amp = np.interp(x, [0, 0.22, 0.6, 1], [0, 1, 0.85, 0]) ** 1.5
        u = voice(f0, amp, [(250, 180, 0.8), (460, 200, 1.0 * br), (900, 320, 0.40 * br), (1500, 500, 0.12 * br)], r, 0.012, 17.0, flut, 0.9, 12, 0.12)
        put(y, u, at, loud)
    y = filt(filt(y, "low", 1500, 2), "high", 90, 1)
    ir = kit.space(4.2, 1.1, 0.30, 0.03, 1.0, 1800.0, 23, 0.1)[:, 0]
    w = signal.fftconvolve(y, ir)
    z = np.zeros(secs(8.0))
    put(z, y, 0, 0.62)
    put(z, w * db(kit.loudest(y) - kit.loudest(w) - 2.5), 0)
    return finish(z, -22, 80, 2500, 0, None, 7.9, 1.8, start=False)


def chirp_bird(k):
    """A small honeyeater, some way off in the scrub: a few quick liquid whistles, each a little bent."""
    r = rng("bird", k)
    tune = [[("C7", 0.0, 0.07, 1.10), ("G6", 0.11, 0.09, 0.90), ("C7", 0.24, 0.12, 0.93)], [("A6", 0.0, 0.08, 0.90), ("D7", 0.13, 0.06, 1.12), ("A6", 0.23, 0.08, 0.90), ("D7", 0.35, 0.11, 0.92)],
            [("G6", 0.0, 0.06, 1.12), ("G6", 0.10, 0.06, 1.12), ("C7", 0.21, 0.14, 0.88)], [("D7", 0.0, 0.10, 0.88), ("C7", 0.15, 0.07, 1.1), ("G6", 0.27, 0.12, 0.92)]][k]
    y = np.zeros(secs(0.8))
    for m, at, d, bend in tune:
        n = secs(d)
        x = np.linspace(0, 1, n)
        f = float(hz(N(m))) * bend ** (2 * (x - 0.35)) * (1 + 0.008 * np.sin(2 * np.pi * 55 * x * d))
        ph = 2 * np.pi * np.cumsum(f) / SR
        put(y, (np.sin(ph) + 0.05 * np.sin(2 * ph)) * np.sin(np.pi * x ** 0.7) ** 1.4, at, r.uniform(0.65, 1))
    return finish(filt(y, "low", 3000, 1), -30, 500, 6000, 0, (1.1, 6), 1.3, 0.3)


def knock_door(k):
    """Knuckles on a small wooden door, politely."""
    r = rng("knockdoor", k)
    y = np.zeros(secs(1.0))
    at = [[0, 0.20, 0.42], [0, 0.23, 0.44], [0, 0.17, 0.33]][k]
    for i, a in enumerate(at):
        f = [232, 224, 240][k] * r.uniform(0.98, 1.02)
        put(y, modes([(f, 1, 0.15), (f * 1.72, 0.8, 0.12), (f * 2.6, 0.55, 0.08), (f * 4.3, 0.25, 0.04)], 0.25, r, 0.0016, 0.3), a, 0.6 * [0.8, 1, 0.7][i])
        put(y, filt(rec("earshot: knock-hollow", speed=0.9 + 0.05 * k + 0.02 * i), "low", 1900), a, 0.45 * [0.8, 1, 0.7][i])
    return finish(y, -24, 120, 3800, 2, (0.6, 14), 0.95)


def bell_(k):
    """A small ship's bell over the water: two strokes, as sailors count, or one."""
    r = rng("bell", k)
    f = float(hz(N("G5"))) if k < 2 else float(hz(N("C6")))
    y = np.zeros(secs(4.0))
    for i, at in enumerate([[0, 0.42], [0], [0, 0.46]][k]):
        put(y, modes([(f * 0.5, 0.35, 3.2), (f, 1, 2.6), (f * 1.003, 0.4, 2.4), (f * 1.5, 0.16, 1.5), (f * 2, 0.34, 1.3), (f * 3.01, 0.12, 0.6), (f * 4.1, 0.05, 0.3)], 3.5, r, 0.004, 0.1), at, [1, 0.82][i])
    return finish(filt(y, "low", 1800, 1), -28, 200, 4200, 2, (2.2, 5), 3.8, 1.3)


def note(k):
    """C4, 261.63 Hz: a steel tongue on a small wooden box, let go by a thumb. The octave and the twelfth come from the box, so it speaks on a phone."""
    r = rng("note", 0)
    f = 261.626
    s = 2.85
    y = modes([(f, 1.0, 3.4), (f * 2, 0.86, 3.0), (f * 3, 0.36, 2.0), (f * 4, 0.05, 0.8), (f * 6, 0.085, 0.20), (f * 5, 0.02, 0.5)], s, r, 0.0030)
    b = modes([(198, 0.45, 0.10), (392, 0.55, 0.09), (784, 0.24, 0.05)], 0.2, r, 0.0014)
    y[:len(b)] += 0.42 * b
    c = hiss(hump(secs(0.04), 0, 0.0015, 0.006), (450, 1700), r)
    y[:len(c)] += 0.09 * c
    return finish(y, -21, 90, 6000, 0, (0.9, 16), s, 0.9)


def pad(k):
    """C4: a wet finger round the rim of a glass. Each overtone breathes in its own time."""
    r = rng("pad", 0)
    s = 6.0
    t = T(s)
    e = np.sin(np.pi / 2 * np.clip(t / 2.0, 0, 1)) ** 2 * np.cos(np.pi / 2 * np.clip((t - 3.0) / 3.0, 0, 1)) ** 2
    y = np.zeros(len(t))
    for h, a in [(1, 1.0), (2, 0.66), (3, 0.30), (4, 0.11), (5, 0.04), (6, 0.025)]:
        for side, a in ((0, a * 1.6), (1, a * 0.4)):  # The second, weaker mode only makes it breathe: it can never cancel the first.
            f = 261.626 * h * (1 + side * 0.0011)
            swell = 1 + 0.22 * np.sin(2 * np.pi * r.uniform(0.18, 0.5) * t + r.uniform(0, 6))
            y += 0.5 * a * swell * np.sin(2 * np.pi * f * t + r.uniform(0, 6))
    b = filt(r.standard_normal(len(t)), "band", (400, 1500), 1)
    y += 0.012 * b / b.std() * (1 + 0.4 * np.sin(2 * np.pi * 1.1 * t))
    return finish(y * e, -25, 90, 5000, 0, (1.4, 12), s, 1.2, start=False)


# ---------- the list ----------
# name: (function, takes, table)
ALL = {
    "tap": (tap, 6, {"gap": 0.08, "spread": 0.02}),
    "open": (open_, 4, {"gap": 0.15, "spread": 0.04}),
    "close": (close, 4, {"gap": 0.15, "spread": 0.04}),
    "page": (page, 5, {"gap": 0.12, "spread": 0.05}),
    "letter": (letter, 3, {"gap": 0.3, "spread": 0.04}),
    "gift": (gift, 3, {"gap": 0.5, "spread": 0.03}),
    "photo": (photo, 3, {"gap": 0.4, "spread": 0.02}),
    "done": (done, 3, {"gap": 0.8, "spread": 0.0}),
    "found": (found, 4, {"gap": 0.6, "spread": 0.0}),
    "arrive": (arrive, 2, {"gap": 3.0, "spread": 0.0}),
    "step_sand": (step_sand, 6, {"gap": 0.12, "spread": 0.05}),
    "step_wet": (step_wet, 6, {"gap": 0.12, "spread": 0.05}),
    "step_wood": (step_wood, 6, {"gap": 0.12, "spread": 0.04}),
    "step_grass": (step_grass, 6, {"gap": 0.12, "spread": 0.05}),
    "step_earth": (step_earth, 6, {"gap": 0.12, "spread": 0.05}),
    "step_stone": (step_stone, 6, {"gap": 0.12, "spread": 0.04}),
    "step_shell": (step_shell, 6, {"gap": 0.12, "spread": 0.03}),
    "step_water": (step_water, 6, {"gap": 0.12, "spread": 0.05}),
    "step_snow": (step_snow, 6, {"gap": 0.12, "spread": 0.05}),
    "crab": (crab, 4, {"gap": 0.35, "spread": 0.0, "note": "C3 (130.81 Hz) at pitch 1, steady all the way: bend it by semitones to sing"}),
    "crab_ask": (crab_ask, 3, {"gap": 0.8, "spread": 0.02}),
    "crab_yes": (crab_yes, 3, {"gap": 0.8, "spread": 0.02}),
    "crab_sleepy": (crab_sleepy, 3, {"gap": 2.0, "spread": 0.02}),
    "rumble": (rumble, 3, {"gap": 1.5, "spread": 0.04}),
    "chirp": (chirp, 5, {"gap": 0.1, "spread": 0.01, "note": "C6 (1046.5 Hz) at pitch 1: the strongest squeak of every take"}),
    "scuttle": (scuttle, 4, {"gap": 0.4, "spread": 0.05}),
    "snip": (snip, 4, {"gap": 0.08, "spread": 0.04}),
    "bubbles": (bubbles, 3, {"gap": 0.6, "spread": 0.05}),
    "walk": (walk, 8, {"gap": 0.5, "spread": 0.04}),
    "walking": (walking, 0, {"gap": 0.0, "spread": 0.0, "loop": True}),
    "skip": (skip, 5, {"gap": 0.05, "spread": 0.05}),
    "plop": (plop, 4, {"gap": 0.08, "spread": 0.04}),
    "drip": (drip, 5, {"gap": 0.05, "spread": 0.0}),
    "clink": (clink, 8, {"gap": 0.05, "spread": 0.0}),
    "chime": (chime, 1, {"gap": 0.05, "spread": 0.0, "note": "C5 (523.25 Hz) at pitch 1"}),
    "needles": (needles, 6, {"gap": 0.1, "spread": 0.04}),
    "sand": (sand, 0, {"gap": 0.0, "spread": 0.0, "loop": True}),
    "bubble": (bubble, 4, {"gap": 0.04, "spread": 0.05}),
    "cast": (cast, 3, {"gap": 0.6, "spread": 0.03}),
    "reel": (reel, 3, {"gap": 0.3, "spread": 0.03}),
    "float": (float_, 3, {"gap": 0.2, "spread": 0.03}),
    "whale": (whale, 3, {"gap": 6.0, "spread": 0.03}),
    "chirp_bird": (chirp_bird, 4, {"gap": 0.1, "spread": 0.0}),
    "knock_door": (knock_door, 3, {"gap": 0.8, "spread": 0.03}),
    "bell": (bell_, 3, {"gap": 1.0, "spread": 0.0}),
    "note": (note, 1, {"gap": 0.0, "spread": 0.0, "note": "C4 (261.63 Hz) at pitch 1"}),
    "pad": (pad, 1, {"gap": 0.0, "spread": 0.0, "note": "C4 (261.63 Hz) at pitch 1"}),
}
# Home is a lawn on the crab's back; see world/home.gd.
STEP = {"sea": "step_grass", "long_sand": "step_sand", "washing_cove": "step_sand", "river_mouth": "step_earth", "green_pool": "step_earth",
        "grass_shoulder": "step_grass", "sounding_caves": "step_stone", "iceberg": "step_snow",
        "dunes": "step_sand", "middle": "step_grass", "burrows": "step_earth"}


def entry(files=0, **more):
    e = {"files": files, "db": 0, "gap": 0.05, "spread": 0.03, "loop": False, "at": {}, "as": "", "pitch": 1.0, "from": []}
    e.update(more)
    return e


def main(names):
    old = json.load(open(TABLE)) if os.path.exists(TABLE) else {}
    for name in names or ALL:
        make, takes, more = ALL[name]
        _using.clear()
        if more.get("loop"):
            kit.save(os.path.join(OUT, name + ".ogg"), make(0), quality=0.5)
        else:
            for k in range(takes):
                kit.save(os.path.join(OUT, "%s_%d.wav" % (name, k + 1)), make(k))
        old[name] = entry(takes, **{**more, "from": sorted(_using)})
        print(name, "ok", flush=True)
    old["step"] = entry(0, **{"as": "step_grass", "at": STEP, "gap": 0.12, "spread": 0.05})
    old["step_rug"] = entry(0, **{"as": "pat", "db": -11, "gap": 0.12, "spread": 0.05})  # Bare feet on cloth, with a floor under it.
    table = {n: old[n] for n in ["step", "step_rug"] + list(ALL) if n in old}
    with open(TABLE, "w") as f:
        f.write("{\n" + ",\n".join('"%s": %s' % (n, json.dumps(v)) for n, v in table.items()) + "\n}\n")


if __name__ == "__main__":
    main(sys.argv[1:])
