"""The garden's plants, first half, and the helpers that both halves use. Each is plant_ID_1 (young), plant_ID_2 (grown), both
with their bed, and plant_ID_gift (what is picked from the grown one, in its place). Round the middle, angle `a` points to
(cos a, 0, sin a), as in game/look/models/plant_models.gd."""
import sys
from clay import *
from scipy.interpolate import PchipInterpolator

FAR = {}
GOLD = 2.39996

WIDTHS = {  # How wide a leaf is from stem (0) to tip (1).
    "ovate": ((0, .12), (.12, .55), (.35, 1), (.6, .9), (.85, .48), (1, 0)), "spoon": ((0, .16), (.3, .36), (.62, .92), (.78, 1), (.92, .72), (1, 0)),
    "strap": ((0, .30), (.2, .72), (.6, 1), (.85, .75), (1, 0)), "diamond": ((0, .14), (.2, .5), (.42, 1), (.7, .62), (1, 0)), "lance": ((0, .15), (.22, .8), (.42, 1), (.75, .6), (1, 0)),
    "blade": ((0, .75), (.35, 1), (.75, .66), (1, 0)), "heart": ((0, .66), (.16, .97), (.32, 1), (.6, .74), (.84, .36), (1, 0)), "goat": ((0, .3), (.22, .8), (.55, 1), (.82, .95), (1, .52)),
    "petal": ((0, .34), (.35, .78), (.68, 1), (.9, .72), (1, .30)), "dart": ((0, .5), (.45, 1), (1, 0)), "round": ((0, .3), (.3, .85), (.6, 1), (.88, .66), (1, 0)), "paddle": ((0, .10), (.1, .66), (.3, 1), (.7, .95), (.9, .6), (1, 0)),
    "saw": ((0, .2), (.3, .55), (.7, .95), (.9, 1), (1, .6))}
WIDTHS = {k: PchipInterpolator(*zip(*v)) for k, v in WIDTHS.items()}


def _out(a, y=0.0):
    return np.array([np.cos(a), y, np.sin(a)])


def _leaf(at, a, long, wide, lift, bend, low, high, shape="ovate", fold=.35, roll=.3, across=4, along=5, sway=.02, stuff="leaf", wave=0.0, waves=3.0,
          side=0.0, rib=.35, lobe=0.0, notch=0.0, twist=0.0, rim=.25, up=True, tone=1.0, nip=0.0, start=0.0):
    """A thick leaf or petal from `at` toward `a`: it starts `lift` radians above level and bends down by `bend`. `wide` is half
    its width. Its halves rise from the rib by `fold` radians and its edges roll back down by `roll`. `lobe` metres of
    ears reach back beside the stem, `notch` metres are cut from the tip, `nip` cuts every second edge point in."""
    t_ = np.linspace(0, 1, 121); g = lift - bend * t_ ** 1.3
    r = np.r_[0, np.cumsum(np.cos((g[1:] + g[:-1]) / 2))] * long / 120; y = np.r_[0, np.cumsum(np.sin((g[1:] + g[:-1]) / 2))] * long / 120
    o, x = _out(a), np.array([-np.sin(a), 0, np.cos(a)]); w_ = WIDTHS[shape]; at = np.asarray(at, float)
    ease = lambda v: 1 - (1 - v) ** 1.25
    def form(u, v):
        s = u * 2 - 1; k = np.abs(s); t = ease(v); w = wide * w_(t)
        if nip: w = w * np.where((k > .99) & (np.rint(v * along).astype(int) % 2 == 1), 1 - nip, 1)
        q = t - (notch / long) * step(.55, 1, t) * (1 - k ** 1.2) - (lobe / long) * (1 - t) ** 3 * np.interp(k, (0, .33, .67, 1), (0, .8, 1, .45))
        b = np.interp(q, t_, g); rr = np.interp(q, t_, r) + np.minimum(q, 0) * long * np.cos(lift); yy = np.interp(q, t_, y) + np.minimum(q, 0) * long * np.sin(lift)
        n = np.sin(fold) * k * w - roll * k ** 3 * w + twist * s * w + wave * np.sin(v * waves * 2 * np.pi + (s > 0) * 1.3) * k ** 2
        return at + o * (rr - np.sin(b) * n + start)[:, None] + np.array([0, 1, 0]) * (yy + np.cos(b) * n)[:, None] + x * (s * w * np.cos(fold) + side * t * t)[:, None]
    def color(u, v, p):
        k = np.abs(u * 2 - 1)
        return mix(low, high, np.clip(.62 * ease(v) + rib * (k < .1) + rim * (k > .98), 0, 1)) * tone
    out = sheet(form, across, along, color, stuff, sway=lambda u, v: sway * v ** 1.4, up=up); out["uvs"][:, 1] = ease(out["uvs"][:, 1])
    return out


