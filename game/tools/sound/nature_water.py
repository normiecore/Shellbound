"""Sea, river, rain and wind for Teacup Tide.

python3 game/tools/sound/nature_water.py [names...]   renders everything, or only the names given, and writes the table.
python3 game/tools/sound/nature_water.py --check [names...]   measures what is there; --places adds each place up; --table only the table.

How it works: short recordings are cut into long grains at several speeds and shuffled (grains), their own loudness and colour
are taken away (flat) so that only the living texture stays, and a drawn spectrum, moving in time, is laid over it (shape).
Foam, laps and trickles are real bubbles: each one a small damped tone whose pitch and length follow from its size (bubbles).
"""
import glob, json, os, sys
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")  # several of these run side by side
import numpy as np
from scipy import signal
from scipy.ndimage import gaussian_filter1d, uniform_filter1d
import numba
import kit
from kit import SR, db, secs

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(GAME, "audio", "nature")
TABLE = os.path.join(GAME, "audio", "nature_water.json")
S = os.environ.get("SOUND_STORE", "/tmp/claude-0/-home-claude/c01e5582-2d08-5b35-bb1e-499460424faf/scratchpad")
EAR = S + "/dl/earshot/x/package/files/"
MAV = S + "/dl/mav/x/package/Sounds/"
BED = 54.0  # seconds of every bed

# name here: (file, first and last good second)
SOURCES = {
    "sand": (EAR + "waves-sand.mp3", 0.3, 5.6), "rocks": (EAR + "waves-rocks.mp3", 0.1, 5.6), "pebbles": (EAR + "waves-pebbles.mp3", 0.1, 5.6),
    "brook": (EAR + "stream-brook.mp3", 0.1, 5.9), "trickle": (EAR + "stream-trickle.mp3", 0.1, 5.8), "river": (EAR + "stream-river.mp3", 0.1, 5.9),
    "leaves": (EAR + "rain-leaves.mp3", 0.1, 5.8), "deck": (EAR + "rain-wood.mp3", 0.1, 5.8), "tent": (EAR + "rain-tent.mp3", 0.1, 5.8),
    "corn": (EAR + "wind-trees.mp3", 0.6, 5.9), "open": (EAR + "wind-open.mp3", 0.2, 5.6), "deep": (EAR + "underwater-deep.mp3", 0.1, 5.8),
    "icecrack": (EAR + "ice-crack.mp3", 0, 9), "cubes": (EAR + "ice-cubes.mp3", 0, 9), "stones": (EAR + "step-pebbles.mp3", 0, 9),
    "stream": (MAV + "Soundscape/Bed/Bed-Stream.ogg", 0.3, 29.6), "canopy": (MAV + "Soundscape/Mid/Mid-Rain-On-Canopy.ogg", 1.0, 26.0),
    "steady": (MAV + "Soundscape/Mid/Mid-Rain-Steady-Close.ogg", 9.0, 19.0), "cabin": (MAV + "Soundscape/Mid/Mid-Rain-Indoor-Cabin-Roof.ogg", 0.3, 16.0),
    "corridor": (MAV + "Effects/Weather/Wind-Gust-Corridor.ogg", 5.6, 12.8), "rumble": (MAV + "Effects/Weather/Thunder-Distant-Rumble.ogg", 17.0, 31.0),
    "storm": (MAV + "Soundscape/Bed/Bed-Storm-Rain-Thunder.ogg", 3.5, 11.0),
}
CREDIT = {
    "sand": "earshot: waves-sand (Leon Lin, MIT; from \"Small Waves, Froth and Beach\" by Joseph Sardin, BigSoundBank s1447, CC0)",
    "rocks": "earshot: waves-rocks (Leon Lin, MIT; from \"Sea of the beach of Dellec #4\" by Joseph Sardin, BigSoundBank s2567, CC0)",
    "pebbles": "earshot: waves-pebbles (Leon Lin, MIT; from \"Sea of the beach of Dellec #3\" by Joseph Sardin, BigSoundBank s2566, CC0)",
    "brook": "earshot: stream-brook (Leon Lin, MIT; from \"Small Stream\" by Joseph Sardin, BigSoundBank s0823, CC0)",
    "trickle": "earshot: stream-trickle (Leon Lin, MIT)", "river": "earshot: stream-river (Leon Lin, MIT)",
    "leaves": "earshot: rain-leaves (Leon Lin, MIT)", "tent": "earshot: rain-tent (Leon Lin, MIT)", "open": "earshot: wind-open (Leon Lin, MIT)",
    "deck": "earshot: rain-wood (Leon Lin, MIT; from \"Rain On Wood Deck (Extreme Quality)\" by cocaine, Freesound 611421, CC0)",
    "corn": "earshot: wind-trees (Leon Lin, MIT; from \"Wind in a cornfield\" by Joseph Sardin, BigSoundBank s1097, CC0)",
    "deep": "earshot: underwater-deep (Leon Lin, MIT; from \"Underwater\" by Joseph Sardin, BigSoundBank s3430, CC0)",
    "icecrack": "earshot: ice-crack (Leon Lin, MIT; from \"Cracking ice #2, #3\" by BigSoundBank s2206, s2207, CC0)",
    "cubes": "earshot: ice-cubes (Leon Lin, MIT; from \"Ice cubes in a glass #1, #2, #4\" by BigSoundBank s2123, s2124, s2126, CC0)",
    "stones": "earshot: step-pebbles (Leon Lin, MIT; from \"Footsteps on gravels #1 to #4\" by BigSoundBank s0510, s1117, s3202, s3216, CC0)",
    "stream": "mav: Bed-Stream.ogg (Nox_Sound, Freesound 548373, CC0)", "canopy": "mav: Mid-Rain-On-Canopy.ogg (soundrecorder7, Freesound 167034, CC0)",
    "steady": "mav: Mid-Rain-Steady-Close.ogg (loopbasedmusic, Freesound 157487, CC0)", "cabin": "mav: Mid-Rain-Indoor-Cabin-Roof.ogg (PhilllChabbb, Freesound 232731, CC0)",
    "corridor": "mav: Wind-Gust-Corridor.ogg (joseph.larralde, Freesound 352421, CC0)", "rumble": "mav: Thunder-Distant-Rumble.ogg (Kragnour, Freesound 473864, CC0)",
    "storm": "mav: Bed-Storm-Rain-Thunder.ogg (FlatHill, Freesound 237729, CC0)",
}


# ---------- texture out of short recordings ----------

_src = {}


def src(name, speed=1.0):
    """A recording, cut to its good part. Another speed is made anew each time."""
    if name not in _src:
        f, a, b = SOURCES[name]
        _src[name] = kit.stereo(kit.load(f))[secs(a):secs(b)]
    return faster(_src[name], speed)


