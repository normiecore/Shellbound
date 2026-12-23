"""Hands at work: making, building, planting, cooking and things at home.

python3 game/tools/sound/small_hands.py            renders everything and writes audio/small_hands.json
python3 game/tools/sound/small_hands.py knock saw   renders only these (the table is always written whole)

Most sounds are a layer of physics (struck wood, glazed pots, sand grains, bubbles, fibres that stick and slip) under or over a
layer of recorded sound. The recordings lie outside the project: SOUND_SOURCES names the folder that holds earshot/, mav/, ...
"""
import json, os, sys, zlib
import numpy as np
from scipy import signal
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import SR, secs, db, hz, note, filt, shelf, bell, fade, put, curve, noise, load

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "audio"))
SRC = os.environ.get("SOUND_SOURCES", "/tmp/claude-0/-home-claude/c01e5582-2d08-5b35-bb1e-499460424faf/scratchpad/dl")

# ---------- recordings ----------
_seen = {}
_read = {}


def _raw(path):
    if path not in _seen:
        _seen[path] = load(os.path.join(SRC, path), True)
    return _seen[path]


def ear(name, a=0.0, b=None, speed=1.0):
    """A piece of an earshot sound, a to b seconds. speed above 1 is smaller, higher and shorter."""
    return _cut(_raw("earshot/x/package/files/%s.mp3" % name), a, b, speed)


MAV = {"Door-Wood-Open-Close": "Effects/Doors", "Thud-Heavy-Dirt": "Effects/Impacts",
       "Wood-Crack": "Effects/Impacts", "Footsteps-Floorboards": "Effects/Footsteps", "Detail-Fire-Crackles": "Soundscape/Details",
       "Mid-Rain-On-Canopy": "Soundscape/Mid", "Bed-Stream": "Soundscape/Bed", "Detail-Drip": "Soundscape/Details"}


def mav(name, a=0.0, b=None, speed=1.0):
    if name not in _read:
        import glob
        _read[name] = os.path.relpath(glob.glob(os.path.join(SRC, "mav/x/package/**/%s.ogg" % name), recursive=True)[0], SRC)
    return _cut(_raw(_read[name]), a, b, speed)


def block(name, speed=1.0):
    """VSCO woodblock and claves."""
    d = "minicut1/x/package/VCSL/Idiophones/Struck Idiophones/"
    x = _raw(d + ("Claves/" if name.startswith("Claves") else "Woodblock/") + name + ".wav")
    i = int(np.argmax(np.abs(x) > 0.05 * np.abs(x).max()))
    return _cut(x, i / SR, i / SR + 0.4, speed)


def _cut(x, a, b, speed):
    y = x[secs(a):len(x) if b is None else secs(b)]
    if speed != 1.0:
        n = int(len(y) / speed)
        y = filt(y, "low", min(20000, 20500 / speed), 4) if speed > 1 else y
        y = signal.resample(np.pad(y, 400), int((len(y) + 800) / speed))[int(400 / speed):int(400 / speed) + n]
    y = y / (np.abs(y).max() + 1e-9)
    return fade(y, 0.0015, min(0.03, len(y) / SR / 4))


# ---------- physics ----------


def rng(*what):
    return np.random.default_rng(zlib.crc32(repr(what).encode()))


def strike(modes, seconds, contact=1.0, seed=0, rough=0.0):
    """modes: (hertz, loudness, seconds to fall 60 dB). contact: milliseconds of touch: soft hands touch longer and sound duller."""
    n = secs(seconds)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f, a, d in modes:
        if 30 < f < 15000:
            y += a * np.sin(2 * np.pi * f * t) * np.exp(-6.9078 * t / max(0.004, d))
    p = np.hanning(max(5, secs(contact / 1000)) + 2)
    if rough:
        p = p * (1 + rough * rng("rough", seed).standard_normal(len(p)))
    y = signal.fftconvolve(y, p / p.sum())[:n]
    return fade(y, 0.0, min(0.03, seconds / 5))


def wood(f0, seconds=0.35, eta=0.05, contact=1.2, seed=0, tilt=0.7, n=8):
    """A block or board. eta is how much the wood itself (and whatever it stands on) swallows: 0.02 hangs free, 0.08 stands in sand."""
    r = rng("wood", seed)
    k = np.array([1, 1.52, 2.14, 2.76, 3.55, 4.4, 5.4, 6.7])[:n]
    m = []
    for i, q in enumerate(k):
        f = f0 * q * r.uniform(0.96, 1.04) if i else f0
        m.append((f, q ** -tilt * r.uniform(0.6, 1.1), 2.2 / (eta * f) * r.uniform(0.8, 1.2)))
    return strike(m, seconds, contact, seed)


def cup(midi, seconds=1.2, seed=0, ring=0.85, contact=0.45, body=1.0):
    """A tuned porcelain cup touched with wood: one clear note, a slow shimmer from the handle, overtones that are gone at once."""
    f = float(hz(midi)); r = rng("cup", seed, midi)
    d = ring * (523.0 / f) ** 0.35
    m = [(f, 1.0, d), (f * 1.0035, 0.22, d * 0.8), (f * 2.0, 0.08, d * 0.4), (f * 2.99, 0.50 * r.uniform(0.8, 1.15), d * 0.42), (f * 5.03, 0.36 * r.uniform(0.7, 1.2), d * 0.20), (f * 7.4, 0.18, d * 0.08), (f * 0.5, 0.10 * body, d * 0.16)]
    y = strike(m, seconds, contact, seed)
    return y


def pot(f0, seconds=0.6, ring=0.3, contact=0.8, seed=0, bright=1.0):
    """A glazed pot, bowl or plate standing on something: shell modes in pairs, soon damped."""
    r = rng("pot", seed)
    m = []
    for i, (q, a) in enumerate([(1, 1), (1.0025, 0.35), (1.94, 0.35), (2.68, 0.42), (2.71, 0.2), (4.1, 0.24), (5.3, 0.16), (6.9, 0.08)]):
        m.append((f0 * q * (r.uniform(0.985, 1.015) if q > 1.5 else 1), a * r.uniform(0.7, 1.15) * (bright if q > 1.5 else 1), ring * q ** -0.8))
    return strike(m, seconds, contact, seed)


def grains(n, density, lo, hi, seed, cycles=2.0, uneven=0.8, bands=12, dark=0.25):
    """Many small touches: sand, reeds, leaves, bristles. density is touches a second (a number or one per sample)."""
    r = rng("grains", seed)
    hit = np.flatnonzero(r.random(n) < np.broadcast_to(density, n) / SR)
    amp = np.minimum(r.lognormal(0, uneven, len(hit)), 2.2) * r.choice([-1, 1], len(hit))
    fs = np.geomspace(lo, hi, bands) * r.uniform(0.95, 1.05, bands)
    which = r.integers(0, bands, len(hit))
    y = np.zeros(n)
    for b, f in enumerate(fs):
        x = np.zeros(n)
        np.add.at(x, hit[which == b], amp[which == b])
        k = np.arange(secs(min(0.05, cycles * 7 / f))) / SR
        ker = np.sin(2 * np.pi * f * k) * np.exp(-k * f / cycles) * (1 - np.exp(-k * f * 2))
        y += signal.fftconvolve(x, ker * (f / lo) ** -dark)[:n]
    return y


def bubble(f, seconds=None, rise=0.1, grow=0.004):
    """One bubble shut under water: the smaller the higher, and its note climbs a little as it nears the surface (Minnaert).
    Only a little: a climb that can be heard as one turns water into a cartoon."""
    rise *= 0.35
    rad = 3.26 / f
    d = 0.13 / rad + 0.0072 * rad ** -1.5
    n = secs(seconds or min(0.25, 7 / d))
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * np.cumsum(f * (1 + rise * d * t)) / SR) * np.exp(-d * t) * (1 - np.exp(-t / grow))
    return fade(y, 0.0005, min(0.02, n / SR / 3))


def slips(n, rate, seed, jitter=0.15, uneven=0.3):
    """Stick and slip: a train of small jerks, `rate` a second (one per sample), never quite regular."""
    r = rng("slips", seed)
    ph = np.cumsum(np.broadcast_to(rate, n) / SR)
    y = np.zeros(n)
    at = 0.0
    while True:
        at += max(0.2, r.normal(1.0, jitter))
        i = int(np.searchsorted(ph, at))
        if i >= n:
            return y
        y[i] += max(0.05, r.normal(1.0, uneven))


def through(x, modes):
    """A train of jerks heard through a thing that rings: modes as in strike()."""
    n = secs(max(m[2] for m in modes))
    return signal.fftconvolve(x, strike(modes, n / SR, 0.5))[:len(x)]


