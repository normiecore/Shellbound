"""What the sea leaves lying about on the sand and in the pools."""
from clay import *

VARIANTS = {"driftwood": 3, "coral": 3, "seaweed": 2}


# --- Driftwood --------------------------------------------------------------------------------------------------------


def _bough(path, radii, sides, rings, blunt=(1, 1), seed=0, warm=0.0):
    """Bleached wood, worn round at both ends. `blunt` is how long each rounded end is, in radii."""
    long = sum(np.linalg.norm(np.subtract(a, b)) for a, b in zip(path[:-1], path[1:]))
    def paint(u, v, q):
        grain = .5 + .5 * np.sin(u * 2 * np.pi * 2 + seed + 3 * v)
        c = mix("e4dacb", "cfc0ab", .7 * grain)
        end = np.maximum(step(.10, .0, v), step(.90, 1, v))
        return mix(mix(c, "b99f7c", warm), "f0e8da", .7 * end)
    r = np.random.default_rng(seed); k = r.uniform(0, 6, 4)
    lump = lambda u, v: max(radii) * (.10 * np.sin(2 * np.pi * u * 2 + k[0] + 4 * v) + .07 * np.sin(v * 11 + k[1]) * np.cos(2 * np.pi * u + k[2]))
    return tube(path, radii, paint, "wood", sides=sides, rings=rings, bumps=lump, blunt=(blunt[0] * radii[0] / long, blunt[1] * radii[-1] / long))


def driftwood(which):
    if which == 0:  # A forked branch.
        return [_bough([(-.90, .06, .10), (-.45, .10, -.03), (.05, .11, -.06), (.50, .09, .03), (.90, .10, .14)], [.075, .115, .125, .085, .05], 9, 10, (1.2, 1.2), 1),
                _bough([(.02, .10, -.05), (.24, .22, -.16), (.46, .36, -.21), (.60, .40, -.33)], [.10, .075, .055, .04], 7, 5, (.2, 1.3), 2),
                _bough([(-.42, .10, -.02), (-.55, .20, .07), (-.62, .24, .15)], [.075, .055, .045], 6, 3, (.2, 1.2), 3)]
    if which == 1:  # A short crooked branch with two arms.
        return [_bough([(-.60, .06, .12), (-.32, .10, .02), (-.02, .12, -.04), (.26, .11, .03), (.60, .16, -.06)], [.085, .098, .092, .070, .042], 9, 10, (1.0, 1.2), 5),
                _bough([(-.10, .12, -.03), (.06, .23, .07), (.20, .33, .12), (.34, .37, .22)], [.078, .058, .046, .034], 7, 5, (.2, 1.3), 6),
                _bough([(.20, .10, .02), (.34, .06, .14), (.47, .045, .27)], [.060, .046, .034], 6, 4, (.2, 1.2), 4)]
    # A long root end: it swings about and splits in two.
    return [_bough([(-1.30, .08, -.12), (-.8, .16, .08), (-.2, .10, .10), (.35, .12, -.06), (.8, .24, -.10), (1.22, .30, .10)], [.06, .10, .13, .145, .10, .05], 9, 11, (1.2, 1.3), 7),
            _bough([(.42, .13, -.06), (.78, .09, -.26), (1.14, .06, -.42)], [.115, .08, .05], 6, 5, (.2, 1.3), 8),
            _bough([(-.72, .15, .06), (-.84, .30, .02), (-.80, .42, -.08)], [.08, .06, .05], 6, 3, (.2, 1.1), 9)]


# --- Shells -----------------------------------------------------------------------------------------------------------


