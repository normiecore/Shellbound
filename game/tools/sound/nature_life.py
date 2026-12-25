"""The animals of Teacup Tide: beds of insects, birds and frogs, and rare calls from far off.

python3 nature_life.py              renders everything and writes audio/nature_life.json
python3 nature_life.py gull tern    renders only those (the table is always written whole)
python3 nature_life.py --table      writes the table and prints how often anything calls, place by place

To add an animal: write a function that takes a random generator and a take number and returns a stereo sound,
put @call(...) over it with its places, light, seconds between calls and caption, and run this file with its name.
spread is how far the game may wander from the pitch each time: 0 for the calls that are tuned to C D E G A.
There are hardly any recordings of these animals to be had, so most voices are drawn: the pitch of each syllable,
its harmonics, its breath and its roughness, as field guides describe the real call, then set out in the open air.
"""
import json, os, sys, zlib
import numpy as np
from scipy import signal
from scipy.interpolate import PchipInterpolator
import kit
from kit import SR, secs, db, note, hz, filt, put, pan, fade, noise

HERE = os.path.dirname(os.path.abspath(__file__))
AUDIO = os.path.normpath(os.path.join(HERE, "..", "..", "audio"))
OUT = os.path.join(AUDIO, "nature")
DL = os.environ.get("SOUND_SOURCES", "sound_sources")
EAR = DL + "/earshot/x/package/files/%s.mp3"
MAV = DL + "/mav/x/package/Sounds/Soundscape/Bed/%s.ogg"
ALL = ["sea", "long_sand", "river_mouth", "green_pool", "grass_shoulder", "sounding_caves", "washing_cove", "iceberg", "dunes", "middle", "burrows"]  # The beds of the last three are in nature_more.py.

CALLS, BEDS = {}, {}


def call(takes, target, where, light, every, say, made, least=0, sources=(), spread=0.02):
    def keep(f):
        CALLS[f.__name__] = dict(make=f, takes=takes, target=target, where=where, light=light, every=every, least=least, say=say, made=made, sources=list(sources), spread=spread)
        return f
    return keep


def bed(target, places, light, made, sources=()):
    def keep(f):
        BEDS[f.__name__] = dict(make=f, target=target, places=places, light=light, made=made, sources=list(sources))
        return f
    return keep


# ---------- a voice ----------

def wander(n, r, rate):
    """Slow random movement, about -1 to 1, changing `rate` times a second."""
    m = int(n / SR * rate) + 5
    return PchipInterpolator(np.arange(m), np.clip(r.standard_normal(m) * 0.6, -1.4, 1.4))(np.arange(n) / SR * rate)


def smooth(points, n):
    p = np.asarray(points, float)
    t = np.clip(np.arange(n) / SR, p[0, 0], p[-1, 0])
    return PchipInterpolator(p[:, 0], p[:, 1])(t)


def mouth(*peaks, floor=0.02):
    """The colour of a throat and beak: peaks of (hertz, decibels, half width). Harmonics are weighed by it as they pass."""
    def g(f):
        return floor + sum(db(d) / (1 + ((f - c) / w) ** 2) for c, d, w in peaks)
    return g


def sing(r, pitch, amp, parts=(1, 0.1, 0.03), rough=0.0, rough_hz=60.0, breath=0.02, air=0.3, jitter=10.0, bright=0.35, tilt=1.0):
    """One syllable. pitch: (seconds, hertz) points; amp: (seconds, 0..1) points. parts: the loudness of each harmonic, or a mouth().
    rough: how deep the voice flutters, about rough_hz times a second. breath: noise that rides on the pitch, `air` of it wide. jitter in cents."""
    n = secs(max(pitch[-1][0], amp[-1][0]))
    lf = smooth([(t, np.log2(f)) for t, f in pitch], n) + (wander(n, r, 38) * 0.6 + wander(n, r, 6) * 0.8) * jitter / 1200
    f = 2.0 ** lf
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.maximum(0, smooth(amp, n))
    env = env * (1 + 0.10 * wander(n, r, 22))
    if rough:
        k = np.cumsum(rough_hz * (1 + 0.16 * wander(n, r, 17))) / SR
        env = env * (1 - rough * (0.5 - 0.5 * np.cos(2 * np.pi * k + 0.7 * np.sin(2 * np.pi * k))) * (1 + 0.25 * wander(n, r, 30)))
    env = np.maximum(env, 0)
    y = np.zeros(n)
    count = 44 if callable(parts) else len(parts)
    for k in range(1, count + 1):
        fk = f * k
        if fk.min() > 8500:
            break
        a = parts(fk) / k ** tilt if callable(parts) else parts[k - 1]
        a = a * np.clip((9500 - fk) / 2000, 0, 1)
        y += a * env ** (1 + bright * min(k - 1, 4)) * np.sin(k * ph + r.uniform(0, 6.28) * (k > 1) + 0.25 * wander(n, r, 9))
    if breath:
        z = filt(r.standard_normal(n), "low", 170, 1) + 1j * filt(r.standard_normal(n), "low", 170, 1)
        near = np.real(z * np.exp(1j * ph)); near /= near.std() + 1e-9
        c = float(np.exp(np.log(f).mean()))
        wide = filt(r.standard_normal(n), "band", (max(120, c * 0.6), min(9000, c * 3.0)), 1); wide /= wide.std() + 1e-9
        y += breath * env ** 0.8 * ((1 - air) * near + air * wide) * 0.7
    return fade(y, 0.002, 0.006)


def syllable(r, f0, f1, f2, dur, loud=1.0, peak=0.35, rise=0.3, **kw):
    """The commonest shape: a pitch at the start, middle and end, and one swell."""
    a = min(0.5, rise)
    return sing(r, [(0, f0), (dur * peak, f1), (dur, f2)], [(0, 0), (dur * a, loud), (dur * 0.62, loud * 0.72), (dur, 0)], **kw)


def bubble(r, f, dur, up=0.5):
    """A bubble closing under water: a falling loudness on a rising pitch."""
    n = secs(dur); t = np.arange(n) / SR
    ph = 2 * np.pi * np.cumsum(f * (1 + up * (t / dur) ** 1.4)) / SR
    return fade(np.sin(ph) * np.exp(-5.0 * t / dur) * (1 - np.exp(-t / 0.003)), 0.001, dur * 0.3)


def puff(r, dur, shape, lo, hi, order=1):
    """Breath or wing: noise in a band, under a drawn loudness."""
    n = secs(dur)
    x = filt(r.standard_normal(n + 2000), "band", (lo, hi), order)[2000:]
    return x / (x.std() + 1e-9) * 0.25 * np.maximum(0, smooth(shape, n))


# ---------- the open air ----------

ROOMS = {
    "shore": dict(seconds=0.8, low=0.8, high=0.5, pre=0.012, bright=5200, seed=3, early=0.10),
    "bush": dict(seconds=1.5, low=0.85, high=0.5, pre=0.028, bright=4200, seed=5, early=0.10),
    "night": dict(seconds=2.0, low=0.9, high=0.5, pre=0.035, bright=3600, seed=11, early=0.08, width=0.8),
    "open": dict(seconds=1.1, low=0.9, high=0.5, pre=0.030, bright=3600, seed=23, early=0.05, width=0.6),  # Sand and sea send almost nothing back.
    "wide": dict(seconds=2.3, low=0.9, high=0.45, pre=0.045, bright=2800, seed=13, early=0.04, width=0.6),
    "cave": dict(seconds=3.2, low=1.15, high=0.4, pre=0.022, bright=3000, seed=17, early=0.12),
    "bowl": dict(seconds=0.45, low=0.7, high=0.7, pre=0.006, bright=5000, seed=19, early=0.15),
}