def env(points, n):
    """A smooth hand movement through (seconds, loudness) points."""
    e = curve(points, n)
    w = np.hanning(secs(0.02) | 1)
    return np.convolve(np.pad(e, len(w) // 2, mode="edge"), w / w.sum(), "valid")[:n]


def hiss(n, lo, hi, seed, colour="pink"):
    return filt(filt(noise(n, zlib.crc32(repr(seed).encode()) % 2 ** 31, colour), "low", hi, 2), "high", lo, 2)


def tame(x, over=1.7):
    """Holds back single cracks that stand far out of the sound around them."""
    level_ = lambda s: np.sqrt(np.convolve(x ** 2, np.hanning(secs(s) | 1) / np.hanning(secs(s) | 1).sum(), "same") + 1e-12)
    g = np.minimum(1, over * level_(0.08) / level_(0.004))
    w = np.hanning(secs(0.004) | 1)
    return x * np.convolve(np.pad(g, len(w) // 2, mode="edge"), w / w.sum(), "valid")[:len(x)]


def china(speed):
    """The clatter of a cup, without the glitter on top of it."""
    return filt(ear("cup-set", 0.0, None, speed), "low", 4200, 4)


def plate(which, speed):
    """A real plate set on a table: one of its three touches."""
    a, b = [(0.056, 0.2), (0.224, 0.38), (0.445, 0.6)][which % 3]
    x = filt(ear("plate-set", a, b, speed), "low", 4200, 4)
    return x * np.exp(-np.arange(len(x)) / secs(0.05))


def rustle(a, b, speed):
    """Heavy cloth moving. Slowed down, the recording whistles faintly near 3 and 5.5 kHz, so that part is left out."""
    return filt(ear("cloth-rustle", a, b, speed), "low", 2200, 4)


def canvas(seconds):
    return np.zeros(secs(seconds))


def one(x):
    return x / (np.abs(x).max() + 1e-9)


def loud1(x):
    """Brought to one loudness, so that layers can be mixed by plain numbers."""
    return x * db(-24 - kit.loudest(x))


# ---------- finishing ----------


_airs = {}


def place_air(seconds):
    """The answer of a small outdoor place: soft, a few nearby surfaces, dark tail. Bands are cut so that they add up evenly."""
    if seconds not in _airs:
        r = rng("air"); n = secs(seconds * 1.2); t = np.arange(n) / SR
        edges = np.array([150, 350, 800, 1800, 4000, 9000.0])
        f = np.fft.rfftfreq(n, 1 / SR); lf = np.log(np.maximum(f, 20))
        y = np.zeros(n)
        for i in range(len(edges)):
            w = np.interp(lf, np.log(edges), np.eye(len(edges))[i])  # neighbours overlap in a triangle
            band = np.fft.irfft(np.fft.rfft(r.standard_normal(n)) * np.sqrt(w), n)
            y += band * np.exp(-6.9078 * t / (seconds * [1.0, 1.0, 0.9, 0.7, 0.5, 0.35][i])) * [0.6, 1, 1, 0.8, 0.5, 0.2][i]
        y *= 1 - np.exp(-t / 0.010)
        for at, g in [(0.0052, 9), (0.0117, -6), (0.0189, 5), (0.0310, -3.5)]:  # the ground, the shell wall, the hut
            y[secs(at):secs(at) + 24] += g * np.hanning(24)
        _airs[seconds] = np.concatenate([np.zeros(secs(0.006)), y])
    return _airs[seconds]


def air(x, seconds, under):
    """A hint of the small outdoor place that every sound of the game stands in."""
    y = signal.fftconvolve(np.concatenate([x, np.zeros(secs(0.02))]), place_air(seconds))
    y = filt(y, "high", 220, 1)
    n = len(x) + secs(seconds * 0.8)
    out = np.zeros(n)
    out[:len(x)] = x
    m = min(n, len(y))
    out[:m] += y[:m] * db(-under + kit.loudest(x) - kit.loudest(y))
    return out


def finish(x, target, low=110, top=8000, soft=4.0, space=0.5, under=16, most=0.8, first=0.02, tail=-56, ceiling=-6.3, press=0.0):
    if press:  # rounds the very first swing, so that short knocks reach their loudness without being cut by the limiter
        x = np.tanh(press * one(x))
    x = filt(np.asarray(x, float), "high", low, 2)
    if soft:
        x = bell(x, 3500, -soft, 0.7)
    x = filt(x, "low", top, 2)
    a = np.abs(x)
    i = int(np.argmax(a > first * a.max()))
    x = x[max(0, i - secs(0.001)):]
    x = fade(x, 0.0008, 0.01)
    x = air(x, space, under)
    h = secs(0.01)
    e = np.array([np.sqrt((x[j:j + h] ** 2).mean()) for j in range(0, len(x) - h, h)])
    last = np.flatnonzero(e > e.max() * db(tail))
    n = min(len(x), secs(most), (last[-1] + 2) * h)
    x = fade(x[:n], 0.0008, min(0.14, n / SR * 0.35))
    x = x - x.mean() * np.hanning(len(x)) * 2
    return kit.level(x, target, kit.loudest, ceiling)


SOUNDS = {}


def sound(name, takes, target, says, frm=(), gap=0.05, spread=0.03, gain=0, **how):
    def keep(f):
        SOUNDS[name] = dict(make=f, takes=takes, target=target, says=says, frm=list(frm), gap=gap, spread=spread, how=how, loop=False, gain=gain)
        return f
    return keep


def lasting(name, target, says, frm=()):
    def keep(f):
        SOUNDS[name] = dict(make=f, takes=1, target=target, says=says, frm=list(frm), gap=0, spread=0, how={}, loop=True, gain=0)
        return f
    return keep


# ---------- building ----------


@sound("knock", 6, -24, "a wooden peg struck by wood and going into damp sand", ["earshot: knock-wood", "earshot: knock-hollow", "earshot: land-dirt"], spread=0.03, top=7000, most=0.42, press=1.6)
def knock(k):
    r = rng("knock", k)
    f = [415, 468, 384, 502, 440, 400][k]
    y = canvas(0.42)
    put(y, loud1(wood(f, 0.32, 0.031, 1.9, ("knock", k), 0.6)), 0.0, 0.85)
    put(y, loud1(wood(f * 2.31, 0.2, 0.045, 0.6, ("tip", k), 0.8, 4)), 0.0004, 0.28)  # the striker answers higher
    put(y, loud1(ear("knock-wood", 0.008, None, [1.0, 1.08, 0.92, 1.13, 0.96, 0.88][k])), 0.0, 0.55)
    put(y, loud1(ear("knock-hollow", 0.0, None, r.uniform(0.95, 1.2))), 0.001, 0.42)
    put(y, loud1(ear("land-dirt", 0.012, 0.2, r.uniform(1.15, 1.4))), 0.003, 0.2)
    n = secs(0.2)
    put(y, loud1(grains(n, 2200 * np.exp(-np.arange(n) / secs(0.02)), 700, 3800, ("knock", k), 2.0, 0.5) * np.exp(-np.arange(n) / secs(0.03))), 0.008, 0.13)
    return y


@sound("place", 6, -24, "something wooden set down: one edge, then the rest", ["earshot: knock-hollow", "earshot: knock-table", "earshot: hit-wood"], spread=0.03, top=6500, most=0.5)
def place(k):
    r = rng("place", k)
    f = [348, 375, 332, 398, 362, 322][k]
    gap = [0.030, 0.046, 0.022, 0.038, 0.058, 0.034][k]
    y = canvas(0.5)
    put(y, loud1(wood(f * 1.35, 0.3, 0.06, 1.4, ("p1", k), 0.5)), 0.0, 0.42)
    put(y, loud1(ear("knock-table", 0.008, None, 1.05 + 0.05 * (k % 3))), 0.0, 0.25)
    put(y, loud1(wood(f, 0.34, 0.048, 1.6, ("p2", k), 0.45)), gap, 0.8)
    put(y, loud1(ear("knock-hollow", 0.0, None, [0.98, 1.08, 0.92, 1.14, 1.03, 0.88][k])), gap, 0.6)
    put(y, loud1(ear("hit-wood", 0.0, None, r.uniform(1.0, 1.25))), gap, 0.22)
    if k % 2:
        put(y, loud1(wood(f * 1.7, 0.2, 0.08, 1.2, ("p3", k), 0.6)), gap * 2.1, 0.10)
    return y


@sound("place_stone", 4, -24, "a stone set down on sand and grit", ["earshot: land-concrete", "earshot: land-dirt"], spread=0.04, top=6500, most=0.45, press=1.2)
def place_stone(k):
    r = rng("stone", k)
    y = canvas(0.45)
    f = [520, 610, 470, 565][k]
    m = [(f * q * r.uniform(0.97, 1.03), a, 0.075 * q ** -0.7) for q, a in [(1, 1), (1.62, 0.8), (2.3, 0.7), (3.4, 0.45), (4.7, 0.25)]]
    put(y, loud1(strike(m, 0.2, 0.9, k)), 0.0, 0.7)
    put(y, loud1(ear("land-dirt", 0.012, 0.3, r.uniform(1.1, 1.3))), 0.0, 0.4)
    put(y, loud1(ear("land-concrete", 0.0, 0.3, r.uniform(0.9, 1.1))), 0.0, 0.25)
    n = secs(0.3)
    put(y, loud1(grains(n, 900 * env([(0, 0.3), (0.03, 1), (0.10 + 0.03 * k, 0.4), (0.26, 0)], n), 700, 3500, ("stone", k), 2.5) * env([(0, 1), (0.08, 0.6), (0.27, 0.15)], n)), 0.012, 0.24)
    put(y, loud1(strike([(q * 0.93, a, d) for q, a, d in m], 0.2, 1.2, k)), [0.062, 0.085, 0.05, 0.11][k], 0.16)
    return y


@sound("place_clay", 5, -24, "a glazed pot set down on wood", ["earshot: cup-set", "earshot: plate-set", "earshot: knock-hollow"], spread=0.02, top=7500, most=0.7)
def place_clay(k):
    y = canvas(0.7)
    f = float(hz(note(["G5", "E5", "A5", "D5", "C5"][k])))
    gap = [0.042, 0.058, 0.034, 0.05, 0.066][k]
    put(y, loud1(pot(f, 0.5, 0.20, 0.55, ("c1", k), 1.1)), 0.0, 0.40)
    put(y, loud1(pot(f, 0.6, 0.34, 0.6, ("c2", k), 1.0)), gap, 0.62)
    put(y, loud1(china([0.62, 0.54, 0.68, 0.5, 0.58][k])), 0.0, 0.18)
    put(y, loud1(plate(k, [0.72, 0.62, 0.78, 0.58, 0.66][k])), gap, 0.24)
    put(y, loud1(ear("knock-hollow", 0.0, None, [1.0, 0.9, 1.1, 0.95, 0.85][k])), gap, 0.50)
    put(y, loud1(wood(350 - 15 * k, 0.25, 0.07, 1.5, ("cw", k), 0.6)), gap, 0.3)
    return y


@sound("place_cloth", 3, -28, "folded cloth laid down", ["earshot: drop-sack", "earshot: cloth-rustle"], spread=0.04, top=5000, most=0.5)
def place_cloth(k):
    y = canvas(0.5); n = secs(0.38)
    r = rng("pcl", k)
    x = rustle(0.08 + 0.1 * k, 0.34 + 0.1 * k, 0.62)
    put(y, loud1(hiss(n, 260, 1700, ("pc", k)) * env([(0, 0.5), (0.02, 1), (0.07, 0.45), (0.2 + 0.04 * k, 0.12), (0.37, 0)], n)), 0.0, 0.6)
    put(y, loud1(x * env([(0, 1), (0.15, 0.6), (0.4, 0)], len(x))), 0.015, 0.35)
    put(y, loud1(filt(filt(ear("drop-sack", 0.012, 0.16, r.uniform(1.0, 1.2)), "low", 1800, 2), "high", 200, 2)), 0.0, 0.34)
    return y


@sound("place_metal", 4, -25, "a tin or a lantern set down, its handle falling over", ["earshot: can-drop", "earshot: knock-hollow"], spread=0.03, top=6500, soft=6, most=0.7)
def place_metal(k):
    r = rng("tin", k)
    y = canvas(0.7)
    f = float(hz(note(["E5", "G5", "D5", "A5"][k])))
    def tin(ring, seed):
        rr = rng("tinm", k)
        return strike([(f * q * (rr.uniform(0.99, 1.01) if q > 1 else 1), a, ring * q ** -0.5) for q, a in [(1, 1), (1.51, 0.7), (2.24, 0.75), (3.02, 0.6), (4.1, 0.45), (5.6, 0.3)]], 0.6, 0.45, seed)
    gap = [0.05, 0.036, 0.06, 0.044][k]
    put(y, loud1(tin(0.16, 1)), 0.0, 0.40)
    put(y, loud1(tin(0.34, 2)), gap, 0.55)
    put(y, loud1(ear("knock-hollow", 0.0, None, r.uniform(1.0, 1.2))), gap, 0.32)
    x = filt(ear("can-drop", 0.0, 0.3, r.uniform(0.75, 0.9)), "low", 4000, 2)
    put(y, loud1(x * np.exp(-np.arange(len(x)) / secs(0.07))), gap, 0.34)
    put(y, loud1(strike([(1320 + 90 * k, 1, 0.05), (2150 + 120 * k, 0.5, 0.04)], 0.1, 0.5)), [0.17, 0.2, 0.15, 0.23][k], 0.10)
    return y


@sound("rope", 5, -27, "a rope drawn tight, its strands creaking", ["earshot: leather-grab"], spread=0.03, top=5500, most=0.6, first=0.03)
def rope(k):
    r = rng("rope", k)
    d = [0.42, 0.5, 0.36, 0.46, 0.54][k]
    n = secs(d + 0.06); y = canvas(d + 0.1)
    rate = env([(0, 62 + 5 * k), (d * 0.6, 118 + 9 * k), (d, 185 + 8 * k)], n)
    pull = env([(0, 0.35), (0.05, 0.8), (d * 0.55, 0.7), (d * 0.86, 1), (d, 0)], n)
    m = [(f * r.uniform(0.92, 1.08), a, 0.018) for f, a in [(430, 0.8), (690, 1), (1060, 0.8), (1580, 0.5), (2300, 0.25)]]
    put(y, loud1(through(slips(n, rate, ("rope", k), 0.22, 0.5), m) * pull), 0, 0.62)
    put(y, loud1(hiss(n, 450, 3600, ("rope", k)) * pull * (0.35 + 0.65 * env([(i * 0.03, r.uniform(0.2, 1)) for i in range(25)], n))), 0, 0.30)
    x = ear("leather-grab", 0.02, None, r.uniform(0.7, 0.85))
    put(y, loud1(x), d * 0.35, 0.35)
    put(y, loud1(wood(520 + 30 * k, 0.1, 0.12, 1.5, ("knot", k))), d * 0.93, 0.18)  # the knot bites
    return y


@sound("cloth", 5, -28, "cloth shaken out once, then falling", ["earshot: cloth-flag", "earshot: cloth-rustle"], spread=0.04, top=5000, most=0.95, first=0.03)
def cloth(k):
    r = rng("cloth", k)
    y = canvas(1.0)
    snap = [0.16, 0.2, 0.13, 0.18, 0.23][k]
    n = secs(snap + 0.2)
    put(y, loud1(hiss(n, 240, 1500, ("cl", k)) * env([(0, 0.32), (snap * 0.7, 0.55), (snap, 1), (snap + 0.035, 0.4), (snap + 0.19, 0)], n) ** 1.3), 0, 0.7)
    f = ear("cloth-flag", [0.18, 0.32, 0.40, 0.18, 0.32][k], [0.33, 0.47, 0.56, 0.47, 0.56][k], [0.9, 1.0, 0.85, 1.1, 0.95][k])
    put(y, loud1(tame(filt(f, "low", 3000, 2))), snap - 0.02, 0.5)
    n = secs(0.6)
    fall = env([(0, 0), (0.12, 0.8), (0.28 + 0.03 * k, 1), (0.45, 0.4), (0.58, 0)], n)
    wave = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(env([(0, 9), (0.6, 5)], n)) / SR + k)
    put(y, loud1(hiss(n, 300, 1900, ("fall", k)) * fall * wave), snap + 0.06, 0.34)
    x = rustle(0.05, 0.5, r.uniform(0.6, 0.75))
    put(y, loud1(x * env([(0, 0), (0.1, 1), (0.4, 0.5), (0.65, 0)], len(x))), snap + 0.08, 0.20)
    return y


@sound("clay", 6, -24, "wet clay pressed with the thumbs", ["earshot: step-mud"], spread=0.04, top=4500, most=0.45, first=0.03, low=140)
def clay(k):
    r = rng("clay", k)
    d = [0.19, 0.23, 0.17, 0.21, 0.25, 0.2][k]
    n = secs(d + 0.08); y = canvas(0.45)
    # The press: soft, dull, closing as the clay gives way.
    x = noise(n, 900 + k, "pink")
    cut = env([(0, 900), (0.03, 1500 + 90 * k), (d, 480)], n)
    press = env([(0, 0.55), (0.018, 1), (0.07, 0.5), (d, 0.16), (d + 0.07, 0)], n)
    put(y, loud1(kit.sweep_low(filt(x, "high", 260, 2), cut) * press), 0, 0.62)
    # The body of the lump: low, very dead.
    put(y, loud1(strike([(f * r.uniform(0.94, 1.06), a, t) for f, a, t in [(205, 0.7, 0.09), (330, 1.0, 0.07), (520, 0.7, 0.05), (780, 0.3, 0.035)]], 0.15, 3.5)), 0, 0.5)
    # Wet films opening and closing: small bubbles and clicks, mostly as the thumb leaves.
    for i in range(r.integers(7, 12)):
        at = d * r.choice([r.uniform(0.05, 0.4), r.uniform(0.6, 1.1)])
        put(y, bubble(r.uniform(520, 1500), rise=0.18, grow=0.0015), at, 0.026 * r.lognormal(0, 0.4))
    m = filt(ear("step-mud", [0.03, 0.11, 0.17, 0.09, 0.2, 0.26][k], [0.2, 0.3, 0.34, 0.26, 0.4, 0.46][k], [0.55, 0.62, 0.5, 0.58, 0.66, 0.6][k]), "low", 2200, 2)
    m = m * env([(0, 0.5), (0.05, 1), (len(m) / SR, 0.1)], len(m))
    put(y, loud1(m), 0.004, 0.46)
    return y


@sound("make", 4, -21, "a thing is finished: two wood knocks, then two or three tuned cups", ["earshot: knock-wood"], gap=0.4, spread=0.0, top=8000, soft=3, space=0.8, under=14, most=2.2, tail=-60)
def make(k):
    y = canvas(2.3)
    a, b = [(0.0, 0.17), (0.0, 0.145), (0.0, 0.19), (0.0, 0.16)][k]
    for i, (at, g) in enumerate([(a, 0.75), (b, 0.6)]):
        f = [430, 470][i] * [1, 1.05, 0.95, 1.02][k]
        x = canvas(0.35)
        put(x, loud1(wood(f, 0.3, 0.045, 1.3, ("mk", k, i), 0.6)), 0, 0.8)
        put(x, loud1(ear("knock-wood", 0.008, None, 0.95 + 0.09 * i + 0.03 * k)), 0, 0.4)
        put(y, x, at, g)
    tune = [[("G5", 0.36, 0.8), ("C6", 0.50, 0.9)], [("E5", 0.32, 0.8), ("G5", 0.45, 0.75), ("C6", 0.59, 0.85)],
            [("D5", 0.40, 0.75), ("G5", 0.53, 0.85), ("A5", 0.70, 0.7)], [("A5", 0.35, 0.8), ("E5", 0.36, 0.45), ("D6", 0.51, 0.7)]][k]
    tune = [tune[0], tune[1]] + tune[2:]
    for i, (n, at, g) in enumerate(tune):
        put(y, loud1(cup(note(n), 1.6, ("mk", k, i), 1.15, 0.45)), at, g * 0.95)
        put(y, loud1(wood(690 + 40 * i, 0.12, 0.09, 0.8, ("mkt", k, i))), at, 0.10)
    return y


# ---------- earth and plants ----------


def sand(d, k, lo=420, hi=3000, thick=2600, shape=None, damp=0.5):
    """A blade or a hand going through damp sand: a hiss made of grains, and the mass behind it."""
    n = secs(d + 0.05)
    e = env(shape or [(0, 0.4), (d * 0.18, 1), (d * 0.55, 0.75), (d * 0.85, 0.3), (d, 0)], n)
    y = loud1(grains(n, thick * e, lo, hi, ("sand", k), 1.6, 0.7) * (0.3 + 0.7 * e))
    b = loud1(hiss(n, lo * 0.7, 1500, ("mass", k)) * e)
    return y * (1 - damp) + b * damp


@sound("scoop", 6, -25, "a hand or trowel through damp sand", ["earshot: step-powder", "mav: Thud-Heavy-Dirt.ogg (leonelmail, Freesound 504626)"], spread=0.04, top=5500, most=0.55, first=0.03, low=150)
def scoop(k):
    r = rng("scoop", k)
    d = [0.26, 0.31, 0.23, 0.29, 0.34, 0.25][k]
    y = canvas(0.55)
    put(y, sand(d, ("sc", k), 420 + 30 * (k % 3), 3000 + 150 * k), 0, 0.75)
    put(y, loud1(mav("Thud-Heavy-Dirt", [0.36, 0.52, 0.86, 1.08, 0.70, 0.44][k], [0.58, 0.74, 1.08, 1.32, 0.92, 0.66][k], r.uniform(1.1, 1.35))), 0.0, 0.32)
    x = filt(ear("step-powder", 0.25 + 0.03 * k, 0.6 + 0.03 * k, r.uniform(0.7, 0.85)), "low", 3200, 2)
    put(y, loud1(x * env([(0, 0.3), (0.08, 1), (d, 0)], len(x))), 0, 0.3)
    n = secs(0.18)  # what falls off the blade
    put(y, loud1(grains(n, 500 * env([(0, 0.2), (0.04, 1), (0.17, 0)], n), 800, 3600, ("off", k), 2, 0.9)), d * 0.85, 0.12)
    return y


@sound("dig", 4, -25, "two or three scoops, and the sand thrown aside", ["earshot: step-powder", "mav: Thud-Heavy-Dirt.ogg (leonelmail, Freesound 504626)"], gap=0.3, spread=0.03, top=5500, most=1.7, first=0.03, low=150)
def dig(k):
    r = rng("dig", k)
    y = canvas(1.75)
    for i, (at, g) in enumerate([[(0, 1), (0.47, 0.8), (0.98, 0.9)], [(0, 0.9), (0.62, 1)], [(0, 0.85), (0.43, 1), (0.9, 0.75)], [(0, 1), (0.56, 0.85)]][k]):
        put(y, scoop((k * 2 + i + 1) % 6), at, g * r.uniform(0.9, 1.05))
        d = r.uniform(0.2, 0.27); n = secs(d + 0.03)  # the throw lands a little way off
        put(y, loud1(grains(n, 1300 * env([(0, 0.5), (0.03, 1), (d, 0)], n), 520, 2600, ("throw", k, i), 1.6, 0.9)), at + r.uniform(0.30, 0.34), 0.20 * g)
    return y


@sound("plant", 6, -25, "a seedling pressed into soil", ["mav: Thud-Heavy-Dirt.ogg (leonelmail, Freesound 504626)", "earshot: step-leaves"], spread=0.03, top=5500, most=0.5, first=0.03, low=140)
def plant(k):
    r = rng("plant", k)
    y = canvas(0.5)
    a = [0.44, 0.86, 0.56, 1.10, 0.40, 0.92][k]
    put(y, loud1(mav("Thud-Heavy-Dirt", a, a + 0.24, r.uniform(1.0, 1.25))), 0, 0.5)
    put(y, loud1(strike([(210 + 12 * k, 0.8, 0.10), (345 + 15 * k, 1, 0.08), (560, 0.5, 0.05)], 0.15, 4)), 0.004, 0.45)
    put(y, sand(0.2 + 0.02 * k, ("pl", k), 380, 2300, 2000, [(0, 0.7), (0.02, 1), (0.08, 0.45), (0.2, 0)], 0.55), 0, 0.5)
    x = filt(ear("step-leaves", 0.12 + 0.07 * k, 0.4 + 0.07 * k, r.uniform(0.55, 0.7)), "low", 4200, 2)
    put(y, loud1(x * env([(0, 0.2), (0.06, 1), (0.3, 0)], len(x))), [0.05, 0.07, 0.04, 0.09, 0.06, 0.05][k], 0.20)
    put(y, sand(0.12, ("pl2", k), 420, 2200, 1500), [0.15, 0.13, 0.18, 0.16, 0.2, 0.14][k], 0.24)  # the second, lighter press
    return y


@sound("pat", 5, -25, "a palm on earth", ["earshot: land-dirt"], spread=0.04, top=4500, most=0.35, press=1.2, first=0.03, low=140)
def pat(k):
    r = rng("pat", k)
    y = canvas(0.35)
    f = [300, 338, 278, 362, 318][k]; d = [0.11, 0.15, 0.09, 0.13, 0.18][k]
    put(y, loud1(strike([(f, 0.7, 0.10), (f * r.uniform(1.5, 1.75), 1, 0.075), (f * 2.5, 0.55, 0.05), (f * 3.8, 0.25, 0.035)], 0.2, 3.0)), 0, 0.6)
    put(y, loud1(ear("land-dirt", 0.012, 0.22, r.uniform(1.3, 1.6))), 0, 0.4)
    put(y, sand(d, ("pat", k), 420, 2400, 2600, [(0, 0.9), (0.012, 1), (0.05, 0.35), (d, 0)]), 0, 0.55)
    return y


@sound("water", 5, -25, "a small can over leaves", ["mav: Mid-Rain-On-Canopy.ogg (soundrecorder7, Freesound 167034)", "earshot: drink-pour"], gap=0.12, spread=0.04, top=6000, soft=5, most=1.65, first=0.03, low=200)
def water(k):
    r = rng("water", k)
    d = [1.15, 1.25, 1.05, 1.2, 1.3][k]
    n = secs(d + 0.1); y = canvas(1.7)
    flow = env([(0, 0.45), (0.10, 1), (d * 0.6, 0.9), (d * 0.85, 0.4), (d, 0)], n)
    x = mav("Mid-Rain-On-Canopy", 2 + 2.6 * k, 2 + 2.6 * k + d + 0.1)[:n]
    put(y, loud1(filt(x, "low", 4500, 2) * flow[:len(x)]), 0, 0.55)
    x = tame(ear("drink-pour", 0.6 + 0.5 * k, 0.6 + 0.5 * k + 1.7, [0.9, 1.0, 1.08, 0.95, 1.12][k]), 1.5)
    m = min(len(x), n)
    put(y, loud1(filt(x[:m], "low", 2400, 3) * flow[:m]), 0, 0.42)
    # Drops on leaves: small soft taps, each leaf with its own dull note.
    leaf = np.geomspace(560, 2600, 8) * r.uniform(0.95, 1.05, 8)
    for i in range(int(46 * d)):
        at = d * r.beta(1.2, 1.35)
        f = r.choice(leaf) * r.uniform(0.97, 1.03)
        put(y, strike([(f, 1, 0.028), (f * 1.9, 0.35, 0.014)], 0.05, 0.9), at, 0.036 * r.lognormal(0, 0.55))
    # Bubbles where it gathers.
    for i in range(int(14 * d)):
        put(y, bubble(r.uniform(560, 1500), rise=0.12, grow=0.002), r.uniform(0.05, d), 0.034 * r.lognormal(0, 0.35))
    for i in range(3):  # the last drops
        at = d + [0.0, 0.08, 0.2][i] + r.uniform(0, 0.04); f = r.uniform(700, 1500)
        put(y, strike([(f, 1, 0.03), (f * 1.9, 0.35, 0.014)], 0.05, 0.9), at, [0.05, 0.036, 0.024][i])
        put(y, bubble(r.uniform(800, 1300), grow=0.002), at + 0.012, [0.022, 0.016, 0.010][i])
    return y


@sound("pick", 6, -25, "a stem snapping softly, then one tuned cup", ["earshot: twigs-snap"], spread=0.0, top=7500, soft=4, space=0.7, under=14, most=1.1)
def pick(k):
    r = rng("pick", k)
    y = canvas(1.2)
    # The snap: a few fibres, then the stem.
    for at, g, f in [(0.0, 0.30, 1150), (0.012 + 0.004 * k, 0.5, 860), (0.021 + 0.005 * k, 1.0, 640)]:
        put(y, strike([(f * r.uniform(0.9, 1.1), 1, 0.026), (f * 1.83, 0.6, 0.016), (f * 2.9, 0.35, 0.010)], 0.06, 0.5, rough=0.2, seed=(k, f)), at, g * 0.20)
    a = [0.015, 0.90, 0.015, 1.41, 0.90, 1.76][k]
    put(y, loud1(filt(ear("twigs-snap", a, a + 0.09, 0.55), "low", 3200, 2)), 0.010, 0.13)
    n = secs(0.12)
    put(y, loud1(hiss(n, 500, 2200, ("leaf", k)) * env([(0, 0.3), (0.03, 1), (0.11, 0)], n)), 0.03, 0.07)
    m = note(["G5", "A5", "C6", "E5", "D6", "C6"][k])
    put(y, loud1(cup(m, 1.1, ("pick", k), [0.8, 0.8, 0.8, 0.85, 0.75, 0.7][k], 0.45)), [0.085, 0.095, 0.08, 0.09, 0.1, 0.105][k], 0.62)
    return y


@sound("grow", 3, -21, "four tuned porcelain cups, C E G C, each touched with soft wood", [], gap=0.4, spread=0.0, top=8000, soft=3, space=0.9, under=13, most=2.4, tail=-60)
def grow(k):
    y = canvas(2.4)
    at = [[0, 0.115, 0.225, 0.36], [0, 0.10, 0.245, 0.375], [0, 0.135, 0.25, 0.42]][k]
    g = [[0.76, 0.72, 0.78, 0.76], [0.82, 0.68, 0.8, 0.7], [0.72, 0.8, 0.7, 0.74]][k]
    for i, n in enumerate(["C5", "E5", "G5", "C6"]):
        put(y, loud1(cup(note(n), 1.8, ("grow", k, i), [1.0, 1.0, 1.05, 1.45][i], [0.6, 0.55, 0.5, 0.45][i])), at[i], g[i])
        put(y, loud1(wood([520, 590, 660, 740][i] * (1 + 0.03 * k), 0.12, 0.08, 1.0, ("gw", k, i))), at[i], 0.16)
    return y


# ---------- wood, clay and thread at the bench ----------


@sound("saw", 4, -24, "a small saw, out and back", ["earshot: saw-wood"], gap=0.2, spread=0.04, top=5500, soft=5, most=0.85, first=0.03)
def saw(k):
    r = rng("saw", k)
    y = canvas(0.95)
    t = 0.0
    m = [(f * r.uniform(0.96, 1.04), a, 0.022) for f, a in [(410, 0.8), (680, 1), (1050, 0.8), (1700, 0.5), (2600, 0.25)]]
    for i, (d, g, a, b) in enumerate([[(0.30, 1, 0.37, 0.62), (0.34, 0.6, 1.72, 1.95)], [(0.34, 1, 1.02, 1.27), (0.30, 0.6, 0.08, 0.3)], [(0.27, 0.9, 2.0, 2.22), (0.36, 0.7, 0.72, 0.95)], [(0.32, 1, 0.40, 0.62), (0.28, 0.65, 2.3, 2.5)]][k]):
        n = secs(d)
        rate = env([(0, 90), (d * 0.45, 190 - 40 * i), (d, 80)], n)
        e = env([(0, 0.4), (d * 0.3, 0.9), (d * 0.65, 1), (d, 0)], n)
        put(y, loud1(through(slips(n, rate, ("saw", k, i), 0.12, 0.45), m) * e), t, 0.45 * g)
        x = ear("saw-wood", a, b, (b - a) / d)[:n]
        put(y, loud1(x * e[:len(x)]), t, 0.6 * g)
        t += d + r.uniform(0.02, 0.05)
    return y


@sound("carve", 4, -27, "a knife lifting a curl of wood", [], spread=0.04, top=5500, soft=5, most=0.5, first=0.03)
def carve(k):
    r = rng("carve", k)
    d = [0.24, 0.3, 0.2, 0.27][k]; n = secs(d); y = canvas(0.5)
    e = env([(0, 0.4), (d * 0.3, 0.8), (d * 0.8, 1), (d, 0.1)], n)
    m = [(f * r.uniform(0.95, 1.05), a, 0.014) for f, a in [(620, 0.8), (980, 1), (1500, 0.8), (2300, 0.5)]]
    put(y, loud1(through(slips(n, env([(0, 130), (d, 260 + 20 * k)], n), ("carve", k), 0.35, 0.7), m) * e), 0, 0.5)
    put(y, loud1(hiss(n, 800, 5000, ("carve", k)) * e), 0, 0.4)
    put(y, loud1(wood(760 + 40 * k, 0.12, 0.09, 1.4, ("curl", k))), d * 0.96, 0.17)
    return y


@sound("sand_wood", 4, -29, "sandpaper, there and back", [], gap=0.2, spread=0.04, top=5500, soft=5, most=0.75, first=0.04)
def sand_wood(k):
    r = rng("sandw", k); y = canvas(0.8); t = 0.0
    for i, d in enumerate([(0.27, 0.31), (0.31, 0.26), (0.24, 0.29), (0.29, 0.34)][k]):
        n = secs(d)
        e = env([(0, 0.15), (d * 0.35, 1), (d * 0.7, 0.8), (d, 0)], n)
        x = grains(n, 5200 * e, 700, 4000 - 500 * i, ("sw", k, i), 1.8, 0.5, 14, 0.2) * (0.4 + 0.6 * e)
        z = filt(noise(n, 40 + 2 * k + i, "pink"), "band", (380, 900)) * e
        put(y, loud1(x) * 0.75 + loud1(z) * 0.25, t, [1, 0.72][i])
        t += d + 0.015
    return y


@sound("brush", 5, -29, "a soft brush of glaze across clay", [], spread=0.05, top=5000, soft=5, most=0.5, first=0.04)
def brush(k):
    d = [0.30, 0.36, 0.26, 0.33, 0.4][k]; n = secs(d); y = canvas(0.5); r = rng("brush", k)
    e = env([(0, 0.4), (d * 0.2, 1), (d * 0.6, 0.7), (d, 0)], n)
    x = noise(n, 70 + k, "pink")
    put(y, loud1(kit.sweep_low(filt(x, "high", 420, 2), env([(0, 1500), (d * 0.3, 2900), (d, 1300)], n)) * e), 0, 0.62)
    put(y, loud1(grains(n, 900 * e, 800, 3000, ("br", k), 2, 0.5) * e), 0, 0.34)
    for i in range(5):
        put(y, bubble(r.uniform(700, 1700), grow=0.0015), r.uniform(0.02, d * 0.9), 0.018 * r.lognormal(0, 0.4))
    return y


@sound("weave", 5, -28, "a reed drawn over and under", ["earshot: step-leaves"], spread=0.04, top=5500, soft=5, most=0.6, first=0.03)
def weave(k):
    r = rng("weave", k); d = [0.36, 0.42, 0.32, 0.39, 0.46][k]; n = secs(d); y = canvas(0.6)
    e = env([(0, 0.5), (d * 0.25, 1), (d * 0.6, 0.55), (d * 0.8, 0.8), (d, 0)], n)
    m = [(f * r.uniform(0.93, 1.07), a, 0.011) for f, a in [(560, 0.7), (870, 1), (1320, 0.8), (2050, 0.45)]]
    put(y, loud1(through(slips(n, env([(0, 60), (d * 0.5, 150), (d, 75)], n), ("weave", k), 0.45, 0.5), m) * e), 0, 0.42)
    x = filt(ear("step-leaves", 0.1 + 0.06 * k, 0.45 + 0.06 * k, 0.6), "low", 2000, 3)[:n]
    put(y, loud1(x * e[:len(x)]), 0, 0.46)
    for i, at in enumerate([d * 0.42, d * 0.88]):  # it slips past an upright
        put(y, loud1(strike([(930 + 120 * i + 40 * k, 1, 0.03), (1750 + 100 * k, 0.5, 0.02)], 0.06, 0.9)), at, [0.12, 0.14][i])
    return y


@sound("stitch", 4, -29, "a needle through cloth, and the thread after it", [], spread=0.05, top=5500, soft=5, most=0.5, first=0.03)
def stitch(k):
    r = rng("stitch", k); y = canvas(0.55); d = [0.27, 0.33, 0.24, 0.3][k]; n = secs(d)
    put(y, loud1(strike([(520 + 40 * k, 1, 0.022), (980, 0.6, 0.015), (1700, 0.25, 0.01)], 0.05, 1.8)), 0, 0.22)
    x = noise(n, 130 + k, "pink")
    e = env([(0, 0.05), (d * 0.25, 0.8), (d * 0.75, 1), (d, 0)], n)
    rub = 0.75 + 0.25 * signal.sawtooth(2 * np.pi * np.cumsum(env([(0, 45), (d, 95 + 10 * k)], n)) / SR, 0.3)
    put(y, loud1(kit.sweep_low(filt(x, "high", 480, 2), env([(0, 1500), (d, 3000)], n)) * e * rub), 0.055, 0.6)
    put(y, loud1(hiss(secs(0.08), 300, 1200, ("st", k)) * env([(0, 0.5), (0.01, 1), (0.08, 0)], secs(0.08))), 0.05 + d, 0.2)
    return y


# ---------- washing ----------


@sound("peg", 4, -28, "a wooden washing peg let go on the line", ["vsco: Woodblock wood_click_pp_rr1.wav, wood_click_pp_rr2.wav, wood_click_pp_rr3.wav (VSCO 2 CE)"], spread=0.03, top=6500, soft=5, most=0.3)
def peg(k):
    y = canvas(0.3)
    f = [700, 760, 660, 725][k]
    put(y, loud1(strike([(f * 1.3, 1, 0.022), (f * 2.4, 0.4, 0.013)], 0.05, 0.8)), 0, 0.25)
    at = [0.052, 0.066, 0.045, 0.075][k]
    put(y, loud1(wood(f, 0.2, 0.045, 0.7, ("peg", k), 0.6, 6)), at, 0.75)
    put(y, loud1(block("wood_click_pp_rr%d" % (k % 3 + 1), 0.62 + 0.03 * k) * np.exp(-np.arange(len(block("wood_click_pp_rr%d" % (k % 3 + 1), 0.62 + 0.03 * k))) / secs(0.02))), at, 0.2)
    put(y, loud1(wood(f * 1.1, 0.1, 0.08, 0.8, ("peg2", k))), at + 0.019, 0.18)
    return y


@sound("flap", 5, -29, "washing in the wind: one or two slow flaps", ["earshot: cloth-flag"], gap=0.2, spread=0.05, top=4000, soft=4, most=0.95, first=0.04)
def flap(k):
    r = rng("flap", k); y = canvas(1.0)
    beats = [[(0.06, 1), (0.34, 0.6)], [(0.09, 0.8), (0.30, 1), (0.56, 0.4)], [(0.07, 1)], [(0.05, 0.6), (0.27, 1)], [(0.08, 0.9), (0.42, 0.75)]][k]
    for i, (at, g) in enumerate(beats):
        d = r.uniform(0.20, 0.3); n = secs(d + 0.06)
        e = env([(0, 0.1), (0.055, 1), (0.10, 0.45), (d, 0)], n)
        x = kit.sweep_low(filt(noise(n, 200 + 7 * k + i, "pink"), "high", 220, 2), env([(0, 700), (0.055, 2100), (d, 600)], n)) * e
        put(y, loud1(x), at - 0.045, 0.6 * g)
        a = [0.18, 0.32, 0.42, 0.18, 0.33][(k + i) % 5]
        put(y, loud1(tame(filt(ear("cloth-flag", a, a + 0.14, r.uniform(0.75, 0.95)), "low", 2600, 2))), at - 0.01, 0.42 * g)
    n = secs(beats[-1][0] + 0.35)
    put(y, loud1(hiss(n, 280, 1100, ("wind", k)) * env([(0, 0.3), (0.08, 1), (n / SR - 0.25, 0.7), (n / SR, 0)], n)), 0, 0.16)
    return y


# ---------- kitchen ----------


@sound("chop", 6, -24, "a knife through something crisp onto a board", ["earshot: knife-chop", "earshot: knock-hollow"], spread=0.04, top=6000, soft=5, most=0.32, press=1.6)
def chop(k):
    r = rng("chop", k); y = canvas(0.35)
    f = [375, 402, 352, 420, 390, 365][k]
    n = secs(0.04)
    put(y, loud1(grains(n, 2500, 900, 4500, ("crisp", k), 1.5, 0.8) * env([(0, 0.5), (0.012, 1), (0.035, 0.1)], n)), 0, 0.22)
    at = 0.014 + 0.003 * (k % 3)
    put(y, loud1(wood(f, 0.27, 0.032, 1.9, ("chop", k), 0.5)), at, 0.75)
    put(y, loud1(ear("knock-hollow", 0, None, 1.15 + 0.04 * k)), at, 0.4)
    x = ear("knife-chop", 0.047, 0.2, r.uniform(0.75, 0.95))
    put(y, loud1(x * np.exp(-np.arange(len(x)) / secs(0.022))), at, 0.36)
    return y


@sound("stir", 4, -27, "a wooden spoon going round in a pot", ["earshot: spoon-stir"], gap=0.4, spread=0.04, top=5000, soft=5, most=1.15, first=0.03, low=160)
def stir(k):
    r = rng("stir", k); d = [0.95, 1.05, 0.85, 1.0][k]; n = secs(d + 0.1); y = canvas(1.2)
    turn = env([(0, 0.35), (0.12, 1), (d * 0.45, 0.45), (d * 0.68, 0.9), (d, 0)], n)
    x = noise(n, 300 + k, "pink")
    put(y, loud1(kit.sweep_low(filt(x, "high", 300, 2), 700 + 900 * turn) * turn), 0, 0.42)
    for i in range(26):
        at = r.uniform(0, d * 0.9)
        put(y, bubble(r.uniform(330, 900), rise=0.08, grow=0.003), at, 0.055 * np.interp(at, np.arange(n) / SR, turn) * r.lognormal(0, 0.4))
    pf = float(hz(note(["G4", "A4", "E4", "G4"][k])))
    for at, g in [[(0.0, 0.5), (0.31, 1), (0.66, 0.6)], [(0.0, 0.6), (0.42, 1), (0.83, 0.5)], [(0.0, 0.8), (0.36, 0.7)], [(0.0, 0.4), (0.27, 1), (0.55, 0.5), (0.8, 0.6)]][k]:
        put(y, loud1(pot(pf, 0.3, 0.12, 1.8, ("stir", k, at), 0.6)), at, 0.32 * g)
        put(y, loud1(wood(560 * r.uniform(0.95, 1.05), 0.15, 0.09, 1.3, ("sp", k, at))), at, 0.26 * g)
    x = filt(ear("spoon-stir", [0.45, 0.72, 1.33, 1.05][k], [0.85, 1.2, 1.75, 1.5][k], 0.6), "low", 2400, 2)
    put(y, loud1(x), 0.12, 0.16)
    return y


@sound("kettle", 3, -29, "a kettle nearly boiling: a murmur, and the lid stirring", ["earshot: kettle-boil"], gap=2.0, spread=0.02, top=4500, soft=5, most=3.4, first=0.03, low=170)
def kettle(k):
    r = rng("kettle", k); d = [2.9, 3.2, 2.6][k]; n = secs(d); y = canvas(3.4)
    e = env([(0, 0.25), (0.5, 0.7), (d * 0.6, 1), (d - 0.05, 0)], n)
    x = ear("kettle-boil", 0.5 + 0.9 * k, 0.5 + 0.9 * k + d * 0.9, 0.9)[:n]
    put(y, loud1(x * e[:len(x)]), 0, 0.55)
    # Steam bubbles that burst before they reach the top.
    for i in range(int(58 * d)):
        at = d * r.beta(1.5, 1.3)
        put(y, bubble(r.uniform(330, 950), rise=0.05, grow=0.004), at, 0.03 * r.lognormal(0, 0.4) * np.interp(at, np.arange(n) / SR, e))
    f = float(hz(note("A5")))
    at = d * 0.45
    while at < d - 0.4:  # the lid, lifted a hair
        put(y, strike([(f, 1, 0.09), (f * 1.62, 0.5, 0.05), (f * 2.4, 0.3, 0.03)], 0.12, 1.0), at, 0.035 * r.uniform(0.4, 1))
        at += r.choice([0.07, 0.09, 0.3, 0.42])
    return y


@sound("bowl", 4, -25, "a bowl set down, its spoon settling", ["earshot: cup-set", "earshot: plate-set", "earshot: knock-hollow"], spread=0.015, top=7000, soft=5, most=0.85)
def bowl(k):
    y = canvas(0.9)
    f = float(hz(note(["C5", "D5", "A4", "E5"][k])))
    put(y, loud1(pot(f, 0.7, 0.42, 0.8, ("bowl", k), 0.8)), 0, 0.6)
    put(y, loud1(ear("knock-hollow", 0, None, 0.9 + 0.06 * k)), 0, 0.42)
    put(y, loud1(plate(k, 0.55 + 0.05 * k)), 0, 0.26)
    put(y, loud1(china(0.5 + 0.03 * k)), 0, 0.08)
    s = [0.12, 0.15, 0.10, 0.135][k]
    for i, (at, g) in enumerate([(s, 0.30), (s + 0.055 + 0.01 * k, 0.17), (s + 0.095 + 0.013 * k, 0.09)]):  # spoon against the rim
        put(y, loud1(pot(f * 2.0, 0.35, 0.22, 0.7, ("spoon", k, i), 0.7)), at, g * 0.55)
        put(y, loud1(wood(980 + 50 * i, 0.08, 0.09, 0.8, ("spw", k, i))), at, g * 0.25)
    return y


@sound("cup", 5, -25, "a cup set on its saucer", ["earshot: cup-set", "earshot: plate-set"], spread=0.012, top=7500, soft=5, most=0.75)
def cup_on_saucer(k):
    r = rng("cos", k); y = canvas(0.8)
    f = float(hz(note(["C6", "A5", "D6", "G5", "E6"][k])))
    s = float(hz(note(["G5", "E5", "A5", "D5", "G5"][k])))
    at = 0.0
    for i, g in enumerate([0.55, 0.9, 0.35, 0.16]):
        put(y, loud1(pot(f, 0.5, 0.26 if i == 1 else 0.14, 0.5, ("cup", k, i), 0.8)), at, 0.5 * g)
        put(y, loud1(pot(s, 0.5, 0.24, 0.6, ("sau", k, i), 0.8)), at, 0.45 * g)
        if i < 2:
            put(y, loud1(plate(k + i, [0.85, 0.75, 0.9, 0.7, 0.8][k])), at, 0.26 * g)
            put(y, loud1(china([0.7, 0.62, 0.75, 0.58, 0.72][k])), at, 0.16 * g)
        at += [0.062, 0.050, 0.034][min(i, 2)] * r.uniform(0.8, 1.25)
    put(y, loud1(wood(420, 0.15, 0.09, 1.6, ("cupw", k))), 0.06, 0.2)
    return y


@sound("pour", 4, -25, "tea poured into a cup, the note climbing as it fills", ["earshot: drink-pour"], gap=0.5, spread=0.03, top=6000, soft=5, most=1.75, first=0.03, low=200)
def pour(k):
    r = rng("pour", k); d = [1.3, 1.45, 1.15, 1.4][k]; n = secs(d + 0.05); y = canvas(1.8)
    flow = env([(0, 0.4), (0.08, 0.9), (d * 0.8, 1), (d, 0)], n)
    w = ear("drink-pour", 0.55 + 0.55 * k, 0.55 + 0.55 * k + d + 0.05)[:n]
    src = loud1(tame(np.pad(w, (0, n - len(w))), 1.5)) + 0.4 * loud1(hiss(n, 350, 3000, ("pour", k)))
    # The air left in the cup rings like a short pipe, shut below: the fuller, the higher.
    deep = curve([(0, 0.105), (d, 0.036 - 0.003 * k)], n)
    f = 343.0 / (4 * (deep + 0.02))
    z = _gliding(src, f, 6.0) + 0.3 * _gliding(src, f * 2.9, 5.0)
    put(y, loud1(z * flow), 0, 0.72)
    put(y, loud1(filt(src, "low", 4000, 2) * flow), 0, 0.34)
    for i in range(int(34 * d)):
        at = r.uniform(0.03, d)
        put(y, bubble(np.interp(at, [0, d], [560, 1150]) * r.uniform(0.75, 1.4), rise=0.1, grow=0.002), at, 0.030 * r.lognormal(0, 0.35))
    for i in range(3):
        put(y, bubble(1250 * r.uniform(0.9, 1.15), rise=0.14, grow=0.0015), d + 0.03 + 0.10 * i + r.uniform(0, 0.03), [0.040, 0.026, 0.015][i])
    return y


def _gliding(x, f, q):
    """A resonance whose note moves: one per sample."""
    g = np.tan(np.pi * np.clip(f, 40, 15000) / SR)
    y = np.empty_like(x); a = b = 0.0; k = 1.0 / q
    for i in range(len(x)):
        h = 1.0 / (1.0 + g[i] * (g[i] + k))
        v = h * (a + g[i] * (x[i] - b)); u = b + g[i] * v
        a = 2 * v - a; b = 2 * u - b
        y[i] = v * k
    return y


@sound("sip", 4, -30, "a careful sip of something hot", [], gap=0.3, spread=0.04, top=4500, soft=5, most=0.45, first=0.04, low=250)
def sip(k):
    r = rng("sip", k); d = [0.26, 0.31, 0.23, 0.29][k]; n = secs(d); y = canvas(0.5)
    e = env([(0, 0.25), (d * 0.35, 0.8), (d * 0.75, 1), (d, 0)], n)
    x = noise(n, 500 + k, "pink")
    x = _gliding(x, env([(0, 750), (d, 1350 + 60 * k)], n), 2.2) + 0.15 * filt(x, "band", (1600, 2600))
    flutter = 0.6 + 0.4 * np.clip(filt(rng("fl", k).standard_normal(n), "low", 38, 2) * 25, -1, 1)
    put(y, loud1(x * e * flutter), 0, 0.6)
    for i in range(12):
        put(y, bubble(r.uniform(700, 1500), rise=0.1, grow=0.002), r.uniform(0, d * 0.8), 0.018 * r.lognormal(0, 0.4))
    put(y, strike([(420 + 30 * k, 1, 0.03), (900, 0.4, 0.02)], 0.06, 2.0), d + 0.03, 0.05)
    return y


@sound("munch", 5, -29, "one soft bite", ["earshot: apple-bite"], gap=0.12, spread=0.05, top=3800, soft=5, most=0.32, first=0.03, low=180)
def munch(k):
    r = rng("munch", k); y = canvas(0.35); d = [0.13, 0.16, 0.115, 0.145, 0.17][k]; n = secs(d + 0.03)
    e = env([(0, 0.5), (0.02, 1), (0.06, 0.4), (d * 0.7, 0.55), (d, 0)], n)
    put(y, loud1(grains(n, 750 * e, 420, 1900, ("mu", k), 2.2, 0.5) * e), 0, 0.5)
    a, b = [(0.10, 0.18), (0.23, 0.33), (0.05, 0.14), (0.27, 0.36), (0.12, 0.24)][k]
    put(y, loud1(filt(ear("apple-bite", a, b, 0.6), "low", 2300, 2)), 0, 0.42)
    put(y, loud1(strike([(310 + 20 * k, 1, 0.05), (520, 0.7, 0.04), (850, 0.3, 0.025)], 0.1, 3)), 0, 0.42)
    return y


@sound("lid", 4, -26, "a clay lid put on its pot", ["earshot: plate-set", "earshot: knock-hollow"], spread=0.02, top=7000, soft=5, most=0.7)
def lid(k):
    y = canvas(0.75); f = float(hz(note(["E5", "D5", "G5", "C5"][k])))
    at = 0.0
    for i, g in enumerate([0.55, 1.0, 0.3]):
        put(y, loud1(pot(f, 0.5, [0.16, 0.24, 0.15][i], 0.7, ("lid", k, i), 0.8)), at, 0.55 * g)
        put(y, loud1(pot(f * 0.667, 0.4, 0.18, 1.6, ("lidp", k, i), 0.4)), at, 0.3 * g)
        put(y, loud1(plate(k + i, [0.62, 0.56, 0.68, 0.52][k])), at, 0.22 * g)
        at += [[0.075, 0.09, 0.06, 0.082][k], 0.045 + 0.006 * k][min(i, 1)]
    n = secs(0.08)  # clay sliding on clay as it finds its seat
    put(y, loud1(hiss(n, 700, 2600, ("lid", k)) * env([(0, 0.3), (0.03, 1), (0.075, 0)], n)), 0.02, 0.12)
    put(y, loud1(ear("knock-hollow", 0, None, 1.1)), [0.075, 0.09, 0.06, 0.082][k], 0.22)
    return y


CORK = 689.0  # the note in the recorded cork


@sound("jar", 4, -26, "a cork eased out of a jar", ["earshot: cork-bottle"], gap=0.2, spread=0.03, top=5500, soft=5, most=0.6, first=0.03)
def jar(k):
    r = rng("jar", k); y = canvas(0.65); d = [0.17, 0.21, 0.14, 0.19][k]; n = secs(d)
    m = [(f * r.uniform(0.94, 1.06), a, 0.013) for f, a in [(640, 1), (1010, 0.9), (1650, 0.5)]]
    e = env([(0, 0.8), (d * 0.5, 0.8), (d, 1)], n)
    put(y, loud1(through(slips(n, env([(0, 95), (d, 230 + 15 * k)], n), ("jar", k), 0.25, 0.5), m) * e), 0, 0.30)
    put(y, loud1(hiss(n, 500, 3000, ("jar", k)) * e), 0, 0.16)
    # The jar breathes in: its own low round note, gone at once.
    f = [392.0, 440.0, 329.6, 523.3][k]
    n2 = secs(0.16); t = np.arange(n2) / SR
    pop = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.15 * np.exp(-t / 0.006))) / SR) * np.exp(-t / 0.022) * (1 - np.exp(-t / 0.0012))
    put(y, loud1(fade(pop, 0.0005, 0.03)), d + 0.004, 0.75)
    x = ear("cork-bottle", 0.0, 0.3, f * 2 / CORK)
    put(y, loud1(filt(x, "low", 2500, 2) * np.exp(-np.arange(len(x)) / secs(0.03))), d + 0.003, 0.36)
    put(y, loud1(pot(f * 2, 0.4, 0.2, 1.2, ("jar", k), 0.4)), d + 0.006, 0.18)
    return y