def shell_fan():
    """A scallop, hollow side down."""
    ribs, wide = 7, .98
    def shape(u, v):
        a = (u - .5) * 2 * wide; e = np.abs(u * 2 - 1); rib = .5 + .5 * np.cos((u * ribs - .5) * 2 * np.pi)
        r = (.010 + .172 * v) * (1 + .06 * rib * v - .20 * e ** 3)
        up = .058 * np.sin(v * np.pi * .90 + .22) * (1 - .60 * e ** 2.5) + .009 * rib * v ** .7 - .004
        return np.stack([np.sin(a) * r * .98, up, np.cos(a) * r - .09], -1)
    def paint(u, v, q):
        rib = .5 + .5 * np.cos((u * ribs - .5) * 2 * np.pi)
        c = mix("d99584", "f3dccb", step(.05, 1.0, v)); band = np.exp(-((v - .60) / .13) ** 2)
        return mix(mix(c, "dfa08e", .6 * band), "fbf0e4", .5 * rib * v)
    fan = sheet(shape, 28, 4, paint, "clay")
    ears = sheet(lambda u, v: np.stack([(u - .5) * (.086 - .010 * v), .017 - .006 * np.abs(u * 2 - 1) - .016 * (1 - v) ** 2, -.098 + v * .030], -1), 4, 2, "e2a797", "clay")
    return [fan, ears]


def _whorl(turns, r0, h0, grow, bulge, foot, sides, across, paint, base=2, mouth="f0cdbc", inside="c98f7c"):
    """A coiled shell as a strip that winds down from the tip at the origin along -y, each turn `grow` times the last. The
    strip widens in its last turn into the body, down to `foot` widths below, and ends in an open mouth."""
    def seam(t): return (grow ** t)[..., None] * np.stack([r0 * np.minimum(1, .02 + t), -h0 * np.minimum(1, .4 + .6 * t)], -1)  # Radius and height; the first turn closes the tip.
    def spin(rh, t):
        a = t * 2 * np.pi; return np.stack([rh[..., 0] * np.cos(a), rh[..., 1], -rh[..., 0] * np.sin(a)], -1)
    def coil(t, v, open_=0.0):
        a, b = seam(t), seam(t + 1); w = 1 - np.abs(2 * v - 1) ** 2.4; w = np.where(v > .5, w + (.88 - .88 * (1 - np.abs(2 * v - 1) ** 2.4)) * np.abs(2 * v - 1) * open_, w)
        q = a + (b - a) * v[..., None]; q[..., 0] += bulge * r0 * grow ** t * w
        return q
    end = seam(np.array([turns + 1.0]))[0]; tip = np.array([end[0] * .12, end[1] - foot * end[0]]); rows = across + base; cut = across / rows
    def body(t, u):
        k = step(turns - 1, turns - .7, t); up = coil(t, np.minimum(u / cut, 1), k); v = np.clip((u - cut) / (1 - cut), 0, 1)
        low = up + (tip - up) * v[..., None]; low[..., 0] += .36 * up[..., 0] * np.sin(v * np.pi) * (1 - .3 * v); low[..., 1] += (tip[1] - up[..., 1]) * .10 * np.sin(v * np.pi)
        return np.where((u > cut + 1e-6)[..., None], low, up)
    early = turns - 1
    top = sheet(lambda u, v: spin(coil(v * early, u), v * early), across, int(round(early * sides)), lambda u, v, q: paint(u, v * early / turns, q), "spiral_shell", repeat=(.25, early))
    low = sheet(lambda u, v: spin(body(early + v, u), early + v), rows, sides, lambda u, v, q: paint(u / cut, (early + v) / turns, q), "spiral_shell", repeat=(.45, 2))
    for p in (top, low):  # Turn the shading away from the middle line.
        q = p["points"]; t = p["tris"]; big = np.cross(q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]); out = q[t].mean(1) * [1, 0, 1]
        if (out * p["normals"][t].mean(1)).sum() < 0: p["normals"] *= -1
        if (out * big).sum() < 0: p["tris"] = t[:, ::-1]
    # The mouth: a lip and a hollow behind it. Its inner side is the wall of the turn before.
    u = np.linspace(0, 1, rows + 1); far = np.full(rows + 1, float(turns)); n = across + 1
    rim = np.concatenate([body(far, u), body(far - 1, u)[across + 1:-1][::-1]]); mid = rim.mean(0); many = len(rim)
    a = turns * 2 * np.pi; ahead = np.array([-np.sin(a), 0, -np.cos(a)])
    ring = lambda k, deep: spin(mid + (rim - mid) * k, np.full(many, float(turns))) - ahead * deep * end[0]
    p = np.concatenate([ring(1, 0), ring(.78, .02), spin(mid[None], np.array([float(turns)])) - ahead * .30 * end[0]]); i = np.arange(many); j = (i + 1) % many
    f = np.concatenate([np.stack([i, j, i + many], -1), np.stack([j, j + many, i + many], -1), np.stack([i + many, j + many, np.full(many, 2 * many)], -1)])
    big = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    if (big @ ahead).sum() < 0: f = f[:, ::-1]; big = -big
    nn = np.zeros_like(p)
    for k in range(3): np.add.at(nn, f[:, k], big)
    return [top, low, _tinted(p, unit(nn), f, np.repeat(np.array([rgb("fbf0e2"), rgb(mouth), rgb(inside)]), [many, many, 1], 0))]