class Air:
    """A stretch of open air that voices are set in, each from its own direction and distance (metres)."""

    def __init__(self, seconds, room, wet=-8.0):
        self.dry = np.zeros((secs(seconds), 2)); self.send = np.zeros((secs(seconds), 2)); self.room = room; self.wet = wet

    def add(self, x, at=0.0, where=0.0, metres=60.0, loud=1.0, r=None):
        cut = 13000.0 / (1 + metres / 55.0)
        y = filt(filt(np.concatenate([x, np.zeros(400)]), "low", cut, 1), "low", cut * 1.3, 1)
        if r is not None and metres > 100 and len(y) > secs(0.5):
            y = y * db(wander(len(y), r, 1.7) * min(1.8, metres / 150.0))  # Air is never still: far voices come and go a little.
        put(self.dry, pan(y, where), at, loud)
        put(self.send, pan(y, where * 0.6), at, loud * db(min(4.0, metres / 90.0)))
        return self

    def out(self):
        w = kit.reverb(self.send, kit.space(**ROOMS[self.room])) * db(self.wet)
        w[:len(self.dry)] += self.dry
        return w


def finish(x, target):
    x = filt(x, "high", 110, 2)
    x = x * db(target - kit.loudest(x))
    e = np.abs(x).max(1)
    i = np.nonzero(e > db(-60))[0]
    a, b = max(0, i[0] - secs(0.003)), min(len(x), np.nonzero(e > db(-74))[0][-1] + 1)
    y = fade(x[a:b], 0.004, min(0.6, (b - a) / SR * 0.25))
    return kit.level(y, target, kit.loudest, -6.2)


# ---------- birds ----------

@call(5, -30, ["sea", "long_sand", "river_mouth", "washing_cove", "sounding_caves", "iceberg", "dunes"], ["dawn", "day", "dusk"], [170, 380],
      "A gull, some way off, with an opinion.", "drawn: rising then falling cries with a nasal throat, 200 to 300 m off")
def gull(r, take):
    a = Air(5.5, "open", -9)
    n = [3, 2, 4, 1, 3][take]; t = 0.05; side = r.uniform(-0.6, 0.6); m = r.uniform(190, 280)
    for i in range(n):
        d = r.uniform(0.30, 0.42) * (1.25 if i == n - 1 else 1); top = r.uniform(930, 1080) * (1 - 0.05 * i)
        x = sing(r, [(0, top * 0.66), (d * 0.22, top), (d * 0.55, top * 0.95), (d, top * 0.62)], [(0, 0), (d * 0.2, 0.8), (d * 0.5, 1), (d, 0)],
                 mouth((1150, 0, 420), (2300, -5, 600), floor=0.05), rough=0.28, rough_hz=62, breath=0.10, jitter=22, tilt=0.6)
        a.add(x, t, side + 0.05 * i, m, [0.7, 1, 0.85, 0.6][i % 4], r); t += d + r.uniform(0.16, 0.34)
    if take in (2, 4):  # Another one, further off, has the last word.
        d = 0.36
        x = sing(r, [(0, 600), (0.1, 860), (d, 560)], [(0, 0), (0.09, 1), (d, 0)], mouth((1100, 0, 420), (2200, -6, 600), floor=0.05), rough=0.25, breath=0.1, jitter=22, tilt=0.6)
        a.add(x, t + 0.5, -side, m * 1.5, 0.5, r)
    return a.out()


@call(4, -31, ["sea", "long_sand", "sounding_caves", "iceberg", "dunes"], ["dawn", "day", "dusk"], [240, 520],
      "A tern, out over the water.", "drawn: a short raspy double note, 200 m off")
def tern(r, take):
    a = Air(3.6, "open", -9)
    t = 0.05; p = r.uniform(-0.7, 0.3)
    for i in range([2, 1, 3, 2][take]):
        f = r.uniform(1500, 1720)
        for j, (d, g, k) in enumerate([(0.085, 0.7, 1.0), (0.15, 1.0, 0.94)]):
            x = sing(r, [(0, f * k * 0.86), (d * 0.3, f * k), (d, f * k * 0.80)], [(0, 0), (d * 0.3, 1), (d * 0.65, 0.7), (d, 0)],
                     (1, 0.35, 0.14, 0.05), rough=0.5, rough_hz=95, breath=0.14, jitter=30)
            a.add(x, t, p, 230, g * (1 - 0.15 * i)); t += d + 0.035
        t += r.uniform(0.35, 0.75); p += 0.16
    return a.out()


# A note (name, seconds, silence after it). A pair joined by ">" is one breath sliding from the first to the second.
BUTCHER = [
    [("G5", .34, .10), ("E6", .24, .07), ("D6", .62, .55), ("A5", .30, .08), ("C6", .85, 0)],
    [("E6", .22, .06), ("E6", .22, .09), ("A5", .55, .40), ("G6", .28, .08), ("D6", .70, 0)],
    [("C6", .50, .16), ("G6", .20, .06), ("E6", .75, .60), ("D6>C6", .60, 0)],
    [("A6", .16, .05), ("E6", .40, .22), ("A6", .16, .05), ("D6", .48, .45), ("G5", .90, 0)],
    [("D6", .26, .08), ("G6>E6", .52, .28), ("C6", .30, .10), ("A5", .32, .10), ("G5", .72, 0)],
    [("G5", .60, .30), ("C6", .20, .06), ("D6", .20, .06), ("G6", .66, .50), ("E6>D6", .70, 0)],
    [("E6", .80, .45), ("C6", .18, .05), ("A5", .18, .05), ("E6", .30, .12), ("C6", .80, 0)],
    [("A5", .24, .07), ("D6", .24, .07), ("A6>G6", .50, .35), ("E6", .34, .14), ("D6", .30, .12), ("A5", .82, 0)],
]


def flute(r, name, d, loud=1.0, low=False):
    a, b = (name.split(">") * 2)[:2]
    fa, fb = hz(note(a)), hz(note(b))
    if a == b:
        p = [(0, fa * 0.955), (min(0.045, d * 0.25), fa * 1.002), (d * 0.7, fa), (d, fa * r.uniform(0.975, 0.99))]
    else:
        p = [(0, fa * 0.96), (0.045, fa), (d * 0.38, fa), (d * 0.52, fb), (d * 0.8, fb), (d, fb * 0.985)]
    k = r.uniform(0.35, 0.6)
    e = [(0, 0), (min(0.05, d * 0.25), 0.72 * loud), (d * k, loud), (d * 0.82, 0.55 * loud), (d, 0)]
    return sing(r, p, e, (1, 0.13, 0.045, 0.012) if not low else (1, 0.22, 0.09, 0.03), breath=0.045, air=0.35, jitter=7, bright=0.5)


@call(8, -28, ["long_sand", "river_mouth", "green_pool", "grass_shoulder", "washing_cove", "dunes", "middle"], ["dawn", "day", "dusk"], [110, 260],
      "A butcherbird, a few slow notes like a flute.", "drawn: slow phrases on C D E G A, breath and soft harmonics; in three of the takes a second bird joins under the last note", spread=0)