# ---------- the hut ----------


@sound("door", 3, -25, "the hut door: the latch, a short complaint, and home", ["mav: Door-Wood-Open-Close.ogg (amholma, Freesound 344360)", "earshot: door-creak", "earshot: knock-hollow"], gap=0.4, spread=0.03, top=4300, soft=5, most=1.0, low=150)
def door(k):
    y = canvas(1.05); r = rng("door", k)
    a = [(1.05, 1.32), (4.44, 4.70), (1.05, 1.32)][k]
    b = [(4.90, 5.35), (1.88, 2.25), (4.44, 4.80)][k]
    put(y, loud1(filt(mav("Door-Wood-Open-Close", a[0], a[1], [0.9, 1.0, 1.05][k]), "low", 3000, 2)), 0, 0.36)
    put(y, loud1(wood(640 + 40 * k, 0.12, 0.07, 1.0, ("latch", k))), 0.004, 0.22)
    d = [0.24, 0.3, 0.2][k]; n = secs(d)
    x = ear("door-creak", [0.42, 0.75, 0.3][k], [0.42, 0.75, 0.3][k] + d, 1.0)
    put(y, loud1(filt(x, "low", 2200, 2) * env([(0, 0), (d * 0.4, 1), (d, 0)], len(x))), 0.12, 0.2)
    at = [0.40, 0.46, 0.34][k]
    put(y, loud1(mav("Door-Wood-Open-Close", b[0], b[1], [0.95, 0.9, 1.0][k])), at, 0.45)
    put(y, loud1(wood([262, 285, 245][k], 0.35, 0.055, 2.0, ("door", k), 0.4)), at + 0.004, 0.46)
    put(y, loud1(ear("knock-hollow", 0, None, [0.85, 0.9, 0.8][k])), at + 0.004, 0.55)
    return y