def _lathe(at, way, profile, color, stuff="smooth", sides=7, sway=0.0, glow=0.0, bumps=None):
    """A turned shape: rows of (radius, height) from its foot along `way`. color(v, u) or one colour."""
    profile = np.asarray(profile, float); m = _aim(way); n = len(profile) - 1
    def form(u, v):
        i = np.rint(v * n).astype(int); r = profile[i, 0] * (1 + (bumps(u, v) if bumps else 0)); a = u * 2 * np.pi
        return np.stack([np.cos(a) * r, profile[i, 1], np.sin(a) * r], -1)
    tile = STUFFS[stuff][1]["tile"]; about = 2 * np.pi * profile[:, 0].max() / tile
    out = sheet(form, sides, n, (lambda u, v, p: color(v, u)) if callable(color) else color, stuff, sway, glow, wrap=True, repeat=(max(1, round(about)) if about > .5 else about, np.linalg.norm(np.diff(profile, axis=0), axis=1).sum() / tile))
    for i, s in ((0, -1), (n, 1)):
        if profile[i, 0] < 1e-6: out["normals"][i * (sides + 1):(i + 1) * (sides + 1)] = (0, s, 0)
    return moved(out, at, m)


def _aim(way, turn=0.0):
    """Turns up into `way`."""
    y = unit(np.asarray(way, float)); a = np.array([0, 0, 1.0]) if abs(y[2]) < .9 else np.array([1.0, 0, 0]); x = unit(np.cross(y, a)); z = np.cross(x, y)
    c, s = np.cos(turn), np.sin(turn)
    return np.stack([x * c + z * s, y, z * c - x * s], -1)


def _stem(path, radii, color, sides=4, rings=3, stuff="smooth", sway=0.0, close=False, bumps=None):
    return tube(path, radii, color, stuff, sides=sides, rings=rings, sway=sway, close=close, bumps=bumps)


def _sways(parts, much, low, high):
    """Everything in `parts` sways as its height says, so that flowers stay on their stems."""
    for p in parts: p["extras"][:, 0] = much * step(low, high, p["points"][:, 1]) ** 1
    return parts


def _flower(at, way, rows, low, high, middle=None, turn=0.0, size=1.0, across=2, stuff="petal", sway=.02, glow=0.0, **more):
    """Petals in rows, each (how many, long, half width, lift, bend, along, shape), outer row first, each petal tucked under the next,
    and a round `middle` of (radius, height, low colour, high colour)."""
    parts = []
    for i, (n, long, wide, lift, bend, along, shape) in enumerate(rows):
        for j in range(n):
            wob = 1 + .05 * np.sin(j * 5.1 + turn * 7 + i)
            parts.append(_leaf((0, .006 * i, 0), (j + .5 * i) * 2 * np.pi / n, long * wob, wide, lift + .05 * np.sin(j * 3.7 + turn * 3), bend, low, high, shape, across=across, along=along, stuff=stuff, up=False,
                               twist=more.get("twist", .22), fold=more.get("fold", .12), roll=more.get("roll", .1), rib=more.get("rib", 0), rim=more.get("rim", .15), tone=1 - .05 * (j % 2), start=more.get("start", .008)))
            parts[-1]["normals"] = unit(parts[-1]["normals"] + [0, .7, 0])  # Thin petals let light through: shade them as one flower.
    if middle:
        r, h, c, d = middle
        parts.append(_lathe((0, 0, 0), (0, 1, 0), [(r * .92, -.004), (r, h * .45), (r * .62, h * .92), (0, h)], lambda v, u: mix(c, d, step(.2, .9, v)), sides=more.get("round", 7)))
    m = _aim(way, turn); parts = [moved(p, at, m, size) for p in parts]
    for p in parts: p["extras"][:] = (sway, glow)
    return parts