def butcherbird(r, take):
    a = Air(8.0, "bush", -7)
    t = 0.05; side = r.uniform(-0.5, 0.5)
    for i, (n, d, gap) in enumerate(BUTCHER[take]):
        d *= r.uniform(0.96, 1.06)
        top = hz(note(n.split(">")[0]))
        g = r.uniform(0.82, 1.0) * (1200 / max(1200, top)) ** 0.7
        a.add(flute(r, n, d), t, side, 85, g, r)
        last = t; t += d + gap * r.uniform(0.92, 1.12)
    if take in (1, 4, 6):  # The mate, further off, comes in under the end.
        low = {1: ["G5", "A5"], 4: ["C6", "D6"], 6: ["G5", "G5"]}[take]
        for i, n in enumerate(low):
            a.add(flute(r, n, [0.3, 0.6][i], low=True), last + 0.38 + 0.42 * i, -side - 0.15, 170, 0.5, r)
    return a.out()


@call(5, -29, ["grass_shoulder", "river_mouth", "green_pool", "washing_cove", "middle"], ["dawn", "day"], [130, 300],
      "Two honeyeaters, both talking.", "drawn: two birds of different pitch chattering over each other in quick falling chips")
def honeyeater(r, take):
    a = Air(3.6, "bush", -15)
    for bird in range(2):
        t = 0.03 + bird * r.uniform(0.25, 0.7); base = [1640, 1980][bird] * r.uniform(0.96, 1.04); p = [-0.45, 0.4][bird]
        for phrase in range([2, 1, 2, 3, 2][take]):
            kind = r.integers(0, 3); m = int(r.integers(3, 7))
            for i in range(m):
                d = r.uniform(0.045, 0.085); f = base * (1 + 0.05 * np.sin(i * 1.3 + bird)) * r.uniform(0.96, 1.04)
                if kind == 0:
                    pts = (f * 1.28, f * 1.06, f * 0.78)
                elif kind == 1:
                    pts = (f * 0.80, f * 1.10, f * 0.88)
                else:
                    d *= 1.5; pts = (f * 1.10, f * 0.90, f * 1.02)
                x = syllable(r, *pts, d, parts=(1, 0.22, 0.06, 0.015), rough=0.22, rough_hz=95, breath=0.09, jitter=25, rise=0.28)
                a.add(x, t, p + r.uniform(-0.05, 0.05), 45 + 35 * bird, r.uniform(0.55, 1) * np.sin(np.pi * (i + 0.8) / (m + 0.8)) ** 0.6)
                t += d + r.uniform(0.035, 0.085)
            t += r.uniform(0.18, 0.5)
    return a.out()


@call(5, -30, ["grass_shoulder", "river_mouth", "green_pool", "long_sand", "dunes", "middle"], ["dawn"], [90, 200],
      "Magpies, singing the morning in from far off.", "drawn: fast flute warbles on two pitches at once with a low throaty partner, 200 m off", spread=0)
def magpie(r, take):
    a = Air(8.0, "wide", -14)
    scale = [hz(note(n)) for n in ("G4", "A4", "C5", "D5", "E5", "G5", "A5", "C6", "D6")]
    for bird in range([1, 2, 2, 1, 2][take]):
        t = 0.05 + bird * r.uniform(0.9, 1.6); p = [-0.35, 0.45][bird]; i = int(r.integers(3, 6)); m = 180 + 90 * bird
        for w in range(int(r.integers(5, 8))):
            k = int(r.integers(2, 5)); pts, amp, u = [], [(0, 0)], 0.0
            for j in range(k):  # "Quardle oodle ardle": the pitch turns over without the breath stopping.
                d = r.uniform(0.085, 0.15); hi = scale[min(8, i + int(r.integers(2, 4)))]; lo = scale[i]
                pts += [(u, lo), (u + d * 0.45, hi if j % 2 == 0 else scale[min(8, i + 1)])]
                amp += [(u + d * 0.4, r.uniform(0.75, 1)), (u + d * 0.95, 0.45)]; u += d
            under = 0.75 if i in (2, 7) else 2 / 3  # The second voice sits a fourth or a fifth below, on the scale.
            pts.append((u + 0.05, scale[max(0, i - 1)])); amp.append((u + 0.05, 0))
            x = sing(r, pts, amp, (1, 0.42, 0.20, 0.10, 0.04), rough=0.15, rough_hz=48, breath=0.06, jitter=16)
            y = sing(r, [(q, f * under) for q, f in pts], amp, (0.5, 0.3, 0.12), rough=0.3, rough_hz=40, breath=0.05, jitter=20)
            a.add(x + 0.45 * y, t, p, m, r.uniform(0.7, 1) * (1 if bird == 0 else 0.6), r)
            t += u + r.uniform(0.05, 0.26); i = int(np.clip(i + r.integers(-1, 2), 1, 6))
    return a.out()


@call(4, -30, ["green_pool", "grass_shoulder", "river_mouth", "middle"], ["dawn", "day"], [260, 560],
      "A whipbird, deep in the bush, and another one answering.", "drawn: one long swelling whistle on a scale note, a softened sweep for the whip, two falling notes from the mate", spread=0)
def whipbird(r, take):
    a = Air(6.0, "bush", -9)
    f = hz(note(["E6", "D6", "G6", "C6"][take])); d = [1.7, 2.0, 1.5, 1.8][take]; p = r.uniform(-0.5, 0.5)
    x = sing(r, [(0, f * 0.990), (d * 0.2, f), (d, f)], [(0, 0), (d * 0.35, 0.28), (d * 0.8, 0.62), (d * 0.95, 0.7), (d, 0)], (1, 0.07, 0.02), breath=0.05, air=0.25, jitter=6)
    a.add(x, 0.05, p, 130, 1.0, r)
    w = 0.15  # The whip itself: a fast sweep, with its edge taken off.
    x = sing(r, [(0, f * 0.95), (w * 0.35, f * 1.25), (w * 0.7, f * 2.0), (w, f * 2.7)], [(0, 0), (w * 0.35, 0.7), (w * 0.6, 0.8), (w, 0)], (1, 0.15), breath=0.16, air=0.5, jitter=20)
    a.add(x, 0.05 + d + 0.012, p, 170, 0.75)
    t = 0.05 + d + r.uniform(0.34, 0.5)
    for i in range([2, 2, 3, 2][take]):
        q = 0.13 + 0.03 * i
        a.add(syllable(r, 2150, 1900 - 80 * i, 1250, q, parts=(1, 0.2, 0.06), rough=0.12, breath=0.09, jitter=18), t, -p - 0.2, 150, 0.5 - 0.06 * i); t += q + r.uniform(0.09, 0.14)
    return a.out()


@call(6, -31, ["green_pool", "grass_shoulder"], ["dawn", "day"], [150, 340],
      "Bellbirds, each with its one clear note.", "drawn: single struck-glass notes from three to five birds far apart, each keeping to its own note of C D E G A", spread=0)