def creaking(d, seed, r0, r1, body=420):
    """Old wood turning on wood: jerks that come faster and slower, heard through the board."""
    r = rng("creak", seed); n = secs(d)
    mid = r.uniform(0.35, 0.6)
    rate = env([(0, r0), (d * mid, r1), (d, r0 * r.uniform(0.8, 1.1))], n)
    m = [(f * body / 420 * r.uniform(0.95, 1.05), a, t) for f, a, t in [(420, 1, 0.035), (655, 0.9, 0.03), (990, 0.7, 0.022), (1480, 0.35, 0.015), (2200, 0.12, 0.01)]]
    e = env([(0, 0.25), (d * 0.2, 0.8), (d * mid, 1), (d * 0.85, 0.5), (d, 0)], n)
    return loud1(through(slips(n, rate, seed, 0.10, 0.35), m) * e) + 0.3 * loud1(hiss(n, 400, 2600, ("rub", seed)) * e)


@sound("creak", 5, -29, "a hammock rope on its post, or old wood", ["earshot: swing-creak", "earshot: door-creak"], gap=0.5, spread=0.05, top=3800, soft=5, most=0.95, first=0.04, low=180)
def creak(k):
    r = rng("creaky", k); y = canvas(1.0)
    d = [0.55, 0.7, 0.42, 0.62, 0.5][k]
    put(y, loud1(creaking(d, ("creak", k), [78, 64, 90, 70, 84][k], [150, 118, 175, 160, 135][k], [420, 370, 460, 395, 440][k])), 0, 0.36 if k < 3 else 0.14)
    if k < 3:
        a = [0.06, 1.4, 2.68][k]
        x = ear("swing-creak", a, a + 0.42, [0.72, 0.65, 0.75][k])
    else:
        x = ear("door-creak", [0.3, 0.72][k - 3], [0.86, 1.24][k - 3], [0.9, 1.05][k - 3])
    x = x[:secs(d + 0.15)]
    put(y, loud1(filt(x, "low", 1900, 2) * env([(0, 0.6), (0.08, 1), (len(x) / SR, 0)], len(x))), 0.0, 0.5)
    if k in (1, 3):
        put(y, loud1(creaking(0.2, ("back", k), 110, 72, 400)), d + 0.02, 0.2)
    return y