def faster(x, speed):
    q = int(round(100 * speed))
    g = np.gcd(q, 100)
    return x if q == 100 else signal.resample_poly(x, 100 // g, q // g, axis=0)


def grains(name, seconds, r, speeds=(0.7, 1), long=(1.1, 2.9), lanes=2):
    """Shuffled grains with equal power joins of random length. Each grain is brought to the same loudness, and may swap its sides."""
    n = secs(seconds)
    out = np.zeros((n, 2))
    for _ in range(lanes):
        at, c = -secs(r.uniform(0, long[1])), 0
        while at < n:
            x, v = src(name), r.uniform(*speeds)
            nxt = secs(r.uniform(0.35, 0.8))
            ln = min(secs(r.uniform(*long)) + c + nxt, int(len(x) / v) - 60)
            nxt = min(nxt, (ln - c) // 2)
            w = min(len(x), int((ln + 40) * v) + 40)
            s = r.integers(0, len(x) - w + 1)
            g = np.array(faster(x[s:s + w], v)[20:20 + ln])
            ln = len(g)
            g /= np.sqrt((g ** 2).mean()) + 1e-9
            if r.random() < 0.5:
                g = g[:, ::-1].copy()
            if c:
                g[:c] *= np.sin(np.linspace(0, np.pi / 2, c))[:, None]
            g[-nxt:] *= np.cos(np.linspace(0, np.pi / 2, nxt))[:, None]
            a, b = max(0, at), min(n, at + ln)
            if b > a:
                out[a:b] += g[a - at:b - at]
            at += ln - nxt
            c = nxt
    return out / np.sqrt(lanes)


NF, HOP = 2048, 512
FR = np.fft.rfftfreq(NF, 1 / SR)
WIN = np.sqrt(signal.get_window("hann", NF))


def spec(x):
    m = len(x)
    k = int(np.ceil((m + NF) / HOP)) + 1
    p = np.zeros((k * HOP + NF, 2))
    p[NF // 2:NF // 2 + m] = x
    i = np.arange(k)[:, None] * HOP + np.arange(NF)[None]
    return np.fft.rfft(p[i] * WIN[None, :, None], axis=1), m


def unspec(z, m):
    f = np.fft.irfft(z, NF, axis=1) * WIN[None, :, None]
    y = np.zeros((len(f) * HOP + NF, 2))
    for i in range(NF // HOP):
        g = f[i::NF // HOP].reshape(-1, 2)
        y[i * HOP:i * HOP + len(g)] += g
    return y[NF // 2:NF // 2 + m] / (NF / HOP / 2)


def octave_smooth(p, width=0.33):
    """Smooths a power spectrum over a fraction of an octave."""
    c = np.cumsum(np.concatenate([[0], p]))
    k = np.arange(len(p))
    a = np.clip(np.floor(k * 2 ** (-width / 2)).astype(int), 0, len(p) - 1)
    b = np.clip(np.ceil(k * 2 ** (width / 2)).astype(int) + 1, a + 2, len(p))
    a = np.minimum(a, len(p) - 2)
    return (c[b] - c[a]) / (b - a)


def flat(x, still=0.6, most=30.0):
    """Takes away a recording's own colour and its slow swelling (slower than `still` seconds), leaves its grain. Result: unit noise like level."""
    z, m = spec(x)
    p = (np.abs(z) ** 2).mean((0, 2))
    s = octave_smooth(p) + 1e-20
    ref = np.median(s[(FR > 300) & (FR < 3000)])
    g = np.minimum(np.sqrt(ref / s), db(most))
    z *= g[None, :, None]
    if still:  # octave by octave, so that a gust or a wave inside a short recording cannot come round again
        k = np.clip(np.log2(np.maximum(FR, 125) / 125), 0, 6.999)
        q = (np.abs(z) ** 2).mean(2)
        e = np.stack([np.maximum(0, uniform_filter1d(q[:, (k >= b) & (k < b + 1)].mean(1), max(3, int(still * SR / HOP)), mode="nearest")) for b in range(7)] + [np.ones(len(z))], 1)
        e = (e / e.mean(0) + 1e-3) ** -0.5
        e[:, 7] = e[:, 6]
        c = np.clip(k - 0.5, 0, 6)
        i = c.astype(int)
        z *= (e[:, i] * (1 - c + i) + e[:, i + 1] * (c - i))[:, :, None]
    y = unspec(z, m)
    return y / y.std()


def tex(parts, seconds, r, hush=0.12, still=0.6, **k):
    """A bed of texture from several recordings [(name, share)], plus a little plain noise that fills the cracks."""
    y = np.zeros((secs(seconds), 2))
    for name, share in parts:
        y += share * flat(grains(name, seconds, r, **k), still)
    if hush:
        y += hush * r.standard_normal(y.shape)
    return y / y.std()


def churn(x, r, depth=2.5, quick=0.045):
    """The restlessness of water: narrow parts of the sound flicker by themselves, many times a second, a little differently on each side."""
    z, m = spec(x)
    k = np.log2(np.maximum(FR, 90) / 90) * 2.5
    q = int(k.max()) + 2
    f = lambda: gaussian_filter1d(r.standard_normal((len(z) + 40, q)), quick * SR / HOP, axis=0)[20:-20]
    both = f()
    for ch in range(2):
        g = 0.8 * both + 0.6 * f()
        g = depth * g / g.std()
        i = np.minimum(k.astype(int), q - 2)
        w = 0.5 - 0.5 * np.cos(np.pi * (k - i))
        z[:, :, ch] *= db(g[:, i] * (1 - w) + g[:, i + 1] * w - 0.115 * depth ** 2 / 2)
    return unspec(z, m)


def tone(points):
    """A drawn colour: [(hertz, dB per hertz)], straight lines over log frequency. Returns gains on FR."""
    p = np.asarray(points, float)
    return db(np.interp(np.log2(np.maximum(FR, 5)), np.log2(p[:, 0]), p[:, 1]))


def shape(x, colour, env=None, low=None, slope=12.0):
    """Lays a colour (gains on FR, or frames by FR) over x; env and the corner `low` (hertz, `slope` dB an octave) may move, one value per frame."""
    z, m = spec(x)
    g = np.atleast_2d(colour)
    if low is not None:
        lo = np.interp(np.arange(len(z)), np.linspace(0, len(z) - 1, len(low)), low)[:, None]
        g = g / np.sqrt(1 + (FR[None] / lo) ** (slope / 3.0103))
    if env is not None:
        e = np.interp(np.arange(len(z)), np.linspace(0, len(z) - 1, len(env)), env)[:, None]
        g = g * e
    return unspec(z * g[:, :, None], m)


def drift(n_frames, r, slow, depth):
    """A slow, never repeating wander in dB: `slow` seconds long, `depth` dB strong."""
    f = SR / HOP
    x = gaussian_filter1d(r.standard_normal(n_frames + int(slow * f * 4)), slow * f / 2.5)[int(slow * f * 2):][:n_frames]
    return depth * (x - x.mean()) / (x.std() + 1e-9)


def frames(seconds):
    return int(np.ceil((secs(seconds) + NF) / HOP)) + 1


def breathe(x, r, slow=(4, 11), depth=1.2, edges=(500, 1800)):
    """Lets three bands wander by themselves, a little differently on each side."""
    z, m = spec(x)
    k = np.log2(np.maximum(FR, 5))
    w1 = 1 / (1 + np.exp(-(k - np.log2(edges[0])) * 4)); w2 = 1 / (1 + np.exp(-(k - np.log2(edges[1])) * 4))
    for ch in range(2):
        g = 0
        for w in (1 - w1, w1 * (1 - w2), w2):
            d = drift(len(z), r, r.uniform(*slow), depth)
            g = g + w[None] * d[:, None]
        z[:, :, ch] *= db(g)
    return unspec(z, m)


# ---------- bubbles ----------

@numba.njit(cache=False)
def _bub(n, at, f, a, d, up, pl, pr):
    y = np.zeros((n, 2))
    for i in range(len(at)):
        s = int(at[i]); ph = 0.0; na = max(40, int(30000 / f[i]))
        ln = int(7.0 / d[i] * 44100) + 60
        for j in range(ln):
            k = s + j
            if k >= n: break
            t = j / 44100.0
            ph += 6.283185307 * f[i] * (1 + up[i] * t) / 44100.0
            v = a[i] * np.sin(ph) * np.exp(-d[i] * t)
            if j < na: v *= 0.5 - 0.5 * np.cos(np.pi * j / na)
            if ln - j < 60: v *= (ln - j) / 60.0
            y[k, 0] += v * pl[i]; y[k, 1] += v * pr[i]
    return y


def bubbles(seconds, at, f, a, r, pan=None, rise=0.1, soft=1.0):
    """Real bubbles: a radius of 3 / f metres rings at f hertz and dies by losses into sound and heat. `soft` below 1 lets them ring longer."""
    f = np.clip(np.asarray(f, float), 60, 9000)
    rad = 3.0 / f
    d = (0.13 / rad + 0.0072 * rad ** -1.5) * soft
    pan = r.uniform(-0.8, 0.8, len(f)) if pan is None else np.broadcast_to(pan, f.shape)
    th = (np.clip(pan, -1, 1) + 1) * np.pi / 4
    return _bub(secs(seconds), np.asarray(at, float) * SR, f, np.broadcast_to(np.asarray(a, float), f.shape).copy(), d, r.uniform(0, 1, len(f)) ** 2 * rise * d, np.cos(th), np.sin(th))


def arrivals(rate, seconds, r):
    """Moments of a random stream whose rate per second is given on an even time grid."""
    rate = np.asarray(rate, float)
    if rate.ndim == 0:
        rate = np.full(2, float(rate))
    t = np.linspace(0, seconds, 4000)
    c = np.concatenate([[0], np.cumsum(np.interp(t, np.linspace(0, seconds, len(rate)), rate))]) * (seconds / 4000)
    u = np.sort(r.uniform(0, c[-1], r.poisson(c[-1])))
    return np.interp(u, c[:-1], t)


# ---------- finishing ----------

def narrow(x, loss=1.5, low=180.0):
    """Sets the width so that a phone playing mono loses `loss` dB, and keeps the lowest part in the middle."""
    m, s = x.mean(1), (x[:, 0] - x[:, 1]) / 2
    s = kit.filt(s, "high", low, 1)
    k = kit._k()
    pm, ps = (signal.sosfilt(k, m) ** 2).mean(), (signal.sosfilt(k, s) ** 2).mean()
    s = s * min(1.6, np.sqrt((10 ** (loss / 10) - 1) * pm / (ps + 1e-20)))
    return np.stack([m + s, m - s], 1)


def even(x, over=3.0, keep=0.35):
    """A very slow hand on the fader: only `keep` of the wandering (over `over` seconds) is left."""
    e = (signal.sosfilt(kit._k(), x, axis=0) ** 2).mean(1)
    w = secs(over)
    e = uniform_filter1d(uniform_filter1d(e, w // 2, mode="reflect"), w, mode="reflect")
    return x * ((e / e.mean()) ** (-(1 - keep) / 2))[:, None]


def air(x, seconds=0.7, down=16.0, **k):
    wet = kit.reverb(x, kit.space(seconds, **k))
    out = np.zeros((len(wet), 2))
    out[:len(x)] = x
    g = np.sqrt((x ** 2).sum() / ((wet ** 2).sum() + 1e-20)) * db(-down)
    return out + wet * g


def done(x, target, how=kit.lufs, a=0.01, b=0.01, hp=45.0, peak=-7.0):
    x = kit.filt(np.asarray(x, float), "high", hp, 2)
    x = kit.level(x, target, how, peak)
    return kit.fade(x, a, b)


def bed(x, target, loss=1.5, keep=0.35):
    """Everything a bed needs at the end. x is a second or so longer than BED at both sides."""
    x = narrow(even(x, keep=keep), loss)
    i = (len(x) - secs(BED)) // 2
    return done(x[i:i + secs(BED)], target, b=0.01)


LONG = BED + 3.0


# ---------- beds ----------

def sea_far(r):
    """Open water all round: broad and low, no single wave."""
    x = tex([("rocks", 1.0), ("sand", 0.8), ("river", 0.35)], LONG, r, hush=0.2, speeds=(0.6, 0.88), still=0.35, lanes=1)
    x = churn(x, r, 3.0)
    x = shape(x, tone([(40, -14), (80, -3), (160, 1), (320, 0), (600, -1), (1000, -5), (2000, -12), (4000, -21), (8000, -36), (14000, -60)]))
    x = breathe(x, r, (3, 9), 1.6)
    # crests turning over far out: many, faint, overlapping
    t = arrivals(1.1, LONG, r)
    y = np.zeros_like(x)
    f = churn(tex([("sand", 1.0), ("pebbles", 0.8)], LONG, r, still=0.35, lanes=1), r, 3.5)
    f = shape(f, tone([(150, -20), (400, -4), (900, 0), (1800, -5), (3500, -13), (7000, -30), (14000, -60)]))
    n = np.arange(len(x)) / SR
    e = np.zeros_like(x)
    for a in t:
        w, p, g = r.uniform(0.5, 1.4), r.uniform(-0.8, 0.8), db(r.uniform(-7, 0))
        i, j = secs(max(0, a - 3 * w)), secs(min(LONG, a + 4 * w))
        u = n[i:j] - a
        h = g * np.where(u < 0, np.exp(-(u / (0.6 * w)) ** 2), np.exp(-(u / (1.3 * w)) ** 2))
        e[i:j] += h[:, None] * kit.pan(np.ones(1), p)
    return bed(x / x.std() + 0.42 * f / f.std() * e, -31)


def lap(r):
    """Small water against shell and rock: soft slaps, a gulp of air under them, now and then a run of drops."""
    base = tex([("brook", 0.6), ("rocks", 0.8), ("stream", 0.5)], LONG, r, hush=0.2, speeds=(0.55, 0.79))
    base = shape(base, tone([(60, -20), (150, -6), (300, 0), (600, -2), (1200, -8), (2500, -16), (5000, -27), (10000, -50)]))
    body = tex([("rocks", 1.0), ("pebbles", 0.7), ("brook", 0.5)], LONG, r, hush=0.2, speeds=(0.62, 0.87))
    t = np.arange(len(base)) / SR
    dull, clear = np.zeros_like(base), np.zeros_like(base)
    at, f, a, p = [], [], [], []
    for lane, (gap, size) in enumerate([((0.8, 2.0), 1.0), ((1.1, 2.9), 0.75), ((1.5, 3.7), 0.9)]):
        u = r.uniform(0, 1.5)
        while u < LONG - 0.1:
            g = size * db(r.uniform(-5, 0)); pan = r.uniform(-0.7, 0.7); up, down = r.uniform(0.06, 0.16), r.uniform(0.14, 0.38)
            i, j = secs(max(0, u - 0.5)), secs(min(LONG, u + 2.0))
            v = t[i:j] - u
            h = g * np.where(v < 0, np.exp(-(v / up) ** 2), np.exp(-(np.maximum(v, 0) / down) ** 1.3))[:, None] * kit.pan(np.ones(1), pan)
            dull[i:j] += h
            clear[i:j] += h * h * r.uniform(0.3, 1.0)
            for _ in range(r.poisson(5)):  # the gulp
                at.append(u + r.gamma(2.0, 0.07)); f.append(np.exp(r.normal(np.log(560), 0.38))); a.append(g * r.uniform(0.15, 0.6)); p.append(np.clip(pan + r.normal(0, 0.15), -1, 1))
            for _ in range(r.poisson(3)):  # drops running off
                at.append(u + 0.2 + r.gamma(2.0, 0.16)); f.append(np.exp(r.normal(np.log(1150), 0.3))); a.append(g * r.uniform(0.03, 0.16)); p.append(np.clip(pan + r.normal(0, 0.3), -1, 1))
            u += r.uniform(*gap)
    d = shape(body, tone([(60, -20), (140, -4), (300, 0), (600, -3), (1200, -12), (2500, -24), (6000, -45)]))
    c = shape(body, tone([(200, -20), (500, -4), (1000, 0), (2000, -5), (4000, -15), (8000, -34)]))
    b = kit.filt(bubbles(LONG, np.maximum(0, at), f, a, r, pan=np.array(p), rise=0.12, soft=0.7), "low", 3500, 1)
    x = 0.32 * base / base.std() + 0.55 * d / d.std() * dull + 0.14 * c / c.std() * clear + 1.3 * b
    return bed(air(x, 0.5, 17)[:len(x)], -34, keep=0.4)


def shore(r):
    """The steady wash of a beach behind the single waves: many small ones, some near, most far."""
    x = tex([("sand", 1.0), ("rocks", 0.6), ("pebbles", 0.6)], LONG, r, hush=0.15, speeds=(0.7, 0.95), still=0.4, lanes=1)
    x = churn(x, r, 3.0)
    lo = 1500 * 2 ** (drift(frames(LONG), r, 3.5, 0.35))
    x = shape(x, tone([(40, -16), (90, -5), (200, 0), (500, 0), (1000, -4), (2000, -9), (4000, -15), (8000, -26), (14000, -50)]), low=lo, slope=5)
    x = breathe(x, r, (2.2, 7), 2.0)
    foam = foam_bed(LONG, r, 420, 2000, 0.45)
    foam = shape(foam, tone([(300, -12), (1500, 0), (3000, -1), (6000, -9), (12000, -40)]))
    foam = breathe(foam, r, (2, 5), 2.2)
    return bed(x / x.std() + 0.2 * foam / foam.std(), -28)


def foam_bed(seconds, r, rate, middle, spread):
    t = arrivals(rate, seconds, r)
    f = np.exp(r.normal(np.log(middle), spread, len(t)))
    return bubbles(seconds, t, f, (1000 / f) ** 0.5 * r.gamma(1.2, 1.0, len(t)), r)


def river(r):
    """River Mouth: broad and slow, a deep glide with the small talk of water along the edge."""
    x = tex([("river", 0.45), ("stream", 0.5), ("rocks", 0.7)], LONG, r, hush=0.15, speeds=(0.55, 0.8), lanes=1)
    x = churn(x, r, 2.5, 0.07)
    x = shape(x, tone([(40, -16), (90, -4), (200, 0), (400, 0), (800, -3), (1500, -8), (3000, -16), (6000, -28), (12000, -55)]))
    x = breathe(x, r, (3, 8), 1.5)
    t = tex([("stream", 1.0), ("brook", 0.8)], LONG, r, hush=0, speeds=(0.62, 0.79), still=0.8)
    t = shape(t, tone([(150, -25), (400, -5), (800, 0), (1600, -4), (3000, -12), (6000, -24), (12000, -55)]))
    b = foam_bed(LONG, r, 26, 640, 0.42)
    b = kit.filt(b, "low", 2400, 1)
    x = x / x.std() + 0.5 * breathe(t / t.std(), r, (2, 6), 1.6) + 0.22 * b / b.std()
    return bed(air(x, 0.6, 17)[:len(x)], -29)


def pool(r):
    """Green Pool: a thin fall into still water, a trickle over stone, green air round it."""
    fall = tex([("trickle", 0.8), ("stream", 0.8), ("brook", 0.5)], LONG, r, hush=0.12, speeds=(0.71, 0.94), still=1.0)
    fall = shape(fall, tone([(120, -24), (300, -9), (600, 0), (1200, -1), (2400, -7), (4500, -14), (9000, -32), (14000, -60)]))
    fall = narrow(fall, 0.7) @ np.array([[1.05, 0], [0.12, 0.83]])
    n = arrivals(17, LONG, r)
    f = np.exp(r.triangular(np.log(520), np.log(1000), np.log(2300), len(n)))
    plink = bubbles(LONG, n, f, np.minimum(1.5, r.gamma(1.1, 0.5, len(n))) * (800 / f) ** 0.4, r, pan=np.clip(r.normal(-0.15, 0.35, len(n)), -1, 1), rise=0.14, soft=0.6)
    plink = kit.filt(plink, "low", 3200, 1)
    under = shape(tex([("river", 1.0)], LONG, r, hush=0.5, speeds=(0.55, 0.62)), tone([(60, -18), (150, -3), (300, 0), (600, -7), (1200, -18), (4000, -45)]))
    x = fall / fall.std() + 0.55 * plink / plink.std() + 0.5 * under / under.std()
    return bed(air(x, 1.1, 11, bright=4500.0)[:len(x)], -31, loss=1.4)


def cave(r):
    """Sounding Caves: drops far apart with a long echo, a breath of air, the sea outside."""
    out = tex([("rocks", 1.0), ("sand", 1.0)], LONG, r, hush=0.4, speeds=(0.55, 0.71), still=0.5)
    k = drift(frames(LONG), r, 5.0, 1.8)
    out = shape(out, tone([(50, -16), (100, -4), (200, 0), (400, -1), (800, -7), (1600, -17), (3200, -32), (8000, -60)]), env=db(k))
    near = out
    out = kit.reverb(out, kit.space(3.2, low=1.1, high=0.4, bright=2500.0, seed=21))[secs(0.5):][:secs(LONG)]
    out = out / out.std() + 0.6 * near / near.std()
    a = tex([("open", 1.0)], LONG, r, hush=0.6, speeds=(0.62, 0.79), still=0.6)
    a = breathe(shape(a, tone([(80, -22), (200, -7), (400, 0), (800, -2), (1600, -9), (3200, -20), (8000, -48)])), r, (4, 9), 1.5)
    x = 0.8 * out / out.std() + 0.45 * a / a.std()
    # drops: every one a small tuned bubble, sometimes a second one just after it
    at, f, g, p = [], [], [], []
    u = 0.8
    scale = [72, 74, 76, 79, 81, 84, 86, 88]
    last = 0
    while u < LONG - 0.5:
        m = scale[r.integers(len(scale))]
        if m == last:
            m = scale[(scale.index(m) + 3) % len(scale)]
        last = m
        l, q = r.uniform(0.55, 1.0), r.uniform(-0.75, 0.75)
        at.append(u); f.append(kit.hz(m)); g.append(l); p.append(q)
        if r.random() < 0.35:
            at.append(u + r.uniform(0.11, 0.24)); f.append(kit.hz(m + r.choice([-5, 7, 12]))) ; g.append(l * 0.35); p.append(q)
        u += r.uniform(2.0, 6.2)
    drip = bubbles(LONG, at, f, g, r, pan=np.array(p), rise=0.03, soft=0.35)
    drip = kit.filt(drip, "low", 3500, 1)
    wet = kit.reverb(drip, kit.space(3.6, low=1.1, high=0.45, bright=4000.0, pre=0.045, seed=33))[:len(drip)]
    wet *= np.abs(drip).max() / np.abs(wet).max()
    d = drip + 0.6 * wet
    x = x / x.std() + d / np.abs(d).max() * 11.0
    return bed(x, -34, keep=0.35)


def patter(seconds, r, rate, low, high, length, sizes=1.0):
    """Drops landing on something soft: short dull taps, each its own pitch, size and place."""
    n = secs(seconds)
    y = np.zeros((n, 2))
    kinds = []
    for i in range(48):
        f = np.exp(r.uniform(np.log(low), np.log(high)))
        m = secs(length * r.uniform(0.6, 1.6))
        t = np.arange(m) / SR
        w = kit.filt(np.concatenate([r.standard_normal(m), np.zeros(200)]), "band", (f * 0.6, f * 1.6), 1)[:m]
        w = w / (np.abs(w).max() + 1e-9) * 0.6 + 0.5 * np.sin(2 * np.pi * f * t * (1 - 0.15 * t / t[-1]))
        kinds.append(kit.fade(w * np.exp(-t / (length * 0.22 * r.uniform(0.7, 1.4))) * (1 - np.exp(-t / 0.0012)), 0.0005, length * 0.2) * (low / f) ** 0.25)
    for t in arrivals(rate, seconds, r):
        w = kinds[r.integers(48)]
        i = int(t * SR)
        if i + len(w) < n:
            y[i:i + len(w)] += kit.pan(w * min(3.5, r.gamma(1.0, sizes)), r.uniform(-0.85, 0.85))
    return y


def rain(r):
    """Light rain on leaves and sand: single drops still to be told apart."""
    a = tex([("canopy", 1.0), ("leaves", 0.7)], LONG, r, hush=0, speeds=(0.71, 0.94), still=0.8)
    a = breathe(shape(a, tone([(100, -22), (250, -8), (500, -1), (1000, 0), (2000, -4), (4000, -11), (8000, -23), (14000, -45)])), r, (3, 8), 1.3)
    p = patter(LONG, r, 55, 420, 1900, 0.03)
    s = patter(LONG, r, 160, 900, 3200, 0.014)
    x = a / a.std() + 0.75 * p / p.std() + 0.4 * s / s.std()
    return bed(kit.filt(air(x, 0.6, 15)[:len(x)], "low", 8500, 1), -31)


def rain_full(r):
    """Steady rain, wide and soft."""
    a = tex([("canopy", 1.0), ("steady", 0.7), ("leaves", 0.5)], LONG, r, hush=0.35, speeds=(0.62, 0.87), still=0.6)
    a = breathe(shape(a, tone([(50, -18), (120, -7), (300, -1), (600, 0), (1200, -2), (2400, -7), (4800, -14), (9000, -26), (14000, -48)])), r, (3, 8), 1.3)
    p = patter(LONG, r, 170, 320, 1500, 0.035)
    s = patter(LONG, r, 420, 900, 2800, 0.014)
    x = a / a.std() + 0.45 * p / p.std() + 0.3 * s / s.std()
    return bed(kit.filt(air(x, 0.6, 15)[:len(x)], "low", 8000, 1), -27)


def rain_roof(r):
    """Under a tarp or a hut roof: dull drumming close above, the rain itself outside."""
    a = tex([("cabin", 1.0), ("tent", 0.6), ("deck", 0.4)], LONG, r, hush=0.2, speeds=(0.79, 1), still=0.7)
    a = breathe(shape(a, tone([(50, -14), (110, -3), (220, 0), (450, 0), (900, -5), (1800, -13), (3600, -23), (8000, -42)])), r, (3, 8), 1.2)
    p = patter(LONG, r, 90, 230, 850, 0.06)
    q = patter(LONG, r, 60, 700, 1700, 0.03)
    x = a / a.std() + 0.7 * p / p.std() + 0.25 * q / q.std()
    return bed(air(x, 0.35, 12, bright=3000.0)[:len(x)], -29)


def wind(r):
    """A low breath of air. Broad and moving, so nothing can whistle."""
    x = tex([("open", 1.0), ("corridor", 0.3)], LONG, r, hush=0.3, speeds=(0.7, 0.95), still=0.45, lanes=1)
    x = churn(x, r, 2.0, 0.09)
    k = drift(frames(LONG), r, 2.2, 1.0)
    lo = 620 * 2 ** (0.45 * k)
    x = shape(x, tone([(40, -14), (90, -4), (200, 0), (400, 0), (800, -2), (1600, -5), (3200, -12), (8000, -30), (14000, -50)]), env=db(1.3 * k), low=lo, slope=7)
    x = breathe(x, r, (2, 5), 1.0)
    return bed(even(x, 2.0, 0.5), -32, keep=0.2)


def wind_grass(r):
    """Grass Shoulder: dry stalks brushing past each other in a light wind."""
    a = tex([("corn", 1.0)], LONG, r, hush=0, speeds=(0.62, 0.87), still=1.2)
    k = drift(frames(LONG), r, 2.4, 1.0)
    a = shape(a, tone([(150, -25), (400, -11), (900, -3), (1800, 0), (3000, -3), (5000, -9), (9000, -22), (14000, -45)]), env=db(2.0 * k), low=2600 * 2 ** (0.4 * k), slope=8)
    b = wind_low(LONG, r, k)
    s = patter(LONG, r, 34, 1100, 3000, 0.022)
    x = 0.62 * a / a.std() + b / b.std() + 0.13 * s / s.std()
    return bed(x, -33, keep=0.25)


def wind_low(seconds, r, k):
    b = tex([("open", 1.0)], seconds, r, hush=0.6, speeds=(0.71, 0.87), still=0.3)
    return shape(b, tone([(50, -14), (120, -3), (250, 0), (500, -1), (1000, -7), (2000, -16), (5000, -36)]), env=db(1.5 * np.asarray(k)))


def ice(r):
    """Iceberg: cold air, the tick and fizz of old ice letting go of its air, all very small."""
    x = tex([("open", 1.0)], LONG, r, hush=0.7, speeds=(0.79, 0.94), still=0.3)
    k = drift(frames(LONG), r, 4.0, 1.0)
    x = shape(x, tone([(70, -20), (160, -6), (350, 0), (700, -1), (1400, -6), (2800, -14), (6000, -30), (12000, -55)]), env=db(1.4 * k))
    x = x / x.std()
    # fizz: bubbles of old air, tiny and thin, in small flurries
    rate = 60 * db(2 * drift(3000, r, 0.25 * 8, 2.0))
    t = arrivals(rate, LONG, r)
    f = np.exp(r.normal(np.log(2500), 0.3, len(t)))
    fizz = bubbles(LONG, t, f, r.gamma(0.8, 1.0, len(t)), r, soft=0.8)
    x += 0.26 * fizz / fizz.std()
    # ticks: pieces of the ice recordings, softened, far apart
    bits = []
    for name in ("icecrack", "cubes"):
        for sp in (0.71, 0.87, 1.0):
            y = src(name, sp).mean(1)
            e = np.abs(y); on = [i for i in range(400, len(y) - 2600, 300) if e[i:i + 100].max() > 0.35 * e.max() and e[i - 300:i].max() < 0.5 * e[i:i + 100].max()]
            for i in on[:6]:
                b = kit.fade(y[i - 60:i + 2400], 0.0012, 0.035)
                bits.append(kit.filt(b, "low", 3800, 2) / (np.abs(b).max() + 1e-9))
    tick = np.zeros_like(x)
    for t in arrivals(1.3, LONG - 0.3, r):
        b = bits[r.integers(len(bits))]
        kit.put(tick, kit.pan(b, r.uniform(-0.8, 0.8)), t, r.uniform(0.25, 1.0) ** 1.5)
    x += 1.8 * air(tick, 1.4, 6, bright=4500.0)[:len(x)]
    return bed(x, -37, keep=0.5)


def under(r):
    """Deep water: a dark, slow weight, with a few round bubbles going up."""
    x = tex([("deep", 1.0), ("river", 0.3)], LONG, r, hush=0.4, speeds=(0.55, 0.71), still=0.6)
    x = breathe(shape(x, tone([(40, -10), (90, 0), (200, 0), (400, -2), (800, -10), (1600, -24), (4000, -50)])), r, (4, 9), 1.8)
    n = arrivals(3.0, LONG, r)
    b = bubbles(LONG, n, np.exp(r.normal(np.log(420), 0.3, len(n))), r.gamma(1.0, 1.0, len(n)), r, rise=0.2, soft=0.5)
    x = x / x.std() + 0.22 * b / b.std()
    return bed(kit.filt(air(x, 1.8, 10, bright=1500.0)[:len(x)], "low", 2200, 3), -34)


# ---------- single waves ----------

def hump(t, at, up, down, power=1.0):
    """Rises like a swell to `at` over about `up` seconds and dies away with `down`. No corner anywhere."""
    a = 1 / (1 + np.exp(-(t - at + up * 0.5) / (up * 0.17)))
    v = np.maximum(0, t - at + up * 0.3)
    return a * np.exp(-(v / down) ** power)


def breaker(r, seconds, tb, up=0.8, wash=1.7, open_to=3000.0, roll=-7.0, foam=-6.0, foam_hz=(2600, 1300), foam_life=2.0, foam_late=0.9, retreat=-17.0,
            stones=None, side=0.0, second=1.5, again=None, sources=(("sand", 1.0), ("rocks", 0.6), ("pebbles", 0.4)), slosh=None, lumps=4):
    """One wave, as it happens: the swell leans in, turns over, washes up and outward, and draws back while its foam sinks into the sand."""
    n = secs(seconds)
    nf = frames(seconds)
    tf = np.linspace(-NF / 2 / SR, seconds + NF / 2 / SR, nf)
    t = np.arange(n) / SR
    X = lambda sh, **k: tex(list(sh), seconds, r, hush=0.15, speeds=(0.7, 0.95), still=0.3, **k)
    X = lambda sh, X=X, **k: churn(X(sh, **k), r, 3.0)
    # the roll: comes up long before the break
    sw = np.clip(tf / tb, 0, 1) ** 2.4 * np.where(tf < tb, 1, 0) + np.where(tf >= tb, np.exp(-np.maximum(0, tf - tb) / 1.5), 0)
    sw = gaussian_filter1d(sw, 0.12 * SR / HOP)
    a = shape(X(sources), tone([(45, -16), (90, -2), (180, 0), (350, -1), (700, -9), (1400, -20), (4000, -45)]), env=sw, low=240 + 420 * sw)
    # the break: the spectrum opens upward; the lip falls in several places, not all at once
    e = hump(tf, tb, up, wash, 1.15)
    place = np.full(nf, side)
    lump = np.zeros(nf)
    for i in range(lumps):
        d = r.uniform(-0.25, second) if i else 0.0
        lump += db(r.uniform(-9, -2)) * hump(tf, tb + d, up * r.uniform(0.5, 0.9), r.uniform(0.35, 0.8))
    e = 0.72 * e + 0.45 * lump
    if again:  # a second wave close behind the first: (seconds later, dB)
        e = e + db(again[1]) * hump(tf, tb + again[0], up * 1.2, wash * 0.9, 1.15)
    e *= db(gaussian_filter1d(r.standard_normal(nf), 0.05 * SR / HOP) * 2.2 * np.sqrt(0.05 * SR / HOP))
    lo = 380 + open_to * hump(tf, tb + 0.35, up * 1.4, 1.5, 1.0)
    if again:
        lo = np.maximum(lo, 380 + 0.85 * open_to * hump(tf, tb + again[0] + 0.35, up * 1.4, 1.5, 1.0))
    lo2 = 380 + open_to * hump(tf, tb + 0.7, up * 1.5, 1.8, 1.0)
    col = tone([(60, -20), (140, -6), (300, 0), (700, 0), (1400, -4), (2800, -8), (5600, -15), (11000, -34)])
    b0 = shape(X(sources), col, env=e, low=lo, slope=9)
    late = np.interp(tf - r.uniform(0.25, 0.5), tf, e)
    b1 = shape(X(sources), col, env=late * (1 - np.exp(-np.maximum(0, tf - tb) / 0.8)), low=lo2, slope=9)
    b = b0 / 0.5 + 1.1 * b1 / 0.5
    # foam: bubbles by the thousand, fewer and larger as it sinks away
    fe = hump(t[::100], tb + foam_late, 1.3, foam_life, 1.0)
    if again:
        fe = fe + 0.8 * db(again[1]) * hump(t[::100], tb + again[0] + foam_late, 1.3, foam_life, 1.0)
    fe = fe * np.clip((t[::100] - tb - 0.1) / 0.5, 0, 1) * np.clip((seconds - 0.5 - t[::100]) / 1.5, 0, 1)
    at = arrivals(4200 * fe ** 1.25, seconds, r)
    age = np.clip((at - tb - foam_late * 0.5) / (foam_life * 1.6), 0, 1)
    mid = foam_hz[0] * (foam_hz[1] / foam_hz[0]) ** age
    f = mid * np.exp(r.normal(0, 0.42, len(at)))
    travel = np.clip(side + (r.uniform(-1, 1, len(at))) * (0.35 + 0.65 * age), -1, 1)
    fo = bubbles(seconds, at, f, np.minimum(1.6, (1500 / f) ** 0.5) * np.minimum(3, r.gamma(1.1, 1.0, len(at))) * (1 - 0.6 * age), r, pan=travel)
    fo = kit.filt(kit.filt(fo, "low", 5200, 2), "high", 500, 1)
    # the retreat: water running back through the sand, darker and darker
    back = tb + (again[0] if again else 0) + foam_life * 1.35 + r.uniform(0.2, 0.6)
    re = np.exp(-((tf - back) / np.where(tf < back, 1.0, 1.5)) ** 2)
    c = shape(X((("brook", 0.8), ("pebbles", 0.8), ("stream", 0.5))), tone([(150, -18), (400, -3), (900, 0), (1800, -4), (3600, -12), (9000, -36)]), env=re, low=2300 * np.exp(-np.maximum(0, tf - tb) / 4.0) + 350)
    # every part is set against the loudest second of the break, in LUFS, so the balance is the same for every take
    ref = kit.loudest(b, 1.0)
    rel = lambda y, d: y * db(ref + d - kit.loudest(y, 1.0))
    x = b + rel(a, roll) + rel(fo, foam) + rel(c, retreat)
    if stones is not None:
        # pebbles turning over each other as the water pulls: many small knocks, thinning out
        rate = np.clip((t[::200] - tb) / 0.6, 0, 1) * (130 * np.interp(t[::200], tf, re) ** 1.7 + 45 * np.interp(t[::200], tf, e))
        k = pebble_run(seconds, r, rate, side)
        x += rel(k, stones)
    if slosh is not None:
        u = tb + r.uniform(0.9, 1.4)
        m = 26
        q = u + r.gamma(2.2, 0.28, m)
        z = bubbles(seconds, q, np.exp(r.normal(np.log(520), 0.38, m)), r.uniform(0.1, 0.5, m) * np.exp(-(q - u) / 1.2), r, pan=np.clip(-side + r.normal(0, 0.25, m), -1, 1), soft=0.7)
        x += rel(z, slosh)
    # leans to its side at first, opens out as the wash spreads
    w = np.interp(t, [0, tb - 0.4, tb + 1.3, seconds], [0.45, 0.4, 1.0, 1.0])
    m, s = x.mean(1), (x[:, 0] - x[:, 1]) / 2
    pn = side * (1 - 0.75 * np.clip((t - tb) / 1.6, 0, 1))
    g = (pn + 1) * np.pi / 4
    y = np.stack([(m + s * w) * np.cos(g), (m - s * w) * np.sin(g)], 1) * np.sqrt(2)
    return y


def pebble_run(seconds, r, rate, side):
    """Small round stones: a dull clack of two or three short modes each, plus bits of the gravel recording."""
    n = secs(seconds)
    y = np.zeros((n, 2))
    kinds = []
    for i in range(40):
        f = np.exp(r.uniform(np.log(750), np.log(2100)))
        k = kit.ring([(f, 1.0, 0.030), (f * r.uniform(1.5, 1.75), 0.5, 0.02), (f * r.uniform(2.2, 2.6), 0.22, 0.012)], 0.05, i + 5)
        kinds.append(k)
    g = src("stones", 0.79).mean(1)
    for i in range(12):
        s = r.integers(0, len(g) - 2300)
        k = kit.fade(g[s:s + 2200], 0.003, 0.03)
        kinds.append(0.9 * k / (np.abs(k).max() + 1e-9))
    for t in arrivals(rate, seconds, r):
        k = kinds[r.integers(len(kinds))]
        i = int(t * SR)
        if i + len(k) < n:
            y[i:i + len(k)] += kit.pan(k, np.clip(side + r.normal(0, 0.45), -1, 1)) * min(2.5, r.gamma(0.9, 0.7))
    return kit.filt(y, "low", 3200, 2)


def end_wave(x, target, loss=1.2, tail=1.8, start=0.6, space=0.8, down=16.0):
    x = narrow(air(x, space, down), loss, 160)
    return trim(done(x, target, kit.loudest, start, 0.3), tail)


def trim(x, tail):
    """Cuts where it has truly gone, with a long way out, and leaves little nothing before it."""
    e = np.sqrt(np.maximum(0, uniform_filter1d((x ** 2).mean(1), secs(0.1))))
    last = np.nonzero(e > db(-68))[0]
    k = min(len(x), last[-1] + secs(0.2))
    return kit.fade(x[max(0, last[0] - secs(0.15)):k], 0.15, tail)


# Every take is a wave of its own: before the break, rise, wash, how far it opens (hertz), foam (dB, seconds), side, loudness against the target, a second one behind it.
WAVES = [
    (2.6, 0.9, 1.6, 2800, -6, 1.9, -0.35, 0.0, None),
    (1.7, 0.55, 1.0, 3300, -5, 1.3, 0.30, -2.5, None),
    (2.4, 0.9, 1.3, 2500, -6, 1.8, 0.05, -0.7, (2.5, -1.5)),
    (4.0, 1.8, 1.9, 1500, -9, 1.6, -0.15, -2.0, None),
    (3.2, 1.1, 2.4, 3200, -4, 3.0, 0.40, 0.0, None),
    (1.9, 0.8, 0.9, 2200, -2, 2.6, -0.45, -3.0, None),
    (3.0, 1.4, 1.5, 2000, -7, 2.0, 0.15, -1.0, (3.3, 0.5)),
    (2.2, 0.6, 1.9, 3600, -7, 1.5, 0.00, -1.5, (1.4, -4.0)),
]
HOMES = [
    (2.8, 1.3, 1.5, 1400, -12, 1.5, 0.30, 0.0, None),
    (1.8, 0.8, 0.9, 1700, -11, 1.1, -0.35, -1.5, None),
    (3.9, 2.1, 2.2, 950, -15, 1.6, 0.10, -0.5, None),
    (2.4, 1.1, 1.1, 1300, -12, 1.4, -0.10, -2.0, (2.4, 0.0)),
    (2.6, 1.0, 2.5, 1600, -10, 2.3, 0.40, 0.0, None),
    (3.3, 1.6, 1.3, 1100, -13, 1.4, -0.20, -1.0, (3.4, -2.0)),
    (2.0, 1.2, 1.7, 1900, -9, 1.9, 0.00, -2.2, None),
]
COVES = [
    (1.6, 0.6, 1.1, 2700, -7, 1.3, -0.30, 0.0, None),
    (1.2, 0.38, 0.7, 3100, -7, 0.9, 0.35, -1.5, None),
    (1.7, 0.6, 0.9, 2400, -7, 1.3, 0.00, -0.5, (1.9, -1.0)),
    (2.5, 1.1, 1.4, 1800, -9, 1.3, 0.20, -2.2, None),
    (1.8, 0.7, 1.9, 2900, -5, 2.2, -0.45, 0.0, None),
    (1.3, 0.5, 0.8, 2100, -4, 1.7, 0.10, -1.0, (1.2, -3.0)),
    (2.1, 0.9, 1.0, 2300, -8, 1.1, -0.15, -2.0, (2.8, 0.5)),
]


def one_of(r, kind, rest, **more):
    """Breaks one wave from a line of such a list; `rest` is how long it goes on after the break and its wash."""
    tb, up, wash, to, foam, life, side, _, again = kind
    j = lambda v: v * r.uniform(0.94, 1.06)
    return breaker(r, tb + 0.6 + (again[0] if again else 0) + wash * 1.6 + life * 1.3 + rest, tb + 0.6, up=j(up), wash=j(wash), open_to=j(to), foam=foam, foam_life=j(life), side=side, again=again, **more)


def wave(r, i):
    """Long Sand: wide and gentle."""
    k = WAVES[i % 8]
    return end_wave(one_of(r, k, 0.9, foam_late=r.uniform(0.7, 1.1), lumps=r.integers(3, 6)), -25 + k[7])


def wave_home(r, i):
    """From the crab's back: rounder, further down, with a gulp against the shell."""
    k = HOMES[i % 7]
    x = one_of(r, k, 1.8, foam_hz=(1900, 1000), foam_late=1.0, retreat=-19, roll=-6, sources=(("rocks", 1.0), ("sand", 0.6)), slosh=[-15, -11, -18, -14, -16, -12, -13][i % 7], lumps=3)
    return end_wave(x, -29 + k[7])


def wave_cove(r, i):
    """Washing Cove: a small quick wave that turns the pebbles over as it leaves."""
    k = COVES[i % 7]
    x = one_of(r, k, 2.2, foam_hz=(2300, 1300), foam_late=0.55, stones=[-13, -11, -14, -15, -12, -10, -13][i % 7], retreat=-15, roll=-10, sources=(("pebbles", 1.0), ("rocks", 0.5)), lumps=3)
    return end_wave(x, -25.5 + k[7], tail=1.5)


def wave_cave(r, i):
    """Outside a cave: the water closes the mouth with a soft boom, and the rock answers."""
    tb, up, wash, to, boom_db, side, level, again = [(2.0, 0.42, 0.7, 1500, -2, -0.25, 0, None), (1.6, 0.3, 0.5, 1900, 0, 0.25, -1.0, None), (3.0, 0.8, 1.2, 1000, -5, 0.0, -0.5, None),
                                                     (1.8, 0.5, 0.7, 1300, -3, -0.4, -1.5, (1.9, -2)), (2.4, 0.4, 1.5, 1700, -4, 0.35, 0, None), (1.7, 0.6, 0.6, 1200, -1, 0.1, -2.0, (2.7, 0.5))][i % 6]
    s = tb + 4.0 + wash * 1.5 + (again[0] if again else 0)
    x = breaker(r, s, tb, up=up, wash=wash, open_to=to, roll=-5, foam=-13, foam_hz=(1800, 1000), foam_life=0.7 + 0.5 * wash, foam_late=0.5, retreat=-20, side=side, again=again, sources=(("rocks", 1.0), ("sand", 0.5)), lumps=2)
    n = secs(s)
    t = np.arange(n) / SR - tb
    f = r.uniform(82, 104)
    v = np.maximum(t, 0)
    boom = np.zeros(n)
    for k, a, d in ((1.0, 0.8, 0.20), (1.62, 0.6, 0.17), (2.7, 0.55, 0.14), (4.1, 0.4, 0.11)):  # air shut in by the wave: a low knock with a few soft modes
        boom += a * np.sin(2 * np.pi * f * k * (v + 0.012 * np.exp(-v / 0.08)) + r.uniform(0, 0.5)) * np.exp(-v / d)
    puff = kit.filt(kit.filt(r.standard_normal(n), "low", 420, 2), "high", 70, 2)
    boom += 1.5 * puff / puff.std() * np.exp(-(v / 0.32) ** 1.2)
    boom *= np.where(t > 0, 1 - np.exp(-v / 0.03), 0)
    boom = kit.stereo(boom)
    x += boom * db(kit.loudest(x) + boom_db - kit.loudest(boom))
    x = kit.filt(x, "low", 2600, 1)
    wet = kit.reverb(x, kit.space(3.2, low=0.62, high=0.42, bright=2300.0, pre=0.06, seed=51))
    wet *= np.sqrt((x ** 2).sum() / (wet ** 2).sum())
    y = 0.75 * wet
    y[:n] += 0.8 * x
    return end_wave(y, -27 + level, tail=2.4, space=0.5, down=30)


# ---------- wind, single ----------

def gust_env(nf, seconds, r, peak):
    t = np.linspace(0, seconds, nf)
    e = np.exp(-(np.abs(t - peak) / np.where(t < peak, peak * 0.52, (seconds - peak) * 0.42)) ** 2)
    flutter = gaussian_filter1d(r.standard_normal(nf), 0.13 * SR / HOP); flutter /= flutter.std()
    slow = gaussian_filter1d(r.standard_normal(nf), 0.45 * SR / HOP); slow /= slow.std()
    return e * db(1.3 * flutter + 1.8 * slow)


def gust(r, i):
    """A breath of wind through leaves: it brightens as it strengthens."""
    s = [8.6, 10.8, 7.4, 9.8, 11.4, 8.0, 10.2][i % 7]
    nf = frames(s)
    e = gust_env(nf, s, r, s * [0.42, 0.55, 0.33, 0.48, 0.38, 0.6, 0.45][i % 7])
    a = tex([("open", 1.0), ("corridor", 0.3)], s, r, hush=0.5, speeds=(0.79, 0.94), still=0.3)
    a = shape(a, tone([(50, -14), (120, -3), (250, 0), (500, 0), (1000, -5), (2000, -13), (5000, -30)]), env=e, low=350 + 1100 * e, slope=9)
    l = np.interp(np.arange(nf) - 0.25 * SR / HOP, np.arange(nf), e) ** 1.5
    b = tex([("corn", 1.0), ("leaves", 0.25)], s, r, hush=0.1, speeds=(0.62, 0.87), still=0.5)
    b = shape(b, tone([(200, -20), (500, -7), (1100, 0), (2200, -2), (4000, -8), (7000, -20), (13000, -45)]), env=l, low=900 + 2300 * l, slope=9)
    x = a + r.uniform(0.62, 0.85) * b
    return sway(x, r, i, -28 - [0, 1.5, 0.5, 2, 0, 2.5, 1][i % 7])


def gust_grass(r, i):
    """The same breath over dry grass: thinner, quicker, stalks ticking."""
    s = [8.0, 10.0, 7.2, 9.2, 10.6, 7.8][i % 6]
    nf = frames(s)
    e = gust_env(nf, s, r, s * [0.4, 0.55, 0.3, 0.36, 0.5, 0.6][i % 6])
    a = wind_low(s, r, np.zeros(nf))
    a = shape(a, np.ones(len(FR)), env=e, low=300 + 900 * e, slope=9)
    b = tex([("corn", 1.0)], s, r, hush=0, speeds=(0.71, 0.94), still=0.5)
    b = shape(b, tone([(250, -22), (700, -7), (1400, 0), (2600, -2), (4500, -8), (8000, -20), (13000, -45)]), env=e ** 1.4, low=1000 + 2600 * e, slope=9)
    k = patter(s, r, 85 * e[::4] ** 2.4, 1000, 2700, 0.02)
    x = 0.8 * a / a.std() + 0.8 * b / b.std() + 0.13 * k / k.std()
    return sway(x, r, i, -29 - [0, 1.5, 0.5, 2, 0, 1][i % 6])


def sway(x, r, i, target):
    n = len(x)
    d = 1 if i % 2 else -1
    p = np.interp(np.arange(n), [0, n], [-0.45 * d, 0.45 * d])  # it passes over
    x = narrow(air(x, 0.6, 18), 1.4)
    g = (np.interp(np.arange(len(x)), np.arange(n), p) + 1) * np.pi / 4
    x = x * np.stack([np.cos(g), np.sin(g)], 1) * np.sqrt(2)
    return trim(done(x, target, kit.loudest, 0.8, 0.5), 1.4)


def drops(r, i):
    """One heavy drop off a leaf after rain: a dull tap, then the round note of the water it falls into."""
    m = [79, 76, 84, 74, 81, 72][i % 6]
    s = 0.62
    f = float(kit.hz(m))
    late = [0.009, 0.022, 0.014, 0.030, 0.006, 0.018][i % 6]  # the air closes a moment after the drop has struck
    y = bubbles(s, [late], [f], [1.0], r, pan=0.0, rise=0.05, soft=[0.6, 0.75, 0.5, 0.65, 0.8, 0.55][i % 6])
    y += bubbles(s, [late + [0.03, 0.09, 0.05, 0.14, 0.07, 0.04][i % 6]], [f * [1.5, 2.0, 1.5, 1.334, 1.5, 2.0][i % 6]], [[0.2, 0.45, 0.15, 0.3, 0.12, 0.5][i % 6]], r, pan=0.1, rise=0.08, soft=0.8)
    n = secs(0.03)
    t = np.arange(n) / SR
    tap = kit.filt(r.standard_normal(n), "band", (350, 1500), 1) * np.exp(-t / 0.005) * (1 - np.exp(-t / 0.0008))
    y[:n] += kit.stereo(tap / np.abs(tap).max() * [0.45, 0.6, 0.35, 0.8, 0.5, 0.7][i % 6])
    q = [0.07, 0.16, 0.05, 0.1, 0.13, 0.08][i % 6] + r.gamma(2, 0.03, 4)  # what it throws up
    y += bubbles(s, q, kit.hz(r.choice([84, 86, 88, 91, 93], 4)), r.uniform(0.02, 0.07, 4), r)
    y = kit.pan(y, [-0.3, 0.25, 0.0, 0.4, -0.15, 0.1][i % 6])
    y = air(kit.filt(y, "low", 4200, 1), 0.8, 15, bright=4500.0)[:secs(0.75)]
    y = kit.filt(y, "high", 150, 1)
    return kit.fade(kit.level(y, -26, kit.loudest, -7.0), 0.0005, 0.25)


def thunder(r, i):
    """Far away, over the sea: a long soft roll in several swells, no crack at all."""
    s = 13.0
    nf = frames(s)
    t = np.linspace(0, s, nf)
    e = np.zeros(nf)
    u = r.uniform(2.2, 3.2)
    g = r.uniform(0.3, 0.6)
    while u < [8.0, 7.0, 9.0, 6.6][i % 4]:
        w = r.uniform(0.35, 0.8)
        e += g * np.where(t < u, np.exp(-((t - u) / w) ** 2), np.exp(-np.maximum(0, t - u) / (w * 1.2)))
        g = np.clip(g * r.uniform(0.45, 1.5), 0.15, 1.0) if u > 3.6 else 1.0
        u += r.uniform(0.9, 1.9)
    fl = gaussian_filter1d(r.standard_normal(nf), 0.06 * SR / HOP); fl /= fl.std()
    e = gaussian_filter1d(e / e.max(), 0.07 * SR / HOP) * db(2.2 * fl) * np.clip(([11.6, 10.6, 12.4, 11.0][i % 4] - t) / 6.0, 0, 1) ** 1.6 * np.clip(t / 1.8, 0, 1) ** 1.5
    x = tex([("rumble", 1.0), ("storm", 0.8)], s, r, hush=0.6, speeds=(0.87, 1), still=0.5)
    x = shape(x, tone([(40, -6), (80, 0), (160, 0), (320, -1), (600, -5), (1100, -17), (2500, -44)]), env=e, low=np.interp(t, [0, s], [900, 330]), slope=8)
    x = narrow(air(x, 2.6, 9, bright=900.0), 1.0, 160)
    return trim(done(x[:secs(12.4)], -27, kit.loudest, 0.3, 2.0, hp=50), 2.5)


# ---------- what there is ----------

BEDS = {
    "sea_far": (sea_far, ["rocks", "sand", "river", "pebbles"]), "lap": (lap, ["brook", "rocks", "stream", "pebbles"]), "shore": (shore, ["sand", "rocks", "pebbles"]),
    "river": (river, ["river", "stream", "rocks", "brook"]), "pool": (pool, ["trickle", "stream", "brook", "river"]), "cave": (cave, ["rocks", "sand", "open"]),
    "rain": (rain, ["canopy", "leaves"]), "rain_full": (rain_full, ["canopy", "steady", "leaves"]), "rain_roof": (rain_roof, ["cabin", "tent", "deck"]),
    "wind": (wind, ["open", "corridor"]), "wind_grass": (wind_grass, ["corn", "open"]), "ice": (ice, ["open", "icecrack", "cubes"]), "under": (under, ["deep", "river"]),
}
# takes, seconds between two (start to start), recordings
SWELLS = {
    "wave": (wave, 8, [8, 16], ["sand", "rocks", "pebbles", "brook", "stream"]), "wave_home": (wave_home, 7, [12, 26], ["rocks", "sand", "brook", "pebbles", "stream"]),
    "wave_cove": (wave_cove, 7, [8, 15], ["pebbles", "rocks", "brook", "stream", "stones"]), "wave_cave": (wave_cave, 6, [12, 26], ["rocks", "sand", "brook", "pebbles", "stream"]),
    "gust": (gust, 7, [16, 45], ["open", "corridor", "corn", "leaves"]), "gust_grass": (gust_grass, 6, [12, 32], ["corn", "open"]),
    "drops": (drops, 6, [3, 11], []), "thunder": (thunder, 4, [50, 160], ["rumble", "storm"]),
}
# Beds lie well under the single waves: it is the coming and going that rests the ear, not a steady rush.
PLACES = {
    "sea": {"beds": {"sea_far": 0.62, "lap": 0.75}, "swells": {"wave_home": 1.0}},
    "long_sand": {"beds": {"shore": 0.5, "sea_far": 0.3}, "swells": {"wave": 1.0}},
    "river_mouth": {"beds": {"river": 0.85, "shore": 0.2}, "swells": {"wave_home": 0.7, "gust": 0.4}},
    "green_pool": {"beds": {"pool": 0.95}, "swells": {"gust": 0.6}},
    "grass_shoulder": {"beds": {"wind_grass": 0.75, "sea_far": 0.3}, "swells": {"gust_grass": 1.0}},
    "sounding_caves": {"beds": {"cave": 1.0}, "swells": {"wave_cave": 0.95}},
    "washing_cove": {"beds": {"shore": 0.4, "lap": 0.75}, "swells": {"wave_cove": 1.0}},
    "iceberg": {"beds": {"ice": 1.0, "sea_far": 0.3, "lap": 0.35}, "swells": {"wave_home": 0.45}},
}


def seed(name, i=0):
    return np.random.default_rng([sum(ord(c) * 31 ** k for k, c in enumerate(name)) % 2 ** 31, i])


def render(name):
    if name in BEDS:
        kit.save(os.path.join(OUT, name + ".ogg"), BEDS[name][0](seed(name)), quality=0.25)
    else:
        f, n, _, _ = SWELLS[name]
        for old in glob.glob(os.path.join(OUT, name + "_[0-9]*.ogg")):
            os.remove(old)
        for i in range(n):
            kit.save(os.path.join(OUT, "%s_%d.ogg" % (name, i + 1)), f(seed(name, i), i), quality=0.25)


def table():
    t = {"beds": {n: {"file": n + ".ogg", "db": 0} for n in BEDS},
         "swells": {n: {"files": v[1], "db": 0, "every": v[2]} for n, v in SWELLS.items()},
         "places": PLACES,
         "from": {n: [CREDIT[s] for s in v[-1]] for n, v in list(BEDS.items()) + list(SWELLS.items())}}
    with open(TABLE, "w") as f:
        json.dump(t, f, indent=1)
        f.write("\n")


# ---------- proof ----------

def check(names):
    for n in names:
        if n in BEDS:
            p = os.path.join(OUT, n + ".ogg")
            x = kit.load(p)
            m = kit.measure(x)
            w = [kit.lufs(x[i:i + secs(3)]) for i in range(0, len(x) - secs(3) + 1, secs(1.5))]
            print("%-10s %5.1fs %4dKB lufs %.1f peak %.1f spread3s %.1f mono-%.1f phone %.1f centre %d click %.1f repeat %.2f (chance %.2f) | %s" % (
                n, m["seconds"], os.path.getsize(p) // 1024, m["lufs"], m["peak"], max(w) - min(w), m["mono_loss_db"], m["phone"], m["centre_hz"], m["click_score"], *repeat(x), [float(v) for v in m["bands"].values()]))
        else:
            for p in sorted(glob.glob(os.path.join(OUT, n + "_[0-9]*.ogg"))):
                x = kit.load(p)
                m = kit.measure(x)
                e = np.array([kit.loudest(x[i:i + secs(0.4)]) for i in range(0, len(x) - secs(0.4), secs(0.1))])
                print("%-13s %5.2fs %3dKB loudest %.1f at %.1fs peak %.1f mono-%.1f phone %.1f centre %d click %.1f ends %d | %s" % (
                    os.path.basename(p)[:-4], m["seconds"], os.path.getsize(p) // 1024, m["loudest"], e.argmax() * 0.1 if len(e) else 0, m["peak"], m["mono_loss_db"], m["phone"], m["centre_hz"], m["click_score"], m["ends"], [float(v) for v in m["bands"].values()]))


def repeat(x):
    """The strongest likeness of the sound to itself later on (0 none, 1 a loop): levels in eight bands every 50 ms, slow drift removed, lags from 1 s up.
    Second number: what pure chance gives for a sound that wanders just as much (95 in 100). The first should not stand above it."""
    h = secs(0.05)
    out = []
    for a, b in ((200, 500), (500, 1000), (1000, 2000), (2000, 4000), (4000, 8000)):
        y = kit.filt(x, "band", (a, b)) ** 2
        n = len(y) // h
        e = 10 * np.log10(y[:n * h].mean(1).reshape(n, h).mean(1) + 1e-14)
        e = e - gaussian_filter1d(e, 40)
        out.append(e / e.std())
    e = np.array(out)
    n = e.shape[1]
    top = lambda e: max((e[:, :-k] * e[:, k:]).mean() for k in range(20, n - 200))
    r = np.random.default_rng(3)
    f = np.fft.rfft(e, axis=1)
    chance = []
    for _ in range(40):
        w = np.fft.irfft(f * np.exp(2j * np.pi * r.random(f.shape[1])), n, axis=1)
        chance.append(top(w / w.std(1, keepdims=True)))
    return top(e), float(np.quantile(chance, 0.95))


def places(minutes=2.0):
    for p, v in PLACES.items():
        r = seed(p, 7)
        n = secs(60 * minutes)
        y = np.zeros((n, 2))
        for b, g in v["beds"].items():
            x = kit.load(os.path.join(OUT, b + ".ogg"))
            at = 0
            while at < n:
                kit.put(y, kit.fade(x, 0, 0), at / SR, g); at += len(x)
        beds = kit.lufs(y)
        for s, g in v["swells"].items():
            u = r.uniform(1, 5)
            while u < 60 * minutes:
                kit.put(y, kit.load(os.path.join(OUT, "%s_%d.ogg" % (s, r.integers(SWELLS[s][1]) + 1))), u, g)
                u += r.uniform(*SWELLS[s][2])
        print("%-15s beds %.1f, with swells %.1f, loudest 0.4 s %.1f, peak %.1f, mono loss %.1f" % (p, beds, kit.lufs(y), kit.loudest(y), kit.true_peak(y), kit.lufs(y) - kit.lufs(y.mean(1))))


if __name__ == "__main__":
    a = [x for x in sys.argv[1:] if not x.startswith("-")]
    names = a or list(BEDS) + list(SWELLS)
    for n in names:
        if n not in BEDS and n not in SWELLS:
            sys.exit("no such name: " + n)
    if "--check" in sys.argv:
        check(names)
    elif "--places" in sys.argv:
        places()
    else:
        if "--table" not in sys.argv:
            for n in names:
                render(n)
                print("made", n, flush=True)
        table()