def bellbird(r, take):
    long = [7.5, 6.5, 8.0, 7.0, 6.0, 7.5][take]
    a = Air(long + 0.8, "bush", -7)
    sets = [["C7", "E6", "A6", "D7"], ["D7", "A6", "G6"], ["G6", "C7", "E6", "D7", "A6"], ["A6", "C7", "D7", "G6"], ["E6", "C7", "G6"], ["D7", "G6", "C7", "A6"]][take]
    spots = np.linspace(-0.85, 0.85, len(sets)); r.shuffle(spots)
    beat = long / 9.0
    for b, n in enumerate(sets):
        f = float(hz(note(n))); t = 0.05 + b * beat * r.uniform(0.75, 1.1); m = r.uniform(70, 210)
        while t < long - 0.8:
            d = r.uniform(0.20, 0.30)
            x = sing(r, [(0, f * 1.03), (0.018, f), (d, f * 0.996)], [(0, 0), (0.016, 1), (0.06, 0.55), (d * 0.5, 0.17), (d, 0)], (1, 0.10, 0.02), breath=0.03, jitter=5, bright=0.6)
            k = 1 + int(r.random() < 0.15)
            for j in range(k):
                a.add(x, t + 0.17 * j, spots[b], m, r.uniform(0.6, 1.0) * (1800 / f) ** 0.5)
            t += beat * r.uniform(1.9, 3.8)
    return a.out()


@call(5, -30, ["sea", "river_mouth", "green_pool", "grass_shoulder", "washing_cove", "long_sand", "dunes", "middle"], ["dusk", "night"], [120, 280],
      "Two notes from an owl, a long way off.", "drawn after the shape of the tawny owl recording: two round hoots, the second lower, 250 m off", spread=0)
def boobook(r, take):
    a = Air(9.0, "wide", -9)
    hi, lo = [("G5", "E5"), ("A5", "G5"), ("G5", "E5"), ("E5", "D5"), ("G5", "D5")][take]
    t = 0.05; p = r.uniform(-0.6, 0.6)

    def pair(t, hi, lo, p, m, g):
        for k, (n, d) in enumerate([(hi, 0.24), (lo, 0.29)]):
            f = float(hz(note(n))); d *= r.uniform(0.94, 1.08)
            x = sing(r, [(0, f * 0.92), (d * 0.22, f * 1.002), (d * 0.8, f * 1.002), (d, f * 0.93)], [(0, 0), (d * 0.32, 0.85), (d * 0.6, 1), (d, 0)], (1, 0.10, 0.06, 0.02), breath=0.05, air=0.3, jitter=9)
            a.add(x, t, p, m, g * [0.9, 1][k], r); t += d + r.uniform(0.13, 0.18)
        return t
    for i in range([2, 3, 2, 2, 3][take]):
        t = pair(t, hi, lo, p, 230, 1 - 0.1 * i) + r.uniform(1.25, 1.9)
    if take in (0, 3):  # And one that answers from the next valley.
        pair(t - 0.6, {"G5": "A5", "E5": "G5"}[hi], {"E5": "G5", "D5": "E5"}[lo], -p, 420, 0.45)
    return a.out()


@call(3, -31, ["green_pool", "grass_shoulder", "middle"], ["dawn", "dusk"], [420, 900],
      "Kookaburras, a long way inland. Something was funny.", "drawn: a low chuckle that climbs a little and dies away, 350 m off")
def kookaburra(r, take):
    a = Air(6.0, "wide", -14)
    t = 0.05; p = r.uniform(-0.4, 0.4); n = [12, 10, 13][take]
    for i in range(n):
        u = i / (n - 1)
        if i < 3:  # First a few low, closed notes.
            f, d, gap, g, open_ = 390 + 25 * i, 0.13, 0.13, 0.35 + 0.12 * i, 0
        else:  # Then open ones, high and low by turns, running down at the end.
            f = (520 + 230 * np.sin(np.pi * min(1, u * 1.05)) ** 1.1) * (1.10 if i % 2 else 0.92); d = r.uniform(0.09, 0.115); gap = 0.075 + 0.07 * max(0, u - 0.6)
            g, open_ = 0.55 + 0.45 * np.sin(np.pi * min(1, u * 1.08)), 1
        f *= r.uniform(0.97, 1.03)
        kw = dict(parts=mouth((720 + 160 * open_, 0, 260), (1500, -10 + 4 * open_, 420), floor=0.05), rough=0.14 + 0.08 * open_, rough_hz=55, breath=0.10, jitter=22, rise=0.4, tilt=0.5)
        a.add(syllable(r, f * 0.84, f * 1.12, f * 0.82, d, **kw), t, p, 330, g)
        if take == 2 and 5 < i < 12:
            a.add(syllable(r, f * 0.70, f * 0.90, f * 0.68, d, **kw), t + 0.09, -p, 420, 0.35)
        t += d + gap + r.uniform(0, 0.025)
    return a.out()


# ---------- frogs ----------

def croak(r, d, f, pulses=(480, 0, 130), loud=1.0):
    """A green tree frog: a row of throat pulses, slow at first, through a wide mouth."""
    return sing(r, [(0, f * 0.86), (d * 0.3, f), (d, f * 0.92)], [(0, 0), (d * 0.28, loud), (d * 0.7, loud * 0.8), (d, 0)],
                mouth(pulses, (pulses[0] * 2.05, -4, 210), (1750, -12, 330), floor=0.006), rough=0.55, rough_hz=f / 2, breath=0.05, jitter=26, tilt=0.15, bright=0.12)


def tock(r, f, d=0.13):
    """A marsh frog: one plucked note, wood more than string."""
    n = secs(d * 1.6); t = np.arange(n) / SR
    ph = 2 * np.pi * np.cumsum(f * (0.9955 + 0.04 * np.exp(-t / 0.010))) / SR
    y = sum(a * np.sin(k * ph + 0.3 * k) * np.exp(-6.9 * t / (d * q)) for k, a, q in [(1, 1, 1), (2.02, 0.34, 0.6), (3.05, 0.13, 0.4), (4.9, 0.03, 0.25)])
    y += filt(r.standard_normal(n), "band", (f, f * 2.6), 1) * np.exp(-t / 0.010) * 0.16
    return fade(y * (1 - np.exp(-t / 0.006)), 0.004, d * 0.5)


@call(5, -27, ["river_mouth", "green_pool", "swamp"], ["dusk", "night"], [120, 280],
      "A tree frog, quite near, saying the same word again.", "drawn: slow rows of throat pulses through a wide mouth, with the short ring of a clay bowl")
def frog_tree(r, take):
    a = Air(5.0, "bowl", -9)
    f = r.uniform(82, 100); t = 0.04; p = r.uniform(-0.3, 0.3); m = r.uniform(440, 540); n = [3, 4, 2, 5, 3][take]
    for i in range(n):
        d = r.uniform(0.20, 0.28)
        a.add(kit.bell(croak(r, d, f * (1 - 0.02 * i), (m, 0, 130)), 610, 4, 5), t, p, 8, [0.7, 0.95, 1, 0.9, 0.75][i]); t += d + r.uniform(0.32, 0.52) * (1 + 0.12 * i)
    return a.out()


@call(6, -29, ["river_mouth", "green_pool", "grass_shoulder", "middle", "swamp"], ["dusk", "night"], [80, 190],
      "One frog says tock.", "drawn: single plucked notes on C D E G A, 390 to 780 Hz, now and then answered from the other bank", spread=0)