@sound("drawer", 4, -26, "a wooden drawer", ["earshot: drawer-wood", "earshot: close-drawer", "earshot: knock-hollow"], gap=0.3, spread=0.04, top=4500, soft=4, most=0.75, first=0.04, low=150)
def drawer(k):
    y = canvas(0.8); r = rng("drawer", k); d = [0.36, 0.42, 0.30, 0.39][k]; n = secs(d)
    e = env([(0, 0.6), (d * 0.3, 1), (d * 0.75, 0.75), (d, 0.35)], n)
    x = ear("drawer-wood", 0.2 + 0.03 * k, 0.7, 0.5 / d)[:n] if k % 2 == 0 else ear("close-drawer", 0.09, 0.46, 0.37 / d)[:n]
    put(y, loud1(x * e[:len(x)]), 0, 0.5)
    m = [(f * r.uniform(0.95, 1.05), a, 0.02) for f, a in [(330, 1), (520, 0.9), (860, 0.5), (1400, 0.2)]]
    put(y, loud1(through(slips(n, env([(0, 40), (d * 0.5, 88), (d, 55)], n), ("dr", k), 0.4, 0.6), m) * e), 0, 0.26)
    put(y, loud1(wood([318, 340, 300, 330][k], 0.28, 0.06, 1.6, ("dr", k), 0.5)), d, 0.62)
    put(y, loud1(ear("knock-hollow", 0, None, 0.85 + 0.05 * k)), d, 0.4)
    return y


