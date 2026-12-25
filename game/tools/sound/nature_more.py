"""What the later places sound like: the dunes, the Middle and the burrows, and a home that has filled with life.

python3 game/tools/sound/nature_more.py [names...]   renders everything, or only the names given, and writes audio/nature_more.json.
python3 game/tools/sound/nature_more.py --table      writes only the table.

No new recordings: the texture comes out of beds that are in the game already, by way of the workshop in nature_water.py,
and the rest is drawn. Each bed is shorter than the older ones, which keeps the app small and is long enough to melt into itself.
"""
import json, os, sys, zlib
import numpy as np
import kit
import nature_water as nw
from kit import SR, db, secs

TABLE = os.path.join(nw.GAME, "audio", "nature_more.json")
LONG = 41.0
KEEP = 38.0  # seconds of every bed
OURS = {"grass": "wind_grass", "breath": "wind", "far": "sea_far"}  # texture: the bed it is taken from

MADE = {  # name: takes (0 for a bed), what it is
    "leaves": 0, "sift": 0, "earth": 0, "bees": 0, "gust_sand": 5, "bough": 4, "crumbs": 5,
}
EVERY = {"gust_sand": [11, 30], "bough": [35, 90], "crumbs": [14, 45]}
LIGHT = {"bees": ["dawn", "day"]}
PLACES = {
    "dunes": {"beds": {"sift": 0.9, "sea_far": 0.22, "insects_dusk": 0.3, "insects_night": 0.4}, "swells": {"gust_sand": 0.9}},
    "middle": {"beds": {"leaves": 0.8, "birds_far": 0.9, "bees": 0.35, "insects_dusk": 0.8, "insects_night": 0.8, "frogs_far": 0.25}, "swells": {"gust": 0.35, "bough": 0.8}},
    "burrows": {"beds": {"earth": 1.0}, "swells": {"crumbs": 0.9}},
}


def load_ours():
    for name, bed in OURS.items():
        nw._src[name] = kit.stereo(kit.load(os.path.join(nw.OUT, bed + ".ogg")))


def bed(x, target, keep=0.35):
    x = nw.narrow(nw.even(x, keep=keep), 1.4)
    i = (len(x) - secs(KEEP)) // 2
    return nw.done(x[i:i + secs(KEEP)], target, b=0.01)


def leaves(r):
    """Broad leaves overhead: they stir, one side and then the other, and lie still again."""
    k = nw.drift(nw.frames(LONG), r, 2.6, 1.0)
    x = nw.tex([("grass", 1.0)], LONG, r, hush=0.1, speeds=(0.62, 0.8), still=1.0)
    x = nw.shape(x, nw.tone([(200, -22), (450, -7), (900, 0), (1800, -1), (3200, -7), (6000, -18), (12000, -42)]), env=db(2.6 * k), low=1700 * 2 ** (0.5 * k), slope=7)
    x = nw.breathe(x, r, (2, 5), 2.0)
    p = nw.patter(LONG, r, 9, 700, 1900, 0.03)  # A leaf that touches the next.
    return bed(nw.air(x / x.std() + 0.12 * p / p.std(), 0.9, 15, bright=4000.0)[:len(x)], -35, keep=0.45)


def sift(r):
    """Between two lines of sand, out of the wind: a warm hollow hush, and grains running over the top."""
    k = nw.drift(nw.frames(LONG), r, 3.4, 1.0)
    low = nw.tex([("breath", 1.0)], LONG, r, hush=0.3, speeds=(0.6, 0.8), still=0.4)
    low = nw.shape(low, nw.tone([(60, -16), (140, -4), (280, 0), (520, -2), (1000, -10), (2000, -21), (6000, -45)]), env=db(1.4 * k))
    grain = nw.churn(nw.tex([("grass", 1.0)], LONG, r, hush=0.8, speeds=(0.8, 1.0), still=0.8), r, 3.5, 0.03)
    grain = nw.shape(grain, nw.tone([(700, -30), (1500, -10), (2600, 0), (4200, -2), (6500, -11), (11000, -32)]), env=db(5.0 * k - 3.0))
    return bed(low / low.std() + 0.30 * grain / grain.std(), -35, keep=0.4)