def frog_marsh(r, take):
    a = Air(3.4, "night", -17)
    f = float(hz(note(["C5", "A4", "D5", "G4", "E5", "G5"][take]))); p = r.uniform(-0.6, 0.6)
    a.add(tock(r, f, r.uniform(0.12, 0.17)), 0.03, p, 25, 1)
    if take in (1, 3, 4):
        a.add(tock(r, f, 0.13), 0.03 + r.uniform(0.9, 1.3), p, 25, 0.8)
    if take in (2, 3, 5):
        a.add(tock(r, float(hz(note({2: "G4", 3: "C5", 5: "D5"}[take]))), 0.15), r.uniform(1.5, 2.0), -p, 80, 0.7)
    return a.out()


# ---------- wings ----------

_src = {}


def source(path):
    if path not in _src:
        _src[path] = kit.load(path)
    return _src[path]


def slower(x, k):
    """Played k times as fast: under 1 is slower and lower."""
    n = int(len(x) / k)
    return np.interp(np.arange(n) * k, np.arange(len(x)), x) if x.ndim == 1 else np.stack([slower(x[:, i], k) for i in range(2)], 1)


@call(5, -29, ["green_pool", "grass_shoulder", "washing_cove", "middle"], ["dusk", "night"], [170, 380],
      "Leather wings going over, and a small complaint.", "earshot wings-flap and leather-grab slowed to wide, soft beats; the chatter is drawn", sources=["wings-flap", "leather-grab"])
def flying_fox(r, take):
    a = Air(5.0, "night", -19)
    w = kit.mono(source(EAR % "wings-flap")); g = kit.mono(source(EAR % "leather-grab"))
    beats = [0.245, 0.34, 0.435, 0.53, 0.625, 0.80, 0.90, 1.0, 1.09, 1.21, 1.30]
    n = [8, 6, 9, 7, 8][take]; t = 0.03; way = r.choice([-1, 1])
    for i in range(n):
        s = beats[int(r.integers(0, len(beats)))]
        x = slower(w[secs(s - 0.03):secs(s + 0.075)], r.uniform(0.44, 0.52))
        x = filt(filt(x, "low", 1150, 2), "high", 170, 1); k = len(x)
        body = np.sqrt(signal.fftconvolve(x ** 2, np.hanning(secs(0.03)), "same").clip(1e-12)); x = x / (body + body.max() * 0.15)  # Skin, not feathers: the snap taken out of each beat.
        x = x * np.interp(np.arange(k) / k, [0, 0.3, 0.5, 1], [0, 1, 0.75, 0]) ** 1.6
        x = x / (np.sqrt((x ** 2).mean()) + 1e-9) * 0.2
        if i % 2 == 0:
            y = slower(g, 0.62); y = filt(y, "band", (260, 1500), 1); y = fade(y / y.std() * 0.05, 0.08, 0.2)
            a.add(y, max(0, t - 0.10), way * (i / n - 0.5), 25, 0.45)
        u = i / (n - 1)
        a.add(x, t, way * (1.5 * u - 0.75), 20 + 60 * abs(u - 0.45), (0.25 + 0.75 * np.sin(np.pi * (0.1 + 0.8 * u))) * r.uniform(0.8, 1)); t += r.uniform(0.25, 0.31)
    t = r.uniform(0.5, 1.1) if take != 3 else 1.6
    for i in range([3, 0, 5, 4, 2][take]):
        f = r.uniform(1150, 1500); d = r.uniform(0.06, 0.13)
        x = syllable(r, f * 0.85, f * 1.2, f * 0.8, d, parts=(1, 0.5, 0.25, 0.1), rough=0.45, rough_hz=85, breath=0.22, jitter=40, rise=0.35)
        a.add(x, t, -way * 0.2, 70, 0.10 * r.uniform(0.6, 1)); t += d + r.uniform(0.05, 0.20)
    return a.out()


@call(4, -33, ["river_mouth", "grass_shoulder", "washing_cove", "middle"], ["dusk", "night"], [200, 420],
      "A moth, trying the lamp.", "drawn: 22 to 30 soft puffs of air a second in two or three short flurries")
def moth(r, take):
    a = Air(3.0, "bowl", -18)
    t = 0.03; p = r.uniform(-0.5, 0.1)
    for i in range([2, 3, 2, 3][take]):
        d = r.uniform(0.28, 0.62); rate = r.uniform(22, 29); u = 0.0
        while u < d:
            q = r.uniform(0.026, 0.036); v = u / d
            c = r.uniform(380, 540) * (1 + 0.2 * np.sin(v * 7))
            x = puff(r, q, [(0, 0), (q * 0.35, 1), (q * 0.6, 0.6), (q, 0)], c * 0.7, c * 2.0, 2)
            a.add(x, t + u, p + 0.5 * v, 6, (0.2 + 0.8 * np.sin(np.pi * min(1, v * 0.9 + 0.08))) * r.uniform(0.6, 1)); u += r.uniform(0.92, 1.08) / rate
        t += d + r.uniform(0.18, 0.42); p += 0.3
    return a.out()


# ---------- shore and sea ----------

@call(6, -28, ["sea", "sounding_caves", "washing_cove", "long_sand", "iceberg"], ["dusk", "night"], [100, 230],
      "A little penguin, home late and not happy about it.", "drawn: low growled words out, small squeaked breaths in, a long grumble at the end")
def penguin(r, take):
    a = Air(5.5, "shore", -9)
    t = 0.04; p = r.uniform(-0.45, 0.45); base = r.uniform(178, 225); n = [3, 2, 4, 3, 2, 3][take]
    throat = lambda o: mouth((520 * o, 0, 150), (1180 * o, -5, 260), (2150, -17, 400), floor=0.004)
    for i in range(n):
        d = r.uniform(0.24, 0.36); f = base * (1 + 0.06 * i)
        x = sing(r, [(0, f * 0.8), (d * 0.45, f * 1.18), (d, f * 0.82)], [(0, 0), (d * 0.3, 0.8), (d * 0.6, 1), (d, 0)], throat(r.uniform(0.92, 1.1)), rough=0.5, rough_hz=36, breath=0.24, jitter=28, tilt=0.35, bright=0.15)
        a.add(x, t, p, 30, r.uniform(0.7, 0.95)); t += d + 0.05
        d = r.uniform(0.10, 0.15)
        x = sing(r, [(0, 430), (d * 0.6, 560), (d, 520)], [(0, 0), (d * 0.5, 1), (d, 0)], (1, 0.5, 0.2, 0.08), rough=0.2, rough_hz=50, breath=0.5, air=0.6, jitter=30)
        a.add(x, t, p, 30, 0.16); t += d + r.uniform(0.07, 0.17)
    d = r.uniform(0.62, 0.95)
    x = sing(r, [(0, base * 1.05), (d * 0.2, base * 1.28), (d * 0.6, base * 0.95), (d, base * 0.62)], [(0, 0), (d * 0.18, 1), (d * 0.5, 0.7), (d * 0.8, 0.4), (d, 0)], throat(1.0), rough=0.55, rough_hz=29, breath=0.24, jitter=30, tilt=0.35, bright=0.15)
    a.add(x, t, p, 30, 1)
    if take in (2, 5):  # From inside the burrow, briefly.
        a.add(sing(r, [(0, 250), (0.12, 300), (0.34, 210)], [(0, 0), (0.1, 1), (0.34, 0)], throat(0.85), rough=0.4, rough_hz=32, breath=0.1, jitter=28, tilt=0.35), t + d + 0.3, -p, 60, 0.5)
    return a.out()