def _soil(seed, sides=22):
    """The bed: a low crumbly mound. Its brown must stay 54382a times a brightness, which is how dry beds are found."""
    r = np.random.default_rng(seed); clods = [(_out(i * GOLD + seed) * (.17 + .19 * r.random()), .055 + .03 * r.random()) for i in range(13)]
    rings = np.array([0, .30, .58, .80, .95, 1.03]); n = len(rings) - 1; lump = np.r_[0, 0]
    def form(u, v):
        i = np.rint(v * n).astype(int); a = u * 2 * np.pi + (i % 2) * np.pi / sides; k = rings[i]
        edge = 1 + .028 * np.sin(a * 3 + seed) + .030 * np.sin(a * 7 + seed * 2.3) * (k > .5)
        p = np.stack([np.cos(a) * .388 * k * edge, .074 * (1 - k ** 2.2) - .05 * step(.94, 1.03, k), np.sin(a) * .366 * k * edge], -1)
        for at, s in clods: p[:, 1] += .022 * np.exp(-(((p - at) * [1, 0, 1]) ** 2).sum(1) / (s * .62) ** 2) * (k < 1)
        return p
    lit = lambda u, v, p: rgb("54382a") * np.clip(1.12 + 2.2 * (p[:, 1] - .02) + .10 * np.sin(p[:, 0] * 23 + seed) * np.sin(p[:, 2] * 19), .84, 1.24)[:, None]
    out = sheet(form, sides, n, lit, "soil", wrap=True, repeat=(1, 1)); k = out["normals"][:, 1].sum() < 0
    if k: out["normals"] *= -1; out["tris"] = out["tris"][:, ::-1]
    out["normals"][:sides + 1] = (0, 1, 0); out["uvs"] = out["points"][:, [0, 2]] / STUFFS["soil"][1]["tile"]
    return out


def _tones(seed):
    r = np.random.default_rng(seed)
    return lambda much=.06: 1 + much * (r.random() * 2 - 1)


ROOM = {  # How far from its middle and how high each may reach, young and grown, so that it stays clear of its neighbours.
    "pigface": (.41, .22, .47, .25), "sea_spinach": (.41, .26, .52, .41), "beach_glory": (.41, .21, .57, .27), "sea_daisy": (.41, .20, .54, .26), "coconut": (.69, 1.87, 1.12, 3.01), "pandanus": (.47, 1.47, .76, 2.37),
    "taro": (.41, .45, .50, .92), "moonflower": (.42, .72, .43, 1.12), "nest_fern": (.41, .32, .60, .49), "ginger": (.41, .79, .60, 1.28), "banana": (.41, 1.08, .64, 1.74), "lilly_pilly": (.41, 1.28, .50, 2.07), "silver_grass": (.41, .40, .56, .63),
    "paper_daisy": (.41, .22, .42, .29), "coast_rosemary": (.41, .62, .42, .97), "finger_lime": (.41, .85, .48, 1.37), "banksia": (.45, 1.35, .72, 2.20), "grass_tree": (.41, .70, .67, 1.13)}


def _fit(parts, reach, high):
    far = max(np.abs(p["points"][:, [0, 2]]).max() for p in parts); top = max(p["points"][:, 1].max() for p in parts); k = np.array([min(1, reach / far), min(1, high / top), min(1, reach / far)])
    for p in parts: p["points"] = p["points"] * k; p["normals"] = unit(p["normals"] / k)
    return parts


def _grow(module, id, plant, gift, far=(.12, .30, 50)):
    """Puts plant_ID_1, _2 and _gift in the module. plant(young) gives the parts, gift() what is picked."""
    seed = sum(map(ord, id)) % 97
    made = {"1": lambda: _fit([_soil(seed + 1, 18)], .41, 1) + _fit(plant(True), *ROOM[id][:2]), "2": lambda: _fit([_soil(seed)], .41, 1) + _fit(plant(False), *ROOM[id][2:]), "gift": gift}
    for k, f in made.items():
        name = "plant_%s_%s" % (id, k); f.__module__ = module; f.__name__ = name; setattr(sys.modules[module], name, f); sys.modules[module].FAR[name] = (.10, .6, 50) if k == "gift" and id in ("banksia", "grass_tree", "pandanus") else far  # Knobs are colour more than shape.