def lamp(k, on):
    y = canvas(0.7); r = rng("lamp", k, on)
    f = [820, 880, 780][k] * (1.0 if on else 0.84)
    put(y, loud1(strike([(f, 1, 0.03), (f * 1.62, 0.7, 0.02), (f * 2.7, 0.3, 0.012)], 0.06, 0.8)), 0, 0.32)
    put(y, loud1(strike([(f * 0.72, 1, 0.045), (f * 1.3, 0.6, 0.03), (f * 2.2, 0.25, 0.015)], 0.08, 1.1)), 0.038 + 0.006 * k, 0.6)
    put(y, loud1(ear("switch-lamp", 0.045, 0.12, 0.6)), 0.0, 0.12)
    n = secs(0.36 if on else 0.24)
    x = noise(n, 610 + k + 10 * on, "pink")
    if on:  # the flame takes
        e, c = env([(0, 0), (0.06, 1), (0.16, 0.5), (0.35, 0)], n), env([(0, 500), (0.07, 1700), (0.35, 700)], n)
    else:  # a breath, and it is dark
        e, c = env([(0, 0.6), (0.02, 1), (0.09, 0.5), (0.23, 0)], n), env([(0, 1500), (0.23, 420)], n)
    put(y, loud1(kit.sweep_low(filt(x, "high", 280, 2), c) * e), 0.055, 0.34)
    g = float(hz(note(["G5", "A5", "E5"][k] if on else ["D5", "E5", "C5"][k])))
    put(y, loud1(pot(g, 0.55, 0.30, 1.4, ("glass", k, on), 0.35)), 0.06, 0.26)
    return y