def earth(r):
    """Inside a hill: everything close and round, the air hardly moving, the world a long way up."""
    k = nw.drift(nw.frames(LONG), r, 5.0, 1.0)
    x = nw.tex([("far", 1.0)], LONG, r, hush=0.6, speeds=(0.55, 0.7), still=0.6)
    x = nw.shape(x, nw.tone([(70, -12), (130, -2), (240, 0), (430, -2), (800, -10), (1500, -22), (4000, -48)]), env=db(1.2 * k))
    up = nw.shape(nw.tex([("grass", 1.0)], LONG, r, hush=0, speeds=(0.62, 0.7), still=1.0), nw.tone([(150, -14), (350, 0), (700, -5), (1400, -18), (4000, -46)]), env=db(3.0 * nw.drift(nw.frames(LONG), r, 3.0, 1.0)))
    return bed(nw.air(x / x.std() + 0.35 * up / up.std(), 0.35, 11, bright=1400.0)[:len(x)], -37, keep=0.4)


def bees(r):
    """A few bees at work: each hums on its own low note, comes nearer, stops at a flower and goes on."""
    n = secs(LONG)
    t = np.arange(n) / SR
    y = np.zeros((n, 2))
    for i in range(7):
        f = r.uniform(165, 235)
        bend = np.interp(t, np.linspace(0, LONG, 90), r.normal(0, 0.035, 90))
        turn = 2 * np.pi * np.cumsum(f * (1 + bend + 0.006 * np.sin(2 * np.pi * r.uniform(5, 8) * t))) / SR
        x = sum(a * np.sin(h * turn + r.uniform(0, 6)) for h, a in ((1, 0.7), (2, 1.0), (3, 0.55), (4, 0.3), (5, 0.14), (6, 0.06)))
        near = np.zeros(200)
        u = r.uniform(0, 12)
        while u < 200:  # In flight for a second or three, then quiet in a flower.
            w = int(r.uniform(5, 17))
            near[int(u):int(u) + w] = r.uniform(0.35, 1.0)
            u += w + r.uniform(4, 22)
        e = np.interp(t, np.linspace(0, LONG, 200), np.convolve(near, [0.1, 0.25, 0.3, 0.25, 0.1], "same"))
        side = np.interp(t, np.linspace(0, LONG, 24), np.clip(r.normal(0, 0.5, 24), -0.9, 0.9))
        g = (side + 1) * np.pi / 4
        x = x * e
        y += np.stack([x * np.cos(g), x * np.sin(g)], 1)
    y = kit.filt(y, "low", 1100, 1)
    return bed(nw.air(y / y.std(), 0.7, 14, bright=2500.0)[:n], -40, keep=0.5)


def gust_sand(r, i):
    """Wind comes over the crest, and a sheet of sand runs down with it."""
    s = r.uniform(5.0, 7.5)
    f = np.linspace(0, s, nw.frames(s))
    e = nw.hump(f, s * 0.34, 1.5, 1.6, 1.3)
    low = nw.shape(nw.tex([("breath", 1.0)], s, r, hush=0.3, speeds=(0.65, 0.85), still=0.4), nw.tone([(80, -14), (180, -2), (380, 0), (750, -5), (1600, -16), (5000, -40)]), env=e, low=300 + 700 * e)
    late = np.interp(f - 0.45, f, e) ** 1.5
    run = nw.churn(nw.tex([("grass", 1.0)], s, r, hush=0.9, speeds=(0.8, 1.0), still=0.8), r, 3.0, 0.03)
    run = nw.shape(run, nw.tone([(600, -28), (1300, -9), (2400, 0), (4000, -2), (6500, -12), (11000, -34)]), env=late)
    side = r.uniform(-0.5, 0.5)
    x = kit.pan(low / low.std() + 0.36 * run / run.std(), side)
    return nw.end_wave(x, -33 - 2 * (i % 2), start=0.7, tail=1.6)