def _tinted(p, n, f, c):
    from scipy.spatial import cKDTree
    tree = cKDTree(p); return laid(p, n, f, lambda q, m: c[tree.query(q)[1]], "smooth")


def _lie(parts, turn, sink):
    """Lays a shell down so that its lowest point is a little in the sand and its middle at the origin."""
    parts = [moved(p, turn=turn) for p in parts]; q = np.concatenate([p["points"] for p in parts]); low, high = q.min(0), q.max(0)
    return [moved(p, at=(-(low[0] + high[0]) / 2, -low[1] - sink, -(low[2] + high[2]) / 2)) for p in parts]


def shell_spiral():
    def paint(u, v, q):
        c = mix("e2bf9c", "f5e8d8", step(.2, .9, v)); band = np.exp(-((u - .55) / .20) ** 2) + np.exp(-((u - 1.35) / .2) ** 2)
        return mix(c, "c58f72", .7 * np.clip(band, 0, 1))
    parts = _whorl(3, .0092, .0125, 1.85, .80, .85, 16, 3, paint, base=3)
    return _lie(parts, turning(.5, 0, 0) @ turning(0, 0, 1.15) @ turning(3.6, 0, 0), .008)


def shell_cone():
    def paint(u, v, q):
        c = mix("d3a288", "f1e0cc", step(.0, .75, v)); band = np.exp(-((u - .30) / .22) ** 2) + np.exp(-((u - 1.3) / .3) ** 2)
        return mix(c, "b98370", .6 * np.clip(band, 0, 1))
    parts = _whorl(6, .0066, .029, 1.35, .42, .75, 8, 2, paint, base=1)
    return _lie(parts, turning(-.3, 0, 0) @ turning(0, 0, 1.42) @ turning(4.55, 0, 0), .006)


# --- Creatures of the rock pool ---------------------------------------------------------------------------------------


def starfish():
    P = space([-.18, -.01, -.18], [.18, .07, .18], .0045); d = ball(P, (0, .014, 0), (.062, .034, .062))
    arms = []
    for i in range(5):
        a = i * 2 * np.pi / 5 + .3 + .06 * np.sin(i * 2.3); b = a + (.20, -.10, .16, .05, -.18)[i]; long = (.158, .150, .162, .148, .156)[i]
        path = [(0, .016, 0), (np.cos(a) * .08, .018, np.sin(a) * .08), (np.cos(b) * long, .010 + .010 * (i == 2), np.sin(b) * long)]
        d = melt(d, limb(P, path, [.040, .031, .013]), .022); arms.append(np.array([np.cos(a), np.sin(a)]))
    d = np.maximum(d, -(P[..., 1] + .006))
    def paint(p, n):
        r = np.hypot(p[:, 0], p[:, 2]); ridge = step(.75, .98, n[:, 1])
        return mix(mix("c77a63", "dd9a7b", step(.03, .16, r)), "eebd9f", .65 * ridge)
    return [cast(d, P, tris=200, color=paint, stuff="clay", keep=lambda p, n: p[:, 1] < -.002)]