@sound("lamp_on", 3, -27, "a lantern: its catch, and the flame taking", ["earshot: switch-lamp"], gap=0.1, spread=0.015, top=5500, soft=5, most=0.65)
def lamp_on(k):
    return lamp(k, True)


@sound("lamp_off", 3, -28, "a lantern put out: its catch, and a breath", ["earshot: switch-lamp"], gap=0.1, spread=0.015, top=5000, soft=5, most=0.55)
def lamp_off(k):
    return lamp(k, False)


@sound("match", 3, -27, "a match struck, flaring and settling", ["earshot: match-light"], gap=0.3, spread=0.04, top=5000, soft=6, most=1.1, first=0.03, low=200)
def match(k):
    y = canvas(1.15); r = rng("match", k); d = [0.14, 0.17, 0.12][k]; n = secs(d)
    put(y, loud1(grains(n, 6000, 800, 3600, ("ma", k), 1.4, 0.7, 14, 0.2) * env([(0, 0.3), (d * 0.6, 1), (d, 0.4)], n)), 0, 0.4)
    m = secs(0.85)
    c = env([(0, 900), (0.07, 2900), (0.3, 1600), (0.8, 650)], m)
    e = env([(0, 0), (0.05, 1), (0.16, 0.6), (0.45, 0.22), (0.83, 0)], m)
    put(y, loud1(kit.sweep_low(filt(noise(m, 640 + k, "pink"), "high", 300, 2), c) * e * (0.75 + 0.25 * np.clip(filt(r.standard_normal(m), "low", 14, 2) * 40, -1, 1))), d - 0.03, 0.62)
    x = ear("match-light", 0.02, 0.8, 0.95 + 0.06 * k)
    put(y, loud1(filt(x, "low", 2800, 2) * np.exp(-np.arange(len(x)) / secs(0.18))), d - 0.02, 0.32)
    x = ear("match-light", 0.028, 0.1, 0.55 + 0.05 * k)  # the head catching
    put(y, loud1(filt(x, "low", 3000, 2)), d * 0.6, 0.3)
    for i in range(3):
        put(y, strike([(r.uniform(700, 1500), 1, 0.012), (r.uniform(1700, 2500), 0.4, 0.008)], 0.03, 0.4), d + r.uniform(0.15, 0.55), 0.03)
    return y


@sound("chimes", 5, -27, "shells touching in the wind", [], gap=1.5, spread=0.0, top=7500, soft=4, space=0.9, under=14, most=4.0, tail=-58, low=250)
def chimes(k):
    r = rng("chimes", k, 3)
    d = [2.6, 3.0, 2.3, 3.4, 2.8][k]
    y = canvas(d + 1.0)
    # Each string holds one shell with its own note. Shells are dry: a note, a rough edge, and silence.
    strings = [note(n) for n in ["C6", "D6", "E6", "G6", "A6", "C7", "G5", "A5"]]
    gusts = [[(0.0, 1), (0.95, 0.4), (1.75, 0.6)], [(0.0, 0.7), (0.9, 1), (2.1, 0.5)], [(0.0, 1), (0.8, 0.5), (1.6, 0.35)], [(0.0, 0.6), (1.2, 1), (2.5, 0.55)], [(0.0, 0.9), (0.8, 0.35), (1.6, 0.8)]][k]
    for at, g in gusts:
        n = r.integers(4, 8)
        start = r.integers(0, 5)
        t = at
        for i in range(n):
            s = strings[(start + r.choice([0, 1, 2, 3])) % len(strings)] if i else strings[[2, 3, 0, 6, 4][k]]
            loud = g * r.uniform(0.35, 1.0) * (0.85 ** i) if i else g * 0.8
            shell(y, s, t, loud, ("sh", k, at, i), r)
            t += r.choice([0.045, 0.07, 0.11, 0.17, 0.26]) * r.uniform(0.85, 1.2)
            if t > d:
                break
    return y