def bough(r, i):
    """A very old limb leans on its fork: a few slow dull knocks of wood on wood, and the leaves after it."""
    s = 3.4
    n = secs(s)
    y = np.zeros((n, 2))
    at = 0.5
    f0 = r.uniform(128, 170)
    for j in range(int(r.integers(5, 10))):
        k = kit.ring([(f0 * m * r.uniform(0.99, 1.01), a, d) for m, a, d in ((1, 0.7, 0.10), (2.3, 1.0, 0.07), (3.9, 0.5, 0.05), (6.1, 0.18, 0.03))], 0.2, 300 + 17 * i + j)
        kit.put(y, kit.pan(k, 0.25), at, np.sin(np.pi * min(1, (j + 1) / 8)) * r.uniform(0.5, 1.0))
        at += r.uniform(0.07, 0.20) * (1 + 0.5 * abs(j - 4) / 4)
    f = np.linspace(0, s, nw.frames(s))
    x = nw.shape(nw.tex([("grass", 1.0)], s, r, hush=0, speeds=(0.62, 0.8), still=1.0), nw.tone([(300, -14), (900, 0), (2000, -3), (4500, -16), (11000, -40)]), env=nw.hump(f, 1.4, 0.9, 0.7))
    y = kit.filt(y, "low", 1300, 1)
    y = y / np.abs(y).max() + 0.10 * x[:n] / x.std()
    return nw.end_wave(y, -36, start=0.2, tail=0.9)


def crumbs(r, i):
    """A little earth lets go of the roof and patters down."""
    s = 2.6
    n = secs(s)
    y = np.zeros((n, 2))
    side = r.uniform(-0.7, 0.7)
    for t in 0.3 + np.sort(r.gamma(1.6, 0.24, int(r.integers(9, 22)))):
        if t > s - 0.4:
            continue
        m = secs(0.05)
        u = np.arange(m) / SR
        f = np.exp(r.uniform(np.log(260), np.log(1100)))
        w = kit.filt(r.standard_normal(m), "band", (f * 0.6, f * 1.7), 1)
        w = w / np.abs(w).max() * np.exp(-u / r.uniform(0.005, 0.014)) * (1 - np.exp(-u / 0.001))
        kit.put(y, kit.pan(w, np.clip(side + r.normal(0, 0.2), -1, 1)), t, min(1.0, r.gamma(1.2, 0.35)) * np.exp(-(t - 0.3) / 1.4))
    y = kit.filt(y, "low", 2200, 1)
    return nw.end_wave(y, -37, start=0.05, tail=0.6, space=0.35)


def table():
    d = {"beds": {}, "swells": {}, "places": PLACES, "from": {}}
    source = json.load(open(nw.TABLE))["from"]
    used = {"leaves": ["wind_grass"], "sift": ["wind", "wind_grass"], "earth": ["sea_far", "wind_grass"], "bees": [], "gust_sand": ["wind", "wind_grass"], "bough": ["wind_grass"], "crumbs": []}
    for name, takes in MADE.items():
        if takes:
            d["swells"][name] = {"files": takes, "db": 0, "every": EVERY[name]}
        else:
            d["beds"][name] = {"file": name + ".ogg", "db": 0, **({"light": LIGHT[name]} if name in LIGHT else {})}
        d["from"][name] = sorted({c for bed_ in used[name] for c in source[bed_]})
    with open(TABLE, "w") as f:
        json.dump(d, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or list(MADE)
    if "--table" not in sys.argv:
        load_ours()
        for name in names:
            for i in range(max(1, MADE[name])):
                r = np.random.default_rng([zlib.crc32(name.encode()), i])
                path = os.path.join(nw.OUT, name + (".ogg" if not MADE[name] else "_%d.ogg" % (i + 1)))
                kit.save(path, globals()[name](r, i) if MADE[name] else globals()[name](r), quality=0.2)
                m = kit.measure(path)
                print("%-14s %5.1f s %4d KB  lufs %6.1f loudest %6.1f peak %6.1f centre %5d Hz" % (os.path.basename(path), m["seconds"], os.path.getsize(path) // 1024, m["lufs"], m["loudest"], m["peak"], m["centre_hz"]), flush=True)
    table()