# --- Pigface: fat three-sided fingers in pairs along creeping stems, and silky pink flowers -----------------------------------


def _finger(at, a, long, thick, lift, bend, low, high, sway=.004):
    t = np.linspace(0, 1, 5); g = lift + bend * t; o = _out(a)
    c = np.asarray(at) + np.cumsum(np.r_[[[0, 0, 0]], (o * np.cos(g[:-1])[:, None] + np.array([0, 1, 0]) * np.sin(g[:-1])[:, None]) * long / 4], 0)
    return tube(c, [thick * .72, thick, thick * .95, thick * .7, thick * .12], lambda u, v, p: mix(low, high, step(.35, 1.0, v)), "smooth", sides=5, rings=4, sway=lambda u, v: sway * v, close=False)


def _pigface(young):
    c = _tones(3); parts = []; r_ = np.random.default_rng(5)
    if young:
        for i in range(3):
            a = i * 2.1 + .4; parts.append(_stem([(0, .05, 0), _out(a) * .12 + [0, .075, 0], _out(a + .2) * .25 + [0, .055, 0]], [.018, .016, .010], "b0705a", rings=3))
        spots = [(0, 0)] + [(i * 2.1 + .5, .17) for i in range(3)]
        for i, (a, r) in enumerate(spots):
            for j in range(4 if i else 5):
                b = a + j * 2 * np.pi / (4 if i else 5) + .5; at = _out(a) * r + _out(b) * .022 + [0, .055, 0]
                parts.append(_finger(at, b, .125, .024, .75, .55, "6b9d5c", "a9c878" if j % 3 else "dc9a78"))
        return parts
    for i in range(6):
        a = i * 2 * np.pi / 6 + .2; parts.append(_stem([(0, .05, 0), _out(a) * .20 + [0, .085, 0], _out(a + .15) * .39 + [0, .035, 0]], [.02, .018, .012], "b0705a", rings=3))
    for i in range(38):
        a = i * GOLD; r = .057 * np.sqrt(i); steep = 1.15 - .75 * r / .36
        parts.append(_finger(_out(a) * r + [0, .07 - .32 * r * r, 0], a + .35 * np.sin(i * 1.7), .185 - .12 * r, .035, steep, .75, mix("5f9354", "86b06a", r_.random()) * c(), "a8c67a" if i % 4 else "e09a78"))
    return parts


def _pigface_gift():
    parts = []
    for i in range(8):
        a = i * GOLD + .3; r = .12 * np.sqrt(i); at = _out(a) * r + [0, .235, 0]
        parts += _flower(at, _out(a, 3.2) * [r * 2.4, 1, r * 2.4], [(12, .150, .036, .30, .42, 2, "petal")], "f9b3cf", "e02f86", (.036, .026, "e9c65a", "fff0b4"), turn=i * 1.1, sway=.006, start=.016, rim=.3)
    return parts


# --- Sea spinach: a heap of fleshy diamond leaves -------------------------------------------------------------------------------


def _sea_spinach(young):
    c = _tones(4); parts = []; n = 11 if young else 25; k = .62 if young else 1
    for i in range(n):
        f = (i + .5) / n; a = i * GOLD + .3; r = .25 * k * np.sqrt(f) * .75; long = (.25 + .06 * f) * (.70 if young else 1)
        parts.append(_leaf(_out(a) * r + [0, .05, 0], a, long, long * .34, 1.42 - .85 * f, .75, mix("3f8a50", "56a25c", 1 - f) * c(), "b4dc84", "diamond", fold=.42, roll=.38, along=5, sway=.012, side=.02 * np.sin(i * 2.0)))
    return parts