def shell(y, m, at, g, seed, r):
    f = float(hz(m))
    q = rng("shell", m)  # the same shell always sounds the same
    d = 0.17 * (1046 / f) ** 0.5
    x = strike([(f, 1, d), (f * 1.47 * q.uniform(0.98, 1.02), 0.3, d * 0.35), (f * 2.42 * q.uniform(0.98, 1.02), 0.26, d * 0.3), (f * 3.9 * q.uniform(0.97, 1.03), 0.16, d * 0.14), (f * 0.5, 0.18, 0.05)], 0.5, 0.4, seed)
    put(y, x, at, 0.12 * g)
    tick = grains(secs(0.02), 1800, 900, 3200, seed, 1.5, 0.5) * np.exp(-np.arange(secs(0.02)) / secs(0.004))
    put(y, one(fade(tick, 0.0008, 0.005)), at, 0.05 * g)
    if r.random() < 0.35:  # it often touches twice
        put(y, x, at + r.uniform(0.028, 0.05), 0.045 * g)


@sound("basket", 4, -27, "a wicker basket taken up or set down", ["earshot: step-leaves", "earshot: knock-hollow"], spread=0.04, top=5000, soft=5, most=0.65, first=0.03, low=150)
def basket(k):
    y = canvas(0.7); r = rng("basket", k); d = [0.36, 0.44, 0.3, 0.4][k]; n = secs(d)
    m = [(f * r.uniform(0.93, 1.07), a, 0.013) for f, a in [(480, 1), (760, 1), (1180, 0.8), (1850, 0.35)]]
    put(y, loud1(wood(300 + 18 * k, 0.2, 0.10, 2.2, ("bk", k), 0.6)), 0, 0.34)
    put(y, loud1(ear("knock-hollow", 0, None, 1.0 + 0.07 * k)), 0, 0.2)
    e = env([(0, 0.7), (0.03, 1), (d * 0.4, 0.5), (d * 0.65, 0.6), (d, 0)], n)
    put(y, loud1(through(slips(n, env([(0, 130), (d, 38)], n), ("bk", k), 0.55, 0.9), m) * e), 0.0, 0.55)
    x = filt(ear("step-leaves", 0.08 + 0.09 * k, 0.4 + 0.09 * k, 0.65), "low", 3000, 2)[:n]
    put(y, loud1(x * e[:len(x)]), 0, 0.3)
    return y


# ---------- things that go on ----------


def spread_out(x, seconds, seed, piece=1.6):
    """Longer steady sound from a short one: overlapping pieces from random places."""
    r = rng("spread", seed); n = secs(seconds); h = secs(piece / 2); w = np.sqrt(np.hanning(2 * h + 1)[:-1])
    y = np.zeros(n + 4 * h)
    for i in range(0, n + 2 * h, h):
        a = r.integers(0, len(x) - 2 * h)
        y[i:i + 2 * h] += x[a:a + 2 * h] * w
    return y[h:h + n]


def even(x, how=0.6, seconds=1.2):
    """Slow swells made smaller, so that nobody notices the same one coming round again."""
    w = np.hanning(secs(seconds)); p = np.pad((x ** 2).mean(1), len(w) // 2, mode="reflect")
    e = np.sqrt(signal.fftconvolve(p, w / w.sum(), "same")[len(w) // 2:len(w) // 2 + len(x)].clip(1e-12))
    return x * ((np.median(e) / e) ** how)[:, None]


@lasting("fire", -33, "a small driftwood fire close by", ["mav: Detail-Fire-Crackles.ogg (ahriik, Freesound 508110)"])
def fire(k):
    L, c = 22.0, 2.0
    r = rng("fire")
    x = mav("Detail-Fire-Crackles", 1.0, 1.0 + L + c)
    n = len(x)
    # The recording has a hiss under its crackles: only what stands out of it is kept, and the sharpest cracks are held back.
    hi = filt(filt(x, "high", 600, 2), "low", 6000, 2)
    e = np.sqrt(np.convolve(hi ** 2, np.ones(132) / 132, "same"))
    e = e / np.median(e)
    open_ = np.convolve(np.clip((e - 1.7) / 1.5, 0, 1), np.hanning(265) / np.hanning(265).sum(), "same")
    real = hi * open_ * (np.maximum(e, 1) ** -0.45)
    real *= db(-41 - kit.lufs(real))
    low_real = filt(filt(x, "low", 700, 2), "high", 200, 2)
    low_real *= db(-40 - kit.lufs(low_real))
    x = real + low_real
    sides = []
    for s in range(2):
        breath = 0.7 + 0.3 * np.clip(_slow(n, 0.35, ("breath", 0)), -1, 1)
        low = filt(noise(n, 700 + s, "brown"), "band", (240, 800), 1) * breath
        sides.append(low * db(-40 - kit.lufs(low)))
    y = np.stack(sides, 1) + x[:, None]
    # Driftwood: now and then a dull little tick from inside the wood, sometimes a run of two or three.
    t = 0.6
    while t < L - 0.3:
        p = r.uniform(-0.35, 0.35)
        for i in range(r.choice([1, 1, 1, 2, 3])):
            f = r.uniform(520, 1500)
            z = strike([(f, 1, 0.02), (f * 1.7, 0.6, 0.013), (f * 2.9, 0.25, 0.007)], 0.05, 0.5, rough=0.3, seed=t)
            z = kit.pan(z, p) * 0.06 * r.lognormal(0, 0.5)
            put(y, z, t)
            t += r.uniform(0.03, 0.12)
        t += r.exponential(0.8) + 0.15
    y = filt(filt(y, "low", 5000, 2), "high", 220, 2)
    y = even(y)
    y = kit.limit(bell(y, 3500, -5, 0.7) * db(-33 - kit.lufs(y)), -14, 0.002, 0.03)
    return kit.loop(y, L, c)


def _slow(n, f, seed):
    """A slow wandering between about -1 and 1."""
    r = rng("slow", seed); k = int(n / SR * f * 4) + 8
    return np.interp(np.arange(n) / SR * f * 4, np.arange(k), np.convolve(r.standard_normal(k + 2), [0.5, 0.7, 0.5], "valid")[:k])


@lasting("boil", -33, "a pot simmering", ["earshot: kettle-boil", "earshot: pot-boil"])
def boil(k):
    L, c = 18.0, 1.5
    n = secs(L + c); r = rng("boil")
    y = np.zeros((n, 2))
    src = filt(ear("kettle-boil", 0.5, 6.4), "low", 1500, 2)
    for s in range(2):
        b = spread_out(src, L + c, ("boil", s)) + 0
        y[:, s] = b * db(-37 - kit.lufs(b))
        b = filt(filt(spread_out(ear("pot-boil", 0.2, 3.3), L + c, ("pot", s), 1.2), "low", 1300, 2), "high", 250, 2)
        y[:, s] += b * db(-39 - kit.lufs(b))
    swell = 1 + 0.2 * _slow(n, 0.5, "boil")
    t = 0.0
    while t < L + c - 0.3:
        i = min(n - 1, secs(t))
        f = r.choice([r.uniform(280, 520), r.uniform(420, 900), r.uniform(700, 1300)], p=[0.35, 0.45, 0.2])
        z = bubble(f, rise=r.uniform(0.04, 0.12), grow=0.004) * 0.05 * (500 / f) ** 0.4 * min(1.5, r.lognormal(0, 0.35)) * max(0.5, swell[i])
        put(y, kit.pan(z, r.uniform(-0.3, 0.3)), t)
        t += r.exponential(1 / 20.0)
        # and the film breaking at the top, light and near
        if r.random() < 0.3:
            m = secs(0.012)
            put(y, kit.pan(fade(hiss(m, 700, 4200, ("film", t)) * np.exp(-np.arange(m) / secs(0.003)), 0.0008, 0.004), r.uniform(-0.3, 0.3)), t, 0.05)
    steam = np.stack([hiss(n, 900, 3800, ("steam", q)) for q in range(2)], 1)
    y += steam * db(-52 - kit.lufs(steam))
    y = even(filt(filt(y, "low", 5500, 2), "high", 150, 2))
    return kit.loop(y, L, c)


@lasting("sizzle", -36, "something frying gently", ["earshot: pan-sizzle"])
def sizzle(k):
    L, c = 16.0, 1.5
    n = secs(L + c); r = rng("sizzle")
    y = np.zeros((n, 2))
    src = ear("pan-sizzle", 0.4, 3.2, 0.62)
    for s in range(2):
        b = spread_out(src, L + c, ("siz", s), 1.2)
        b = filt(filt(b, "low", 2200, 3), "high", 600, 1)
        y[:, s] = b * db(-40 - kit.lufs(b))
    fat = grains(n, 60 * (1 + 0.5 * _slow(n, 0.6, "siz")).clip(0.2), 700, 3000, "fat", 2.5, 0.4)
    y += (fat * db(-40 - kit.lufs(fat) - 2))[:, None]
    for i in range(34):
        put(y, kit.pan(bubble(r.uniform(500, 1100), grow=0.002), r.uniform(-0.3, 0.3)), r.uniform(0, L + c - 0.2), 0.02 * r.lognormal(0, 0.4))
    y = bell(filt(filt(y, "low", 5500, 2), "high", 250, 2), 3500, -4, 0.7)
    return kit.loop(y, L, c)


# ---------- all of it ----------


def render(name):
    s = SOUNDS[name]
    if s["loop"]:
        x = kit.level(s["make"](0), s["target"], kit.lufs, -7.0)
        x = x - x.mean(0)
        kit.save(os.path.join(OUT, "small", name + ".ogg"), x, quality=0.4)
        return [x]
    out = []
    for k in range(s["takes"]):
        x = finish(s["make"](k), s["target"], **s["how"])
        kit.save(os.path.join(OUT, "small", "%s_%d.wav" % (name, k + 1)), x)
        out.append(x)
    return out


def table():
    t = {}
    for n, s in SOUNDS.items():
        t[n] = {"files": s["takes"], "db": s["gain"], "gap": s["gap"], "spread": s["spread"], "loop": s["loop"], "at": {}, "as": "", "pitch": 1.0, "from": s["frm"]}
    path = os.path.join(OUT, "small_hands.json")
    with open(path + ".part", "w") as f:
        json.dump(t, f, indent="\t")
        f.write("\n")
    os.replace(path + ".part", path)


if __name__ == "__main__":
    wrong = [a for a in sys.argv[1:] if a not in SOUNDS]
    if wrong:
        sys.exit("no such sound: " + " ".join(wrong))
    for name in sys.argv[1:] or SOUNDS:
        render(name)
        print(name, flush=True)
    table()