def drops(a, r, t, n, spread, p, loud, lo=700, hi=2200, metres=30):
    for _ in range(n):
        f = r.uniform(lo, hi)
        a.add(bubble(r, f, r.uniform(0.03, 0.08) * (1000 / f) ** 0.4, r.uniform(0.15, 0.6)), t + min(abs(r.normal(0, spread)), 2 * spread), p + r.uniform(-0.2, 0.2), metres, loud * r.uniform(0.2, 1))


@call(5, -29, ["sea", "washing_cove", "long_sand", "iceberg"], ["dawn", "day", "dusk"], [220, 500],
      "Something came up beside us to breathe. A dolphin.", "drawn: a short soft breath out, a shorter one in, and a few drops")
def dolphin(r, take):
    a = Air(4.6, "shore", -9)
    p = r.uniform(-0.5, 0.5)
    for i in range([1, 2, 1, 2, 1][take]):
        t = 0.04 + i * r.uniform(1.1, 1.7); q = p if i == 0 else -p; m = 45 + 50 * i; g = 1 - 0.35 * i; d = r.uniform(0.26, 0.36); c = r.uniform(0.9, 1.15)
        a.add(puff(r, d, [(0, 0), (0.045, 0.9), (d * 0.35, 1), (d * 0.6, 0.45), (d, 0)], 600 * c, 1700 * c, 2), t, q, m, g)
        a.add(puff(r, d * 0.8, [(0, 0), (0.05, 1), (d * 0.8, 0)], 260, 700), t, q, m, g * 0.6)
        u = d + r.uniform(0.05, 0.10); e = r.uniform(0.16, 0.22)
        a.add(puff(r, e, [(0, 0), (e * 0.65, 1), (e, 0)], 850 * c, 1500 * c, 2), t + u, q, m, g * 0.38)
        drops(a, r, t + 0.12, 7, 0.35, q, g * 0.13)
        n = 0.55  # The water closing over its back.
        a.add(puff(r, n, [(0, 0), (n * 0.35, 1), (n, 0)], 350, 1000, 2), t + u + e + 0.02, q, m, g * 0.16)
    return a.out()


@call(6, -29, ["sea", "river_mouth", "green_pool", "washing_cove", "long_sand", "sounding_caves", "iceberg"], ["dawn", "day", "dusk", "night"], [140, 340],
      "A fish jumped. You only caught the rings.", "earshot splash-small and water-plop, rounded, with drawn bubbles", sources=["splash-small", "water-plop"])
def fish(r, take):
    a = Air(2.6, "shore", -11)
    p = r.uniform(-0.6, 0.6)
    s = kit.mono(source(EAR % "splash-small")); w = kit.mono(source(EAR % "water-plop"))
    t = 0.04
    drops(a, r, t, 5, 0.05, p, 0.10)
    a.add(puff(r, 0.12, [(0, 0), (0.03, 1), (0.12, 0)], 500, 1500), t, p, 40, 0.14)
    t += r.uniform(0.30, 0.52)
    k = [0.80, 0.95, 0.72, 0.88, 1.05, 0.66][take]
    x = fade(filt(filt(slower(s, k), "low", 2300, 2), "high", 230, 2), 0.010, 0.2)
    y = fade(filt(filt(slower(w[secs(0.02):secs(0.62)], k * 1.1), "low", 2100, 2), "high", 160, 1), 0.012, 0.25)
    a.add(x / np.abs(x).max(), t, p, 40, [0.5, 0.2, 0.6, 0.35, 0.5, 0.25][take])
    a.add(y / np.abs(y).max(), t + 0.015, p, 40, [0.4, 0.7, 0.3, 0.6, 0.45, 0.7][take])
    drops(a, r, t + 0.14, 8, 0.22, p, 0.13)
    return a.out()


@call(5, -27, ["green_pool"], ["day"], [140, 320],
      "A plop. A water dragon has decided to be somewhere else.", "earshot water-plop, splash-small and leather-grab, slowed: a scrabble, a drop, the rings", sources=["water-plop", "splash-small", "leather-grab"])
def lizard(r, take):
    a = Air(2.6, "bush", -12)
    p = r.uniform(-0.5, 0.5)
    g = kit.mono(source(EAR % "leather-grab")); w = kit.mono(source(EAR % "water-plop")); s = kit.mono(source(EAR % "splash-small"))
    t = 0.03
    for i in range([3, 2, 4, 2, 3][take]):  # Four feet leaving a warm stone.
        x = fade(filt(slower(g[secs(0.05):secs(0.27)], r.uniform(1.6, 2.2)), "band", (380, 1900), 1), 0.03, 0.05)
        a.add(x / np.abs(x).max(), t, p - 0.15, 15, 0.09 * r.uniform(0.6, 1)); t += r.uniform(0.045, 0.13)
    t += r.uniform(0.08, 0.2); k = [0.78, 0.68, 0.86, 0.73, 0.62][take]
    y = fade(filt(filt(slower(w[secs(0.02):secs(0.75)], k), "low", 1900, 2), "high", 170, 1), 0.012, 0.3)
    x = fade(filt(filt(slower(s, k * 0.85), "low", 1700, 2), "high", 240, 2), 0.014, 0.25)
    a.add(y / np.abs(y).max(), t, p, 18, 1.0); a.add(x / np.abs(x).max(), t + 0.02, p, 18, [0.3, 0.45, 0.2, 0.4, 0.3][take])
    drops(a, r, t + 0.22, 7, 0.28, p, 0.10, 500, 1500, 18)
    return a.out()


@call(4, -30, ["washing_cove", "sounding_caves", "iceberg"], ["dawn", "day", "dusk", "night"], [200, 460],
      "A seal turned over in its sleep.", "drawn: one low grunt through a closed nose, then a long breath out")
def seal(r, take):
    a = Air(5.0, "cave" if take in (1, 3) else "wide", -9 if take in (1, 3) else -6)
    d = r.uniform(0.6, 0.95); f = r.uniform(92, 112); p = r.uniform(-0.4, 0.4); o = r.uniform(0.92, 1.1)
    x = sing(r, [(0, f * 0.8), (d * 0.35, f * 1.12), (d * 0.7, f), (d, f * 0.74)], [(0, 0), (d * 0.35, 0.9), (d * 0.6, 1), (d, 0)], mouth((400 * o, 0, 110), (820 * o, -5, 170), (1500, -17, 300), floor=0.004), rough=0.5, rough_hz=21, breath=0.08, jitter=30, tilt=0.2, bright=0.12)
    a.add(x, 0.05, p, 90, 1, r)
    t = 0.05 + d + r.uniform(0.15, 0.4)
    if take in (0, 3):
        q = 0.3; a.add(sing(r, [(0, f), (0.1, f * 1.1), (q, f * 0.75)], [(0, 0), (0.1, 1), (q, 0)], mouth((420, 0, 110), (860, -6, 170), floor=0.004), rough=0.45, rough_hz=24, breath=0.08, jitter=28, tilt=0.2), t, p, 90, 0.5); t += q + 0.2
    e = r.uniform(0.9, 1.3)
    a.add(puff(r, e, [(0, 0), (e * 0.25, 1), (e * 0.55, 0.6), (e, 0)], 330, 850), t, p, 90, 0.42)
    return a.out()


@call(4, -32, ["sea", "sounding_caves", "iceberg"], ["dawn", "day", "dusk", "night"], [420, 900],
      "A whale let its breath go, very far out.", "drawn: a long hollow breath out and a shorter one in, 500 m off over water")