def urchin():
    P = space([-.11, -.02, -.11], [.11, .15, .11], .006); d = ball(P, (0, .050, 0), (.084, .064, .084))
    out = [cast(d, P, tris=110, color=lambda p, n: mix("6b5676", "8d7596", step(-.2, 1, n[:, 1])), stuff="clay", keep=lambda p, n: p[:, 1] < -.004)]
    many, sides = 37, 5
    for i in range(many):  # Stout spines all over, longest round the sides.
        up = 1 - (i + .5) / many * 1.0; a = i * 2.39996; flat = np.sqrt(max(1 - up * up, 0)); n = np.array([np.cos(a) * flat, up, np.sin(a) * flat])
        root = np.array([0, .050, 0]) + n * (.074, .054, .074); tip = np.array([0, .046, 0]) + unit(n + [0, .10, 0]) * (.118 + .014 * flat + .006 * np.sin(i * 1.7))
        x = unit(np.cross(n, [.3, .1, .9])); y = np.cross(n, x); k = np.arange(sides) * 2 * np.pi / sides; ring = np.cos(k)[:, None] * x + np.sin(k)[:, None] * y
        p = np.concatenate([root + ring * .0185, np.repeat(tip[None], sides, 0) + ring * .001]); m = unit(np.concatenate([ring + n * .2, ring + n * .5]))
        q = np.arange(sides); j = (q + 1) % sides; f = np.stack([q, j, q + sides], -1)
        turn = (np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) * m[f].mean(1)).sum(1) < 0; f[turn] = f[turn][:, ::-1]
        out.append(laid(p, m, f, lambda q_, m_, r=root, t=tip: mix("7f688b", "d9c6d6", np.clip(((q_ - r) @ (t - r)) / ((t - r) @ (t - r)), 0, 1)), "smooth"))
    return out


def coral(which):
    if which == 0:  # Staghorn: thick forking fingers with pale tips.
        P = space([-.27, -.04, -.25], [.27, .40, .25], .010); d = ball(P, (0, .0, 0), (.10, .05, .10)); r = np.random.default_rng(4); tips = []
        for i in range(6):
            a = i * 1.047 + .3; lean = (.15, .18, .13, .18, .16, .14)[i]; high = (.24, .19, .27, .20, .23, .18)[i]; o = np.array([np.cos(a), 0, np.sin(a)])
            knee = o * lean * .62 + [0, high * .5, 0]; top = o * lean * 1.18 + [0, high, 0]
            d = melt(d, limb(P, [o * .03, knee, top], [.042, .034, .024]), .025); tips.append(top)
            b = a + (.75 if i % 2 else -.75); fork = knee + np.array([np.cos(b) * .10, high * .34, np.sin(b) * .10])
            d = melt(d, limb(P, [knee, fork], [.031, .023]), .018); tips.append(fork)
        d = melt(d, limb(P, [(0, 0, 0), (.01, .18, 0), (-.01, .33, .01)], [.055, .044, .030]), .035); tips.append(np.array([-.01, .33, .01]))
        near = lambda p: np.min([np.linalg.norm(p - t, axis=1) for t in tips], 0)
        paint = lambda p, n: mix(mix("c98672", "e0a08a", step(.0, .2, p[:, 1])), "f7e0d0", .9 * step(.085, .025, near(p)))
    elif which == 1:  # Brain: a loaf with a few big folds.
        P = space([-.25, -.05, -.24], [.25, .25, .24], .009); d = ball(P, (0, .035, 0), (.225, .165, .205))
        d = melt(d, ball(P, (.10, .05, .07), (.12, .115, .12)), .04)
        fold = np.sin(np.arctan2(P[..., 2], P[..., 0]) * 0 + 34 * (P[..., 0] * .8 + P[..., 2] * .45) + 3.2 * noise(P, .16, 3, 1) * 2)
        d = d - .0075 * fold
        q = lambda p: np.sin(34 * (p[:, 0] * .8 + p[:, 2] * .45) + 3.2 * noise(p, .16, 3, 1) * 2)
        paint = lambda p, n: mix(mix("bf9670", "e2c39c", step(-.8, .8, q(p))), "f3dfc0", .5 * step(.6, 1, n[:, 1]))
    else:  # A fan: fingers side by side in one gently cupped sheet, grown together below.
        P = space([-.26, -.04, -.10], [.26, .43, .12], .009); bow = P - np.stack([np.zeros(P.shape[:-1]), np.zeros(P.shape[:-1]), .9 * P[..., 0] ** 2 + .05 * np.sin(P[..., 1] * 9)], -1)
        flat = bow * [1, 1, 1.25]; d = ball(P, (0, 0, 0), (.085, .04, .06)); d = melt(d, limb(flat, [(0, 0, 0), (0, .10, 0)], [.045, .036]), .03); ends = []
        for i in range(9):
            a = (i - 4) * .27; long = (.22, .26, .275, .31, .325, .30, .29, .25, .225)[i]; s = np.array([np.sin(a), np.cos(a), 0]); t = np.array([np.sin(a * 1.1), np.cos(a * 1.1), 0])
            root = np.array([0, .07, 0]); top = root + t * long
            d = melt(d, limb(flat, [(0, .06, 0), root + s * long * .55, top], [.030, .032, .026]), .034); ends.append(top[:2])
        near = lambda p: np.min([np.linalg.norm(p[:, :2] - t, axis=1) for t in ends], 0)
        paint = lambda p, n: mix(mix("b07a90", "cf96a6", step(.0, .28, p[:, 1])), "f3d6d8", .9 * step(.09, .02, near(p)))
        d = d * .8
    d = np.maximum(d, -(P[..., 1] + .035))
    return [cast(d, P, tris=500, color=paint, stuff="coral", detail=.25, keep=lambda p, n: p[:, 1] < -.025)]