def _sea_spinach_gift():
    parts = []
    for i in range(7):
        a = i * GOLD; r = .125 * np.sqrt(i); at = _out(a) * r + [0, .235, 0]; y = .25 - .06 * (i > 3)
        for j in range(4):
            b = a + j * 1.75; parts.append(_leaf(at + _out(b) * .012, b, .20 - .02 * j, .062 - .004 * j, 1.12 + .10 * j, .85, "8fd062", "eef9b0", "diamond", fold=.45, roll=.35, along=4, sway=.02))
        parts.append(_lathe(at + [0, .10, 0], (0, 1, 0), [(.012, 0), (.018, .025), (0, .055)], "e6f29c", sides=5, sway=.012))
    return parts


# --- Beach morning glory: runners with leaves like a goat's foot, and purple trumpets --------------------------------------------


def _beach_glory(young):
    c = _tones(5); parts = []; arms = 3 if young else 6; far = .29 if young else .415
    parts.append(_lathe((0, .045, 0), (0, 1, 0), [(.04, 0), (.035, .025), (0, .04)], "8f7350", sides=6))
    for i in range(arms):
        a = i * 2 * np.pi / arms + .3; o = _out(a); s = np.array([-np.sin(a), 0, np.cos(a)]) * (.05 if i % 2 else -.05)
        path = [(0, .06, 0), o * far * .4 + s + [0, .095, 0], o * far * .75 - s * .3 + [0, .06, 0], o * far + s * .4 + [0, .045, 0]]
        parts.append(_stem(path, [.018, .016, .013, .007], lambda u, v, p: mix("9a6a4e", "9fae5c", v), rings=6))
        spots = (.35, .68, .97) if young else (.26, .46, .66, .84, .98)
        for j, t in enumerate(spots):
            q = np.interp(t * 3, range(4), [p[0] for p in path]), np.interp(t * 3, range(4), [p[1] for p in path]), np.interp(t * 3, range(4), [p[2] for p in path])
            b = a + (1.15 if (i + j) % 2 else -1.15) * (t < .9); tall = (.05 + .040 * ((i + j) % 3) * (t > .4)) * (.7 if young else 1) * (1.3 - t * .6); top = np.array(q) + _out(b) * .03 + [0, tall, 0]
            parts.append(_stem([q, top], [.008, .007], "8fae5c", rings=1, sides=3))
            size = (.155 + .012 * np.sin(i * 3 + j * 2)) * (.86 if young else 1)
            parts.append(_leaf(top, b, size * 1.12, size * .62, .30, .55, mix("3f8a4c", "58a457", t) * c(), "c2e08c", "goat", fold=.26, roll=.22, notch=.026, along=5, sway=.008, stuff="leaf"))
    return parts


def _trumpet(at, way, long, wide, colors, rim=.045, sides=15, turn=0.0, sway=.015, glow=0.0, star=None):
    """Five petals grown into one trumpet with a folded star down its throat. colors: throat, middle, rim."""
    lines = np.array([(.10, 0), (.20, .48), (.46, .80), (.86, .98), (1.0, .955)]); n = len(lines) - 1; low, middle, high = colors
    m = _aim(way, turn)
    def form(u, v):
        i = np.rint(v * n).astype(int); a = u * 2 * np.pi; five = np.cos(a * 5); r = lines[i, 0] * wide * (1 + rim * five * step(.3, .9, v)); y = lines[i, 1] * long + wide * .10 * five * step(.45, .8, v)
        return np.stack([np.cos(a) * r, y, np.sin(a) * r], -1)
    def color(u, v, p):
        fold = np.abs(np.cos(u * 2.5 * 2 * np.pi)) ** 3; base = np.where((v < .5)[:, None], mix(low, middle, v * 2), mix(middle, high, v * 2 - 1))
        return base if star is None else mix(base, star, .75 * fold * step(.25, .5, v) * (1 - step(.75, 1, v)))
    p = sheet(form, sides, n, color, "smooth", sway, glow, wrap=True)
    p["normals"] = unit([0, .8, 0] - p["normals"]); p["tris"] = p["tris"][:, ::-1]  # It is seen from inside.
    return moved(p, at, m)