def whale_breath(r, take):
    a = Air(7.0, "wide", -5)
    d = r.uniform(1.1, 1.6); p = r.uniform(-0.5, 0.5); c = r.uniform(0.88, 1.15)
    n = secs(d); z = r.standard_normal(n + 4000)
    x = kit.sweep_low(filt(z, "high", 230, 2)[4000:], np.geomspace(1500 * c, 520 * c, n)); x = kit.bell(x, 480 * c, 6, 1.4)
    e = np.maximum(0, smooth([(0, 0), (0.16, 0.9), (0.34, 1), (d * 0.55, 0.42), (d, 0)], n)) * (1 + 0.12 * wander(n, r, 14))
    a.add(x / x.std() * 0.25 * e, 0.05, p, 380, 1, r)
    q = r.uniform(0.6, 0.85)
    x = puff(r, q, [(0, 0), (q * 0.6, 1), (q, 0)], 420 * c, 760 * c, 2)
    a.add(x, 0.05 + d + r.uniform(0.25, 0.5), p, 380, 0.42, r)
    if take == 2:
        x = puff(r, 0.8, [(0, 0), (0.15, 1), (0.4, 0.5), (0.8, 0)], 380, 1100); a.add(x, d + 2.2, p + 0.2, 480, 0.4, r)
    return a.out()


# ---------- beds ----------

LONG = 50.0


def cricket(r, long, f, pulses, rate, period, rest=0.0):
    """One cricket for a whole night: chirps of a few rounded pulses, never quite evenly spaced."""
    n = secs(long); e = np.zeros(n); t = r.uniform(0, period)
    while t < long:
        k = int(pulses + r.integers(0, 2)); g = r.uniform(0.75, 1.0)
        for i in range(k):
            d = 0.62 / rate * r.uniform(0.92, 1.08); a = secs(t + i / rate); m = min(secs(d), n - a)
            if m > 8:
                e[a:a + m] += (np.sin(np.pi * np.arange(m) / m) ** 1.6) * g * (0.55 + 0.45 * min(1, (i + 1) / 2.5))
        t += max(period * r.uniform(0.82, 1.2), k / rate + 0.05) + (r.uniform(0.6, 2.2) if r.random() < rest else 0)
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * wander(n, r, 0.7) + 0.003 * wander(n, r, 30))) / SR
    return e * (np.sin(ph) + 0.04 * np.sin(2 * ph)) * db(1.2 * wander(n, r, 0.25))


def even(x, window=2.5, amount=0.8):
    """Holds a bed's level steady, slowly."""
    w = secs(window); p = signal.fftconvolve((kit.mono(x) ** 2), np.hanning(w) / np.hanning(w).sum(), "same")
    edge = signal.fftconvolve(np.ones(len(x)), np.hanning(w) / np.hanning(w).sum(), "same")
    p = p / np.maximum(edge, 0.3); return x * ((np.median(p) / np.maximum(p, 1e-14)) ** (0.5 * amount))[:, None]


def insects(r, count, period, rest, record, near=50, far=170, window=2.5):
    a = Air(LONG + 3, "night", -9)
    for i in range(count):
        f = 2150 + 1100 * ((i + r.uniform(0.1, 0.9)) / count)
        x = cricket(r, LONG + 3, f, r.integers(2, 5), r.uniform(21, 31), period * r.uniform(0.75, 1.5), rest)
        a.add(x, 0, -0.9 + 1.8 * ((i * 0.618) % 1), r.uniform(near, far), r.uniform(0.7, 1.0) * (2600 / f) ** 0.6)
    y = a.out()[secs(2):secs(2 + LONG)]
    y = y / np.sqrt((y ** 2).mean())
    if record:  # A real night behind them, without its own insects, which whine on one note at 3.2 kHz.
        z = source(MAV % "Bed-Crickets-Night")[secs(4):secs(4 + LONG)]
        z = filt(filt(filt(z, "low", 2300, 8), "low", 1500, 1), "high", 700, 2)
        q = np.sqrt(signal.fftconvolve(kit.mono(z) ** 2, np.hanning(secs(0.02)) / np.hanning(secs(0.02)).sum(), "same").clip(1e-14))
        z = z * np.minimum(1, 1.15 * np.median(q) / q)[:, None]; z = z / np.sqrt((z ** 2).mean())  # And without the small ticks that come back every second.
        y = y + z * db(record)
    y = y - y.mean(0); y = y / y.std(0); y = filt(filt(y, "low", 4200, 2), "low", 3200, 1)
    return even(y, window)


@bed(-37, {"river_mouth": 0.9, "green_pool": 1.0, "grass_shoulder": 1.0, "washing_cove": 0.6, "long_sand": 0.45}, ["night"],
     "sixteen drawn crickets, 2.2 to 3.2 kHz, over the mav night recording with everything above 2.3 kHz taken out", sources=["Bed-Crickets-Night"])
def insects_night(r):
    return insects(r, 16, 0.62, 0.10, -9)


@bed(-40, {"river_mouth": 0.9, "green_pool": 1.0, "grass_shoulder": 1.0, "washing_cove": 0.5, "long_sand": 0.35}, ["dusk"],
     "twenty two drawn crickets, further off and with long rests, over the same night recording", sources=["Bed-Crickets-Night"])
def insects_dusk(r):
    return insects(r, 22, 3.0, 0.25, -5, 120, 220, 1.0)


@bed(-40, {"river_mouth": 0.8, "green_pool": 1.0, "grass_shoulder": 1.0, "washing_cove": 0.5, "long_sand": 0.3}, ["dawn", "day"],
     "about 160 small drawn phrases from every side, 150 to 400 m off, over the mav forest recording, evened", sources=["Bed-Forest-Birds-Wind"])
def birds_far(r):
    a = Air(LONG + 4, "wide", -15)
    n = 170
    for i in range(n):
        t = (i + r.uniform(0, 1)) * (LONG + 3) / n; kind = int(r.integers(0, 5)); p = r.uniform(-0.95, 0.95); m = r.uniform(140, 330)
        f = float(np.exp(r.uniform(np.log(1050), np.log(2700)))); x = np.zeros(secs(1.1))
        kw = dict(parts=(1, 0.2, 0.06), breath=0.07, jitter=18, rough=r.uniform(0, 0.25), rough_hz=r.uniform(50, 110))
        if kind == 0:
            for j in range(int(r.integers(2, 5))):
                put(x, syllable(r, f * 1.15, f, f * 0.85, r.uniform(0.06, 0.1), **kw), j * r.uniform(0.13, 0.17))
        elif kind == 1:
            d = r.uniform(0.2, 0.4); put(x, syllable(r, f * 0.93, f, f * r.uniform(0.85, 1.08), d, peak=0.4, rise=0.4, **kw), 0)
        elif kind == 2:
            q = r.uniform(0.085, 0.12); d = q * 5
            put(x, sing(r, [(q * j, f * (1.12 if j % 2 else 0.92)) for j in range(6)], [(0, 0), (d * 0.3, 1), (d * 0.7, 0.8), (d, 0)], **kw), 0)
        elif kind == 3:
            put(x, syllable(r, f * 0.9, f * 1.05, f, 0.13, **kw), 0); put(x, syllable(r, f * 0.8, f * 0.86, f * 0.72, 0.2, **kw), 0.2)
        else:
            for j in range(int(r.integers(4, 8))):
                put(x, syllable(r, f * 1.05, f * (1.1 - 0.02 * j), f * 0.93, 0.05, **kw), j * 0.075)
        x = x / (np.sqrt((x ** 2).sum() / SR) + 1e-9) * 0.2
        a.add(x, t, p, m, r.uniform(0.7, 1) * db(m / 45.0) ** 0.5 * (1500 / f) ** 0.3)
    y = even(a.out()[secs(2.5):secs(2.5 + LONG)], 0.8, 0.8); y = y / np.sqrt((y ** 2).mean())
    z = source(MAV % "Bed-Forest-Birds-Wind"); z = z - z.mean(0); z = filt(filt(z, "high", 420, 2), "low", 2600, 2); q = secs(4); half = z[secs(0.3):secs(29.6)]
    w = np.sin(np.linspace(0, np.pi / 2, q))[:, None]
    long = np.concatenate([half[:-q], half[-q:] * w[::-1] + half[:q][:, ::-1] * w, half[q:, ::-1]])[:len(y)]
    long = even(long, 3, 1.0); long = long / np.sqrt((long ** 2).mean())
    return even(y + long * db(-6), 1.5, 0.7)