# --- Weed -------------------------------------------------------------------------------------------------------------


def _float(at, r, color, light):
    """A bladder of the weed: the upper part of a ball."""
    def shape(u, v):
        a, b = u * 2 * np.pi, (.02 + .98 * v) * 1.75
        return np.stack([np.cos(a) * np.sin(b) * r, np.cos(b) * r * 1.05, np.sin(a) * np.sin(b) * r], -1) + at
    return sheet(shape, 6, 2, lambda u, v, q: mix(light, color, v), "wet_skin", wrap=True)


def seaweed(which):
    """Wrack as the tide leaves it: a tangle of ruffled ribbons with a few round floats."""
    r = np.random.default_rng((3, 11)[which]); out = []; many = 7
    dark, mid, light = [("3f4630", "666b45", "949665"), ("4e3730", "7c5747", "ad8068")][which]
    for i in range(many):
        a = i * 2 * np.pi / many * (1, 1.5)[which] + r.uniform(-.5, .5); long = r.uniform(.34, .46); wide = r.uniform(.028, .038); bend = r.uniform(1.2, 2.2) * (-1) ** i; phase = r.uniform(0, 6)
        t = np.linspace(0, 1, 60); way = a + bend * (t - .3) + .35 * np.sin(t * 5 + phase); start = -np.array([np.cos(a), np.sin(a)]) * r.uniform(.14, .22) + np.array([-np.sin(a), np.cos(a)]) * r.uniform(.03, .10) * (-1) ** (i // 2)
        line = start + np.concatenate([[[0, 0]], np.cumsum(np.stack([np.cos(way), np.sin(way)], -1)[1:] * long / 59, 0)])
        def shape(u, v, line=line, way=way, wide=wide, phase=phase, i=i):
            c = np.stack([np.interp(v, t, line[:, k]) for k in (0, 1)], -1); w = np.interp(v, t, way); e = 2 * u - 1
            half = wide * np.minimum(1, .35 + 3 * v) * np.sqrt(np.clip(1.02 - v ** 4, 0, 1)) * (1 + .24 * np.sin(v * 4 * np.pi + phase + (e > 0) * 2.2)); lie = np.exp(-(np.linalg.norm(c, axis=1) / .10) ** 2)
            y = .006 + lie * (.008 + .0045 * i) + .010 * (1 - e ** 2) + .011 * np.sin(v * 4 * np.pi + phase + (e > 0) * 2.2) * np.abs(e) + .008 * np.abs(e)
            return np.stack([c[:, 0] - np.sin(w) * half * e, y, c[:, 1] + np.cos(w) * half * e], -1)
        shade = r.uniform(0, .5)  # "skin", because wetter surfaces mirror the sky in white patches when they lie flat.
        out.append(sheet(shape, 2, 8, lambda u, v, q, shade=shade: mix(mix(dark, mid, .35 + shade * .6 + .3 * v), light, .35 * (1 - np.abs(2 * u - 1))), "skin"))
        if i % 2 == 0:
            k = int(r.uniform(28, 50)); out.append(_float(np.array([line[k, 0], .020, line[k, 1]]), r.uniform(.019, .025), mid, light))
    return out