def _beach_glory_gift():
    parts = []
    for i in range(6):
        a = i * GOLD + .9; r = .15 + .045 * i; at = _out(a) * r + [0, .19, 0]; way = unit(_out(a) * .62 + [0, .85, 0])
        parts.append(_stem([_out(a) * r * .8 + [0, .07, 0], at - way * .02], [.009, .011], "8fae5c", rings=1, sides=4, sway=0))
        parts.append(_trumpet(at - way * .02, way, .135, .115, ("7a2f90", "b965cd", "e3a6ee"), sway=.008, star="8a3aa0", turn=i))
        parts.append(_lathe(at + way * .035, way, [(.010, 0), (.013, .03), (0, .045)], "fbeec0", sides=5, sway=.008))
    return parts


# --- Sea daisy: a cushion of spoon leaves under a crowd of yellow daisies --------------------------------------------------------


def _sea_daisy(young):
    c = _tones(6); parts = []; n = 16 if young else 36
    for i in range(n):
        f = (i + .5) / n; a = i * GOLD; r = (.17 if young else .31) * np.sqrt(f); long = (.15 if young else .235) + .02 * f
        parts.append(_leaf(_out(a) * r + [0, .055 - .02 * f, 0], a + .25 * np.sin(i * 2.7), long, long * .29, 1.38 - .72 * f, .80, mix("5a9c4c", "4c8c4a", f) * c(), "cbe388", "spoon", fold=.35, roll=.4, along=4, sway=.008))
    if young:
        for i in range(3):
            a = i * 2.1 + .6; top = _out(a) * .07 + [0, .135 + .02 * i, 0]
            parts.append(_stem([_out(a) * .03 + [0, .05, 0], top], [.008, .008], "7fae5a", rings=1)); parts.append(_lathe(top - [0, .008, 0], _out(a, 4), [(.012, 0), (.026, .014), (.020, .032), (0, .042)], lambda v, u: mix("7fae5a", "f4cc3c", step(.3, .7, v)), sides=6))
    return parts


def _sea_daisy_gift():
    parts = []
    for i in range(9):
        a = i * GOLD + .5; r = .115 * np.sqrt(i); top = _out(a) * r * 1.1 + [0, .36 + .05 * (i % 3), 0]
        one = [_stem([_out(a) * r * .9 + [0, .07, 0], top], [.010, .010], "7fae5a", rings=1, sides=4)]
        one += _flower(top, _out(a) * r * 1.5 + [0, 1, 0], [(9, .108, .040, .26, .50, 2, "petal")], "f3b52e", "ffe258", (.036, .034, "b9661f", "eda23c"), turn=i * .9, start=.012)
        parts += _sways(one, .02, .08, .45)
    return parts


# --- Coconut: a leaning ringed trunk, feathered fronds, nuts hung under them ---------------------------------------------------


def _frond(at, a, long, wide, lift, bend, lobes, low, high, sway, fold=.5, across=4, swept=.9, side=0.0, tone=1.0):
    """A leaf of many leaflets: its halves hang from the rib, and the edge goes in and out once for every one of `lobes`."""
    n = lobes * 2; t = np.linspace(0, 1, 101); g = lift - bend * t ** 1.25
    r = np.r_[0, np.cumsum(np.cos((g[1:] + g[:-1]) / 2))] * long / 100; y = np.r_[0, np.cumsum(np.sin((g[1:] + g[:-1]) / 2))] * long / 100
    o, x = _out(a), np.array([-np.sin(a), 0, np.cos(a)]); w_ = PchipInterpolator((0, .12, .35, .7, .9, 1), (.10, .55, 1, .72, .34, 0))
    def form(u, v):
        s = u * 2 - 1; j = np.rint(v * n).astype(int); edge = np.abs(s) > .99; tip = edge & (j % 2 == 1)
        q = np.clip(v + np.where(tip, swept * (1 - step(.8, 1, v)) / n, 0), 0, 1); w = wide * w_(v) * np.where(edge, np.where(tip, 1.12, .62), 1)
        hang = np.sin(fold) * np.abs(s) ** 1.4 * w
        return np.asarray(at) + o * np.interp(q, t, r)[:, None] + np.array([0, 1, 0]) * (np.interp(q, t, y) - hang)[:, None] + x * (w * s * np.cos(fold) + side * v * v)[:, None]
    color = lambda u, v, p: mix(low, high, np.clip(.6 * v + .35 * (np.abs(u - .5) < .1) + .22 * np.abs(u * 2 - 1), 0, 1)) * tone
    return sheet(form, across, n, color, "frond", sway=lambda u, v: .01 + sway * v ** 1.4, up=True)


