"""Rocks and sea stacks."""
from scipy.ndimage import gaussian_filter
from clay import *

VARIANTS = {"rock_small": 3, "rock_mid": 3, "boulder": 3, "stack": 1}

TAN, SAND, RUST, CLAY, PALE = "c4a886", "d2bb98", "ac7d62", "b8957a", "decdae"


# --- Loose stones -----------------------------------------------------------------------------------------------------


def _stone(P, at, half, seed, faces=10, soft=.22, turn=0.0, cut=.90):
    """A pebble cut back to a few broad faces, with fat round edges."""
    r = np.random.default_rng(seed); at, half = np.asarray(at, float), np.asarray(half, float); size = half.min()
    Q = (P - at) @ turning(turn, 0, 0)
    q = np.abs(Q / half); d = ((q ** 2.5).sum(-1) ** .4 - 1) * size  # A little squarer than an egg.
    i = np.arange(faces); up = 1 - 2 * (i + .5) / faces; a = i * 2.39996 + r.uniform(0, 6)
    for n in unit(np.stack([np.cos(a) * np.sqrt(1 - up ** 2), up, np.sin(a) * np.sqrt(1 - up ** 2)], -1) + r.normal(size=(faces, 3)) * .16):
        reach = np.linalg.norm(n * half)  # About how far the pebble goes that way.
        d = -melt(-d, -(Q @ n - reach * cut * r.uniform(.94, 1.08)), soft * size)
    return d


# Foot, side and sun-bleached top: warm tan, cool grey, ochre.
STONES = [("7f7a60", "bba688", "eadfc9"), ("747a6c", "aaa9a0", "e2dfd5"), ("7f7a62", "bfa782", "eaddc2")]


def _stone_paint(tall, which):
    foot, side, top = STONES[which]
    def paint(p, n):
        h = p[:, 1] / tall + .10 * noise(p, .45 * tall, which, 1)
        return mix(mix(foot, side, step(-.04, .36, h)), top, step(.30, .95, n[:, 1]) * step(.25, .75, h))
    return paint


def _stones(list_, wide, tall, tris, which, fold=.10, scale=1.0):
    P = space([-wide, -.06 * tall - .02, -wide], [wide, tall * 1.1, wide], wide / 30)
    d = None
    for s in list_:
        e = _stone(P, **s); d = e if d is None else melt(d, e, fold * tall)
    d = gaussian_filter(d, 1.3, mode="nearest"); sink = max(.03, .05 * tall)
    d = np.maximum(d, -(P[..., 1] + sink + wide / 30))
    return [cast(d, P, tris=tris, color=_stone_paint(tall, which), stuff="stone", detail=.22, scale=scale, keep=lambda p, n: p[:, 1] < -sink)]


def rock_small(which):
    s = [[dict(at=(0, .06, 0), half=(.30, .17, .25), seed=3, faces=7)],
         [dict(at=(0, .07, 0), half=(.24, .22, .22), seed=5, faces=7)],
         [dict(at=(-.05, .05, -.02), half=(.26, .15, .22), seed=9, faces=7), dict(at=(.17, .02, .12), half=(.16, .10, .14), seed=2, faces=6)]][which]
    return _stones(s, .42, .32, 120, which)


def rock_mid(which):
    s = [[dict(at=(0, .16, 0), half=(.85, .52, .70), seed=21, faces=8)],
         [dict(at=(-.12, .24, -.05), half=(.60, .72, .58), seed=34, faces=8), dict(at=(.34, .06, .26), half=(.46, .32, .42), seed=8, faces=7)],
         [dict(at=(0, .08, 0), half=(.97, .32, .78), seed=27, faces=8), dict(at=(-.20, .28, -.12), half=(.64, .40, .54), seed=12, faces=8, turn=.4)]][which]
    return _stones(s, 1.1, 1.05, 350, which, scale=1.7)