@bed(-39, {"green_pool": 1.0, "river_mouth": 0.8, "grass_shoulder": 0.35}, ["dusk", "night"],
     "forty seven drawn frogs of three kinds round the water, 60 to 260 m off")
def frogs_far(r):
    a = Air(LONG + 4, "night", -9)
    kinds = ["tock"] * 24 + ["croak"] * 9 + ["creak"] * 14
    for i, kind in enumerate(kinds):
        p = -0.95 + 1.9 * ((i * 0.618) % 1); m = r.uniform(110, 260); t = r.uniform(0, 2)
        f = {"tock": r.uniform(420, 820), "croak": r.uniform(85, 120), "creak": r.uniform(1500, 2100)}[kind]; c = r.uniform(420, 620)
        period = {"tock": r.uniform(1.5, 3.2), "croak": r.uniform(1.1, 1.9), "creak": r.uniform(1.6, 3.0)}[kind]; g = {"tock": 1.0, "croak": 0.7, "creak": 0.35}[kind]
        while t < LONG + 3:
            if kind == "tock":
                x = tock(r, f * r.uniform(0.99, 1.01), r.uniform(0.11, 0.16))
            elif kind == "croak":
                x = croak(r, r.uniform(0.18, 0.25), f, (c, 0, 130))
            else:  # A froglet: a small row of clicks, like a thumb along a comb.
                d = r.uniform(0.22, 0.34)
                x = sing(r, [(0, f * 0.96), (d, f * 1.03)], [(0, 0), (d * 0.6, 1), (d, 0)], (1, 0.25, 0.06), rough=0.85, rough_hz=r.uniform(24, 32), breath=0.14, jitter=25)
            a.add(x, t, p, m, g * r.uniform(0.6, 1)); t += period * r.uniform(0.75, 1.3)
    y = filt(a.out()[secs(2.5):secs(2.5 + LONG)], "high", 230, 2)  # No low hum from so many throats at once.
    z = np.stack([filt(r.standard_normal(len(y)), "band", (480, 1000), 2) * (1 + 0.4 * wander(len(y), r, 9)) for _ in range(2)], 1)  # All the frogs too far off to count, so that no gap falls silent.
    return even(y + z / z.std() * y.std() * db(-12), 1.0, 0.8)


# ---------- writing it all down ----------

CREDIT = {
    "wings-flap": 'earshot: wings-flap.mp3 (Leon Lin, MIT; from "Flight of a pigeon" by BigSoundBank, CC0)',
    "leather-grab": 'earshot: leather-grab.mp3 (Leon Lin, MIT; from "rpg-audio/dropLeather" by Kenney, CC0)',
    "splash-small": "earshot: splash-small.mp3 (Leon Lin, MIT)",
    "water-plop": 'earshot: water-plop.mp3 (Leon Lin, MIT; from "Water Blop #1", "#2" and "#3" by BigSoundBank, CC0)',
    "Bed-Crickets-Night": "mav: Bed-Crickets-Night.ogg (sengjinn, Freesound 175020, CC0)",
    "Bed-Forest-Birds-Wind": "mav: Bed-Forest-Birds-Wind.ogg (Nox_Sound, Freesound 570492, CC0)",
}


def table():
    places = {}
    for n, b in BEDS.items():
        for p, g in b["places"].items():
            places.setdefault(p, {"beds": {}})["beds"][n] = g
    t = {"beds": {n: {"file": n + ".ogg", "db": 0, "light": b["light"]} for n, b in BEDS.items()}, "swells": {},
         "calls": {n: {"files": c["takes"], "db": 0, "where": c["where"], "light": c["light"], "every": c["every"], "least": c["least"], "spread": c["spread"], "say": c["say"]} for n, c in CALLS.items()},
         "places": {p: places[p] for p in ALL if p in places},
         "from": {n: [CREDIT[s] for s in x["sources"]] for n, x in {**BEDS, **CALLS}.items()}}
    with open(os.path.join(AUDIO, "nature_life.json"), "w") as f:
        json.dump(t, f, indent=1); f.write("\n")


def crowding():
    for p in ALL:
        row = []
        for l in ("dawn", "day", "dusk", "night"):
            here = [c["every"] for c in CALLS.values() if p in c["where"] and l in c["light"]]
            rate = sum(2.0 / (a + b) for a, b in here)
            row.append("%s %d kinds, one in %s s" % (l, len(here), round(1 / rate) if rate else "-"))
        print("%-15s" % p, " | ".join(row))


def render(name):
    os.makedirs(OUT, exist_ok=True)
    seed = zlib.crc32(name.encode())
    if name in BEDS:
        b = BEDS[name]
        x = fade(filt(b["make"](np.random.default_rng(seed)), "high", 110, 2), 0.02, 0.02)
        path = os.path.join(OUT, name + ".ogg")
        kit.save(path, kit.level(x, b["target"], kit.lufs, -6.2), quality=0.3)
        return [path]
    c = CALLS[name]; paths = []
    for i in range(c["takes"]):
        x = finish(c["make"](np.random.default_rng([seed, i]), i), c["target"])
        paths.append(kit.save(os.path.join(OUT, "%s_%d.ogg" % (name, i + 1)), x, quality=0.3))
    return paths


if __name__ == "__main__":
    names = [a for a in sys.argv[1:] if not a.startswith("-")]
    odd = [a for a in sys.argv[1:] if a.startswith("-") and a != "--table"]
    if odd:
        sys.exit(__doc__)
    unknown = [n for n in names if n not in BEDS and n not in CALLS]
    if unknown:
        sys.exit("no such animal: " + ", ".join(unknown))
    if "--table" not in sys.argv:
        for n in names or list(BEDS) + list(CALLS):
            for p in render(n):
                m = kit.measure(p)
                print("%-18s %5.2f s %3d KB loudest %6.1f lufs %6.1f peak %6.1f centre %5d phone %5.1f mono %5.2f click %4.1f ends %4d" % (os.path.basename(p), m["seconds"], os.path.getsize(p) // 1024, m["loudest"], m["lufs"], m["peak"], m["centre_hz"], m["phone"], m.get("mono_ok", 1), m["click_score"], m["ends"]), flush=True)
    table()
    crowding()