def _coconut(young):
    c = _tones(7); k = .62 if young else 1.0
    if young:  # No trunk to speak of yet: long fronds straight from a swollen foot, one still a spear.
        top = np.array([.04, .55, .01]); path = [(0, .02, 0), (0, .10, 0), (.02, .34, 0), top]; radii = [.115, .12, .085, .06]; rings = 6; crown = [(5, .74, .165, .98, 1.45, 6), (3, .66, .13, 1.30, .95, 5)]
    else:
        top = np.array([.22, 2.50, .05]); path = [(0, .02, 0), (-.01, .22, 0), (.00, .9, .01), (.09, 1.75, .02), top]; radii = [.175, .125, .095, .082, .074]; rings = 17; crown = [(6, .98, .235, .84, 1.85, 7), (4, .84, .19, 1.12, 1.65, 6)]
    parts = [tube(path, radii, lambda u, v, p: mix("a98a66", "c0a07a", v) * (1 - .20 * (np.rint(v * rings) % 2))[:, None], "bark", sides=8, rings=rings, close=False, bumps=lambda u, v: (.012 if not young else .008) * (np.rint(v * rings) % 2) - .003)]
    parts.append(tube([top - [0, .08 * k, 0], top + [0, .02, 0], top + [0, .16 * k, 0], top + [0, .28 * k, 0]], [.075 * k + .01, .11 * k, .075 * k, .008], lambda u, v, p: mix("a08a52", "8fb75a", v), "bark", sides=7, rings=3, close=False, sway=.006))
    for row, (n, long, wide, lift, bend, lobes) in enumerate(crown):
        for i in range(n):
            a = i * 2 * np.pi / n + .35 + row * .5; parts.append(_frond(top + [0, .05 * k + .05 * k * row, 0], a, long * c(.05), wide, lift + .10 * np.sin(i * 2.6), bend, lobes, "4a8a3c" if row == 0 else "5c9c44", "cfe07c", .055, across=4 if row == 0 else 2, side=.06 * np.sin(i * 1.9), tone=c()))
    if young: parts.append(_leaf(top + [0, .08, 0], .8, .50, .030, 1.50, .12, "8fb75a", "dbe892", "lance", across=2, along=3, sway=.03, stuff="smooth"))
    return parts


def _coconut_gift():
    parts = []; top = np.array([.22, 2.55, .05])
    for i in range(4):
        a = i * np.pi / 2 + .4; o = _out(a); at = top + o * .155 + [0, -.145, 0]; green = i % 2; way = unit(o * .25 + [0, 1, 0])
        parts.append(_stem([top + o * .05 + [0, .02, 0], top + o * .13 + [0, .055, 0], at + way * .10], [.014, .014, .012], "b9a05c", rings=3, sides=5))
        low, high = ("7f9a3e", "b6c75c") if green else ("9a6432", "cf9a58")
        parts.append(_lathe(at, way, [(0, -.122), (.055, -.098), (.092, -.035), (.094, .025), (.060, .085), (.02, .105)], lambda v, u, low=low, high=high: mix(low, high, step(0, .9, v)), sides=12))
        for j in range(3): b = j * 2.1 + i; parts.append(_leaf(at + way * .090, b, .055, .030, -.15, .75, "8a7a45", "c4b468", "dart", across=2, along=2, stuff="smooth", sway=0, up=False))
    for p in parts: p["extras"][:, 0] = .008
    return parts


# --- Screw pine: on stilts, with heads of long keeled leaves that wind round, and orange fruit on stalks ---------------------------