def boulder(which):
    s = [[dict(at=(-.18, .42, -.08), half=(1.48, 1.15, 1.28), seed=41, faces=9), dict(at=(.92, .12, .55), half=(.84, .62, .80), seed=17, faces=7)],
         [dict(at=(-.42, .55, -.1), half=(1.12, 1.50, 1.10), seed=52, faces=9), dict(at=(.66, .25, .18), half=(1.04, .92, .98), seed=23, faces=8)],
         [dict(at=(0, .22, 0), half=(1.80, .72, 1.42), seed=63, faces=9), dict(at=(.30, .62, -.15), half=(1.30, .82, 1.10), seed=31, faces=8, turn=.5)]][which]
    return _stones(s, 2.1, 2.1, 700, which, scale=2.5)


# --- Laid rock --------------------------------------------------------------------------------------------------------


def _bed(y, beds, soft=.05):
    """At a height: how far back the face stands, how deep in the seam between two beds, and the colour."""
    ends = [b[0] for b in beds[:-1]]
    back = np.full(y.shape, float(beds[0][1])); c = np.broadcast_to(rgb(beds[0][2]), y.shape + (3,)); seam = np.zeros(y.shape)
    for e, b in zip(ends, beds[1:]):
        t = step(e - soft, e + soft, y)
        back = back * (1 - t) + b[1] * t; c = c * (1 - t[..., None]) + rgb(b[2]) * t[..., None]
        seam = np.maximum(seam, np.exp(-((y - e) / (soft * 1.3)) ** 2))
    return back, seam, c


def _laid_rock(d, P, beds, tris, low, depth=.09, dip=.03):
    y = P[..., 1] + dip * P[..., 0]
    back, seam, _ = _bed(y, beds, .09)
    d = d + back + depth * .75 * seam
    d = np.maximum(d, -(P[..., 1] - low))
    def paint(p, n):
        _, s, c = _bed(p[:, 1] + dip * p[:, 0], beds, .07)
        return mix(mix(c, "8f6a54", .35 * s), PALE, .6 * step(.5, .95, n[:, 1]))
    size = P[1, 0, 0, 0] - P[0, 0, 0, 0]
    return [cast(d * .8, P, tris=tris, color=paint, stuff="rock", paint=.14, keep=lambda p, n: p[:, 1] < low + size)]


def stack(which):
    high = (7.5, 5.5)[which]; w = (2.9, 2.6)[which]
    P = space([-w - .3, -1.6, -w - .3], [w + .3, high + .1, w + .3], .10); y = P[..., 1]
    # A tall block, and lower ones that lean on it with flat tops of their own.
    blocks = [[(-.35, 0, 7.5, 1.62, 1.36), (1.10, .45, 4.1, 1.15, .95), (-1.15, .55, 1.7, 1.05, .85)],
              [(.30, 0, 5.5, 1.35, 1.42), (-1.05, .35, 2.9, 1.12, .92), (1.0, .65, 1.1, .95, .80)]][which]
    d = None
    for i, (x, z, top, low_, up) in enumerate(blocks):
        e = limb(P, [(x * 1.1, -2.2, z), (x, .5, z), (x * .9, top, z * .8)], [low_ * 1.15, low_, up])
        for k in range(6):  # Broad upright faces, so it isn't a turned pot.
            a = k * 1.047 + i * .5 + (.3, .8)[which] + .25 * np.sin(k * 2.7); n = np.array([np.cos(a), .05, np.sin(a)])
            e = -melt(-e, -((P - (x, 0, z)) @ n - low_ * (.93 + .08 * np.sin(k * 1.9 + which))), .22)
        e = -melt(-e, -(y - top + .05 * P[..., 0] + .06 * P[..., 2]), .35)
        d = e if d is None else melt(d, e, .22)
    beds = [[(.9, .0, RUST), (2.5, .05, TAN), (3.2, .13, CLAY), (5.0, .03, SAND), (5.7, .11, RUST), (20, .0, TAN)],
            [(.7, .0, CLAY), (1.9, .05, TAN), (2.4, .13, RUST), (3.8, .02, SAND), (4.4, .10, CLAY), (20, .0, TAN)]][which]
    d = d + .10 * noise(P, (1.4, 3, 1.4), 5 + which, 1)
    return _laid_rock(d, P, beds, 600, -1.5)