def _pandan_head(at, n, long, wide, c, twist0=0.0):
    out = []
    for j in range(n):
        f = (j + .5) / n; a = j * GOLD + twist0; out.append(_leaf(at + [0, .03 * (1 - f), 0], a, long * (.86 + .22 * f) * c(.06), wide, 1.42 - 1.05 * f, 2.0 - .30 * f, mix("4f8a40", "6fa04c", 1 - f) * c(), "d6e592", "blade", fold=.55, roll=.1, across=2, along=5, sway=.035, side=.05, stuff="smooth", rib=.0, rim=.22))
    return out


def _pandanus(young):
    c = _tones(8); bark = lambda u, v, p: mix("a58a6c", "bda384", v); parts = []
    if young:
        top = np.array([0, .60, 0]); parts.append(tube([(0, .20, 0), (0, .42, 0), top], [.050, .048, .040], bark, "bark", sides=7, rings=3, close=False))
        for i in range(4): a = i * np.pi / 2 + .4; parts.append(_stem([(0, .33, 0), _out(a) * .09 + [0, .22, 0], _out(a) * .16 + [0, .02, 0]], [.026, .022, .020], bark, rings=3, sides=5, stuff="bark"))
        return parts + _pandan_head(top, 15, .46, .036, c)
    fork = np.array([0, 1.0, 0])
    parts.append(tube([(0, .46, 0), (.005, .60, 0), (.01, .75, 0), fork + [0, .04, 0]], [.012, .078, .082, .072], lambda u, v, p: bark(u, v, p) * (1 - .13 * (np.rint(v * 8) % 2))[:, None], "bark", sides=8, rings=8, close=False))
    for i in range(7):
        a = i * 2 * np.pi / 7; h = .62 + .10 * (i % 2); far = .27 + .05 * (i % 2)
        parts.append(_stem([_out(a) * .03 + [0, h, 0], _out(a) * far * .52 + [0, h * .72, 0], _out(a) * far * .88 + [0, h * .36, 0], _out(a) * far + [0, .0, 0]], [.036, .034, .031, .034], bark, rings=4, sides=5, stuff="bark"))
    for i in range(3):
        a = i * 2 * np.pi / 3 + .5; head = fork + _out(a) * .30 + [0, .55 + .17 * i, 0]
        parts.append(tube([fork - [0, .05, 0], fork + _out(a) * .18 + [0, .20, 0], head + [0, .03, 0]], [.058, .050, .044], lambda u, v, p: bark(u, v, p) * (1 - .13 * (np.rint(v * 6) % 2))[:, None], "bark", sides=6, rings=6, close=True))
        parts += _pandan_head(head, 15, .56, .042, c, i)
    return parts


def _pandanus_gift():
    parts = []; fork = np.array([0, 1.0, 0])
    for i in range(2):
        a = i * 2 * np.pi / 3 + .5; at = fork + _out(a) * .36 + [0, .40 + .17 * i, 0]; head = fork + _out(a) * .30 + [0, .55 + .17 * i, 0]
        parts.append(_stem([head + [0, -.03, 0], head + _out(a) * .06 + [0, -.01, 0], at + [0, .11, 0]], [.018, .018, .016], "a5a05a", rings=2, sides=5))
        # Fruit made of many wedges: each knob stands out and its groove is dark.
        lines = [(.0, -.135), (.052, -.125), (.095, -.080), (.116, -.02), (.108, .045), (.075, .10), (.0, .125)]; s = 18
        knob = lambda u, v: np.where((np.rint(u * s) % 2 == 0) & (np.rint(v * 6) % 2 == 1), .085, -.03)
        parts.append(_lathe(at, (0, 1, 0), lines, lambda v, u: mix("cf5a2a", "f9b04e", np.where((np.rint(u * s) % 2 == 0) & (np.rint(v * 6) % 2 == 1), 1, .12)), sides=s, bumps=knob))
        for j in range(4): parts.append(_leaf(at + [0, .105, 0], a + j * 1.57 + .4, .13, .022, .35, 1.0, "9fb35c", "dbe39a", "dart", across=2, along=3, stuff="smooth", sway=0, up=False))
    for p in parts: p["extras"][:, 0] = .008
    return parts


for _id in ("pigface", "sea_spinach", "beach_glory", "sea_daisy", "coconut", "pandanus"): _grow(__name__, _id, globals()["_" + _id], globals()["_%s_gift" % _id])
