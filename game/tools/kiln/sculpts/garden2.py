"""The garden's plants, second half. See garden.py for what each function is and for the helpers."""
from clay import *
from garden import _leaf, _lathe, _stem, _flower, _aim, _out, _tones, _grow, _trumpet, _sways, GOLD

FAR = {}
UP = np.array([0, 1.0, 0])


# --- Taro: heart leaves held out on tall bent stalks, and round ringed roots shouldering out of the soil --------------------------


def _taro(young):
    c = _tones(1); parts = []; n = 5 if young else 9; k = .62 if young else 1.0
    for i in range(n):
        a = i * GOLD + (.5 if young else 0); f = i / (n - 1); r = (.09 + .19 * f) * k; high = (.40 - .10 * f if young else .84 - .42 * f); top = _out(a) * r + UP * high
        parts.append(_stem([_out(a) * .02 + UP * .05, _out(a) * r * .45 + UP * high * .62, top - UP * .01 + _out(a) * .005], [.028 * k + .003, .020 * k + .002, .012], lambda u, v, p: mix("9a6a62", "86a862", step(.05, .75, v)), rings=3, sides=5))
        long = (.20 if young else .315) * (1 - .10 * f)
        parts.append(_leaf(top, a, long, long * .60, -.22 - .15 * f, .75, mix("3f8a60", "56a270", f) * c(), "bfe3a0", "heart", fold=.22, roll=.36, lobe=long * .42, across=6, along=5, sway=.03, rib=.42, rim=.22))
    # A new leaf, still rolled.
    parts.append(_leaf(_out(2.0) * .015 + UP * .05, 2.0, .34 * k + .10, .026, 1.42, .1, "86a862", "cfe6a0", "lance", fold=.8, across=2, along=3, sway=.02, stuff="smooth"))
    return parts


def _taro_gift():
    parts = []; rows = [(0, -.115), (.055, -.105), (.092, -.065), (.108, -.015), (.102, .035), (.080, .078), (.046, .105), (.034, .112)]
    for i in range(3):
        a = i * 2.1 + .5; at = np.array([np.cos(a) * .27, .072, np.sin(a) * .25]); way = unit(_out(a) * .30 + UP)
        ringed = lambda v, u: mix("a87a58", "cfa583", step(.05, .95, v)) * (1 - .34 * (np.rint(v * 7) % 2))[:, None]
        parts.append(_lathe(at, way, np.array(rows) * (1 - .07 * i), ringed, sides=14, bumps=lambda u, v: .045 * np.sin(u * 4 * np.pi + i * 2) - .07 * (np.rint(v * 7) % 2)))
        tip = at + way * .10
        for j in range(3): parts.append(_leaf(tip + _out(j * 2.1 + i) * .012, j * 2.1 + i, .085 - .012 * j, .026, 1.25, .5, "e79aa0", "c9dc92", "dart", fold=.6, across=2, along=3, sway=0, stuff="smooth", up=False))
    return parts


# --- Moonflower: a vine up three sticks, white moons that open at night -----------------------------------------------------------


def _moonflower(young):
    c = _tones(2); parts = []; k = .62 if young else 1.0; turns = 11.0 * (.62 if young else 1)
    for i in range(3):
        a = i * 2 * np.pi / 3; foot = _out(a) * .24 + UP * .02; tip = _out(a + np.pi) * .035 + UP * 1.09 * k; parts.append(_stem([foot, (foot + tip) / 2 + _out(a) * .006, tip], [.021, .019, .015], lambda u, v, p: mix("a08058", "c2a274", v), sides=6, rings=2, stuff="wood", close=True))
    for j in range(2): parts.append(_stem([_out(b) * .032 + UP * (.975 * k + .022 * j) for b in np.linspace(0, 2 * np.pi, 6)], [.011] * 6, "d9c08c", sides=4, rings=6, stuff="rope"))
    vine = lambda t: _out(t * 11.0) * (.25 - .17 * t) + UP * (.05 + t * .98 * k)
    parts.append(_stem([vine(t) for t in np.linspace(0, 1, 11)], np.interp(np.linspace(0, 1, 11), (0, .7, 1), (.020, .016, .007)), lambda u, v, p: mix("8a9a62", "a5c282", v), sides=4, rings=16 if young else 26))
    n = 13 if young else 26
    for i in range(n):
        t = (i + .4) / n * .98
        at = vine(t); a = t * 11.0 + (.75 if i % 2 else -.55); near = min((.28 + j * .13 for j in range(6)), key=lambda q: abs(q - t))
        if not young and abs(t - near) < .07 and abs(a - near * 11) < .75: a = near * 11 + np.copysign(1.0, t - near)  # Clear of the flower.
        size = (.135 + .02 * np.sin(i * 2.2)) * (.9 if young else 1) * (1 - .30 * t)
        stalk = at + _out(a) * .045 + UP * .03
        parts.append(_leaf(stalk, a, size, size * .56, .15 + .1 * np.sin(i * 1.7), .95, mix("3f7a5c", "588f68", t) * c(), "aed4a4", "heart", fold=.28, roll=.25, lobe=size * .36, along=4, sway=.018, rib=.38))
        if i % 2 == 0: parts.append(_stem([at, stalk], [.007, .006], "7f9f6a", sides=3, rings=1))
    if young:  # Buds, twisted shut.
        for t in (.62, .86): at = vine(t); a = t * 11 + .2; parts.append(_lathe(at + _out(a) * .03, _out(a, .9), [(.008, 0), (.014, .03), (.021, .075), (.012, .105), (0, .12)], lambda v, u: mix("a9c79a", "f7f3dc", step(.2, .6, v)), sides=6))
    return parts


def _moonflower_gift():
    parts = []; vine = lambda t: _out(t * 11.0) * (.25 - .17 * t) + UP * (.05 + t * .98)
    for i in range(6):
        t = .28 + i * .13; at = vine(t); o = unit(_out(t * 11.0) + UP * .16)
        parts.append(_stem([at, at + o * .075], [.010, .013], "a9c79a", sides=5, rings=1))
        parts.append(_trumpet(at + o * .055, o, .095, .128, ("dfe6b4", "fbf8e6", "ffffff"), rim=.05, sway=.012, glow=-.55, star="e3ecc0", turn=i))
        parts.append(_lathe(at + o * .078, o, [(.012, 0), (.014, .035), (0, .055)], "f6e7a0", sides=5, sway=.012, glow=-.55))
    return parts


# --- Bird's nest fern: wavy glazed straps in a bowl, dark-ribbed; soft brown croziers in its middle -------------------------------


def _nest_fern(young):
    c = _tones(9); parts = []; n = 9 if young else 17; k = .60 if young else 1.0
    parts.append(_lathe((0, .04, 0), (0, 1, 0), [(.115 * k, 0), (.10 * k, .05 * k), (.05 * k, .065 * k)], "6a4a3a", stuff="bark", sides=8))
    for i in range(n):
        f = (i + .5) / n; a = i * GOLD; long = (.54 + .12 * f) * k; base = mix("4f9e44", "68b050", 1 - f) * c()
        p = _leaf(_out(a) * (.03 + .05 * f) * k + UP * .055, a, long, (.082 + .012 * f) * k, 1.28 - .62 * f, 1.0 - .12 * f, base, "cdea88", "strap", fold=.30, roll=.12, along=7, sway=.022, wave=.013 * k, waves=2.6, stuff="smooth", rib=0, rim=.35)
        u, v = p["uvs"][:, 0], p["uvs"][:, 1]; dark = (np.abs(u - .5) < .1) * (1 - step(.45, .92, v)); p["colors"] = mix(p["colors"], np.broadcast_to(rgb("4e4a30"), p["colors"].shape), .85 * dark)
        parts.append(p)
    return parts


def _nest_fern_gift():
    parts = []
    for i in range(9):
        a = i * GOLD + .5; r = .03 + .012 * i; o = _out(a); tall = .255 + .025 * np.sin(i * 2.3); curl = .056 - .0015 * i; q = np.linspace(0, 5.2, 8)
        foot = o * r * .8 + UP * .055; neck = o * r * 1.6 + UP * tall; mid = neck + o * curl
        tan = lambda v, i=i: mix("9a6436", "c08d56", v) * (1 - .04 * (i % 3))
        parts.append(tube([foot, foot * .45 + neck * .55 + o * .004, neck], [.023, .021, .020], lambda u, v, p: tan(v), "hair", sides=5, rings=2, close=False, sway=lambda u, v: .005 * v))
        parts.append(tube([mid + (-o * np.cos(b) + UP * np.sin(b)) * curl * (1 - .13 * b) for b in q], np.linspace(.020, .012, len(q)), lambda u, v, p: mix(np.broadcast_to(tan(np.ones(1)), p.shape), "ecc995", step(0, .9, v)), "hair", sides=5, rings=7, sway=lambda u, v: .005 + .004 * v))
    return parts


# --- Ginger: leaning canes with leaves in two ranks, and red cones of cupped bracts ------------------------------------------------


def _ginger(young):
    c = _tones(10); parts = []; n = 4 if young else 6; k = .62 if young else 1.0
    for i in range(n):
        a = i * GOLD; foot = _out(a) * .12 * (k + .1) + UP * .04; tall = (.98 + .08 * np.sin(i * 2.0)) * k; top = foot + _out(a) * .20 * k + UP * tall; bent = foot * .5 + top * .5 - _out(a) * .035 * k + UP * .02
        line = lambda t: (1 - t) ** 2 * foot + 2 * t * (1 - t) * (2 * bent - (foot + top) / 2) + t * t * top
        parts.append(_stem([line(t) for t in (0, .33, .66, 1)], np.array([.030, .025, .020, .010]) * (k + .08), lambda u, v, p: mix("a86a52", "8fae56", step(0, .35, v)), rings=5, sides=5))
        many = 5 if young else 7
        for j in range(many):
            t = .30 + .66 * j / (many - 1); way = a + 1.57 + (-.45 if j % 2 else np.pi + .45); long = (.36 - .05 * abs(j - 2.5) / 2.5) * k * (1.1 if young else 1)
            parts.append(_leaf(line(t), way, long, .066 * k + .006, .85 + .20 * t, 1.55, mix("2f8048", "45975a", t) * c(), "b8df86", "lance", fold=.40, roll=.12, across=4 if not young else 2, along=4, sway=.03, rib=.45))
        parts.append(_leaf(top - UP * .02, a, .22 * k, .042 * k, 1.05, .6, "5aa35c", "cbe88f", "lance", fold=.6, across=2, along=3, sway=.03))
    return parts


def _ginger_gift():
    parts = []
    for i in range(3):
        a = i * 2 * np.pi / 3 + .6; head = _out(a) * .31 + UP * (.62 + .13 * i); one = []
        parts.append(_stem([_out(a) * .19 + UP * .02, _out(a) * .285 + UP * head[1] * .5, head + UP * .02], [.019, .017, .019], "86a24e", rings=3, sides=5))
        for row, (y, n, long, lift, bend) in enumerate(((-.030, 7, .118, .25, -.35), (.008, 7, .115, .55, -.05), (.048, 6, .105, .85, .15), (.088, 5, .088, 1.12, .15))):
            for j in range(n):
                b = (j + .5 * row) * 2 * np.pi / n + i; one.append(_leaf(head + UP * y + _out(b) * .010, b, long, .043 - .003 * row, lift, bend, mix("b81f38", "d8324a", row / 3), "ff9a90", "round", fold=.45, roll=.1, across=2, along=3, sway=0, stuff="petal", up=False, rim=.12, rib=0, tone=1 - .06 * (j % 2)))
        one.append(_lathe(head + UP * .06, UP, [(.030, 0), (.034, .05), (.018, .10), (0, .125)], lambda v, u: mix("d8324a", "ffb0a0", v), sides=6)); parts += one
        for p in one: p["extras"][:, 0] = .010
    return parts


# --- Banana: a stout wrapped trunk, great arching paddles torn by the wind, one hanging bunch ---------------------------------------


def _banana(young):
    c = _tones(11); parts = []; k = .62 if young else 1.0; top = np.array([.02, 1.10, 0]) * k
    parts.append(tube([(0, .02, 0), (.0, .14 * k, 0), (.012 * k, .55 * k, 0), top], np.array([.135, .118, .092, .060]) * (k + .04), lambda u, v, p: mix("8a8a4e", "b2c86a", step(0, .9, v)) * (1 - .13 * (np.sin(u * 2 * np.pi * 2 + v * 9) > .35))[:, None], "smooth", sides=9, rings=8, close=False, bumps=lambda u, v: .007 * k * np.sin(u * 2 * np.pi * 2 + v * 9)))
    parts.append(_leaf(top - UP * .05, 2.2, .52 * k, .030 * k, 1.45, .25, "7fae4a", "e2f09a", "lance", fold=.9, across=2, along=3, sway=.03, stuff="smooth"))
    for i in range(5 if young else 8):
        a = i * (2 * np.pi / 5 if young else GOLD) + .3; f = i / 8; long = ((.78 if young else .67) - .08 * f) * k
        parts.append(_leaf(top - UP * (.02 + .03 * f), a, long, (.158 - .02 * f) * k, 1.22 - .50 * f, 1.95 - .25 * f, mix("4f9e40", "66ae48", 1 - f) * c(), "dcef92", "paddle", fold=.40, roll=.22, along=8, sway=.045, nip=.20 if i % 3 else .06, rib=.5, start=.02))
    return parts


def _banana_gift():
    parts = []; hang = np.array([.24, 1.10, .20]); o = unit(np.array([.24, 0, .20])); hand = lambda v, u: mix("b9b445", "f7d655", step(.05, .4, v)) * (1 - .35 * step(.93, 1, v))[:, None]
    parts.append(_stem([(.03, 1.10, .02), hang * [.62, 1, .62] + UP * .10, hang + UP * .05, hang - UP * .16 + o * .01, hang - UP * .43 + o * .02], [.028, .029, .026, .021, .014], "93a552", rings=8, sides=6))
    for ring in range(3):
        n = 7 - ring
        for j in range(n):
            b = j * 2 * np.pi / n + ring * .5; w = _out(b); at = hang + UP * (-.075 - ring * .098) + w * .018; s = 1 - .10 * ring
            parts.append(tube([at, at + (w * .058 - UP * .012) * s, at + (w * .092 + UP * .030) * s, at + (w * .092 + UP * .098) * s], [.014, .026 * s, .027 * s, .008], lambda u, v, p: hand(v, u), "smooth", sides=5, rings=4, close=False))
    bell = hang + o * .02 - UP * .42
    parts.append(_lathe(bell, -UP, [(.018, -.01), (.047, .025), (.050, .065), (.030, .115), (0, .14)], lambda v, u: mix("7a2f50", "a8486c", v), sides=8))
    parts.append(_leaf(bell - UP * .005, .8, .12, .042, .15, 1.2, "c25a78", "8c3a5a", "round", fold=-.3, across=4, along=3, stuff="petal", up=False, rib=0))
    for p in parts: p["extras"][:, 0] = .010 * step(1.2, .7, p["points"][:, 1])
    return parts


# --- Lilly pilly: a clipped-looking round head of glossy leaves, coppery where they are new, hung with pink berries ------------------


def _lilly_pilly(young):
    c = _tones(12); k = .62 if young else 1.0; r = np.random.default_rng(3); parts = []
    parts.append(tube([(0, .02, 0), (.01, .12, 0), (.05 * k, .55 * k, 0), (0, 1.15 * k, .03 * k)], np.array([.135, .095, .068, .055]) * (k + .05), lambda u, v, p: mix("7f5c48", "a47c62", v), "bark", sides=8, rings=6, close=False))
    if not young:
        for i in range(3): a = i * 2.1 + .8; parts.append(_stem([(.03, .72, .01), _out(a) * .15 + UP * .92, _out(a) * .24 + UP * 1.12], [.042, .034, .026], "8f6a54", rings=2, sides=5, stuff="bark"))
    pads = [((0, .87, 0), .20, .19), ((.11, .70, .06), .16, .15), ((-.10, .71, -.05), .165, .15), ((0, 1.05, .01), .135, .15)] if young else \
        [((.02, 1.74, .01), .235, .25), ((.17, 1.52, .12), .245, .22), ((-.19, 1.50, .08), .24, .22), ((.02, 1.50, -.20), .24, .22), ((.20, 1.20, -.08), .225, .19), ((-.16, 1.17, -.14), .225, .19), ((-.10, 1.18, .19), .225, .19), ((.12, 1.13, .17), .20, .17)]
    P = space((-.5, .4 if young else .85, -.5), (.5, 1.3 if young else 2.1, .5), .022 if young else .026); d = None
    for at, w, h in pads: b = ball(P, at, (w, h, w)); d = b if d is None else melt(d, b, .05)
    low, high = (.5, 1.2) if young else (.95, 2.0)
    def green(p, n):
        new = step(.15, .75, noise(p, .30 * k + .05, 4, 1)) * step(.0, .7, n[:, 1])
        return mix(mix("2f6f45", "7fb562", np.clip(.6 * step(-.5, 1, n[:, 1]) + .4 * step(low, high, p[:, 1]), 0, 1)), "c9785a", new * .75)
    parts.append(cast(d, P, tris=330 if young else 760, color=green, stuff="leaf_clump", sway=lambda p: .02 * step(low - .1, high, p[:, 1]) + .004))
    n = 14 if young else 34
    for i in range(n):  # Leaves that stand out from the head, so its edge is leafy.
        y = 1 - (i + .5) / n * 1.55; ring = np.sqrt(max(0, 1 - y * y)); a = i * GOLD; w = np.array([np.cos(a) * ring, y, np.sin(a) * ring])
        mid = np.array([0, .86 if young else 1.45, 0]); t = np.linspace(0, .75, 90); line = mid + w * t[:, None]; inside = np.min([np.linalg.norm((line - at) / [ww, h, ww], axis=1) for at, ww, h in pads], 0) < 1
        at = line[np.where(inside)[0].max()] - w * .025; new = i % 5 == 1
        parts.append(_leaf(at, a + .5 * np.sin(i * 2), .145 * (k + .12), .045 * (k + .12), np.arcsin(np.clip(y, -.6, 1)) * .75 + .25, .8, mix("b8573f" if new else "2f7a48", "b8573f" if new else "3f8f50", .5) * c(), "f0a878" if new else "a5d47c", "ovate", fold=.4, roll=.2, across=2, along=4, sway=.028, stuff="smooth"))
    return parts


def _lilly_pilly_gift():
    parts = []
    for i in range(10):
        a = i * 2 * np.pi / 10 + .2; at = _out(a) * .425 + UP * (1.32 + .22 * np.sin(i * 2.6)); top = at + UP * .075 - _out(a) * .05
        parts.append(_stem([top - _out(a) * .05, top, at + UP * .01], [.007, .008, .007], "8a7a4c", rings=1, sides=3))
        for j in range(3):
            q = at + _out(a + j * 2.1 + i) * .037 - UP * (.028 * j + .02); low, high = [("c23a80", "ee79ad"), ("d1498c", "f590bd"), ("b52f74", "e8649f")][j]
            parts.append(_lathe(q, _out(j * 2.1 + a, 3.2), [(0, -.053), (.047, -.026), (.047, .022), (.0, .044)], lambda v, u, low=low, high=high: mix(low, high, step(.1, .8, v)), sides=7))
    for p in parts: p["extras"][:, 0] = .014
    return parts


# --- Silver grass: an arching fountain of pale blades, and soft cream plumes ---------------------------------------------------------


def _silver_grass(young):
    c = _tones(13); parts = []; n = 24 if young else 50; k = .62 if young else 1.0
    for i in range(n):
        f = (i + .5) / n; a = i * GOLD; long = (.575 + .05 * np.sin(i * 1.9)) * k * (1.02 if f > .3 else .92)
        parts.append(_leaf(_out(a) * .13 * k * np.sqrt(f) + UP * .05, a + .2 * np.sin(i * 3.1), long * (1 - .10 * f), .023 * (k + .12), 1.50 - .46 * f, .35 + 1.15 * f, mix("8a9a72", "a5b088", 1 - f) * c(), "eef0d8", "blade", fold=.5, roll=.0, across=2, along=4, sway=.035, stuff="smooth", rib=.15, rim=0, side=.03 * np.sin(i * 2.3)))
    return parts


def _silver_grass_gift():
    parts = []
    for i in range(8):
        a = i * GOLD + .4; o = _out(a); top = o * (.11 + .017 * i) + UP * (.78 + .03 * (i % 3))
        parts.append(_stem([o * .04 + UP * .04, top * .55 + UP * .02, top], [.010, .009, .008], "cfc48c", rings=2, sides=4, stuff="smooth"))
        t = np.linspace(0, 1, 7); c = top + o * (.10 * t ** 2)[:, None] + UP * (.235 * t - .03 * t ** 2)[:, None]
        parts.append(tube(c, [.012, .030, .038, .036, .029, .019, .004], lambda u, v, p: mix("d6c28e", "fffbe9", step(0, .55, v)) * (1 - .05 * (np.rint(v * 6) % 2))[:, None], "feather", sides=7, rings=6, close=False))
    return _sways(parts, .035, .3, 1.0)


# --- Paper daisy: stiff cupped flowers with a high golden button, in pink, cream and gold ----------------------------------------------


def _paper_daisy(young):
    c = _tones(14); parts = []; n = 13 if young else 30; k = .66 if young else 1.0
    for i in range(n):
        f = (i + .5) / n; a = i * GOLD; long = (.24 + .03 * np.sin(i * 1.7)) * k
        parts.append(_leaf(_out(a) * .27 * k * np.sqrt(f) + UP * (.06 - .02 * f), a, long, .030 * (k + .1), 1.45 - .65 * f, .55, mix("7f9a6c", "93aa78", f) * c(), "dbe4b4", "lance", fold=.5, roll=.15, across=2, along=4, sway=.010))
    if young:
        for i in range(2):
            a = i * 2.8 + .7; top = _out(a) * .06 + UP * (.17 + .02 * i); parts.append(_stem([_out(a) * .02 + UP * .05, top], [.008, .008], "93a877", rings=1)); parts.append(_lathe(top - UP * .01, _out(a, 5), [(.012, 0), (.030, .018), (.026, .040), (0, .058)], lambda v, u, i=i: mix("dcd3a8", ("f3a9b8", "f3cf5a")[i], v), sides=7))
    return parts


def _paper_daisy_gift():
    parts = []
    for i in range(8):
        a = i * GOLD + .2; r = .11 * np.sqrt(i); top = _out(a) * r * 1.12 + UP * (.42 + .05 * (i % 3)); low, high = (("e8879c", "ffc9d2"), ("fbeccb", "ffffff"), ("e0a832", "ffe27a"))[i % 3]
        one = [_stem([_out(a) * r * .9 + UP * .05, top], [.010, .011], "93a877", rings=1, sides=4)]
        one += _flower(top, _out(a) * r * 1.2 + UP, [(8, .112, .036, .22, .10, 2, "dart"), (6, .088, .034, .62, -.05, 2, "dart")], low, high, (.036, .040, "c47a1e", "f2b63a"), turn=i * 1.3, stuff="smooth" if i % 3 == 1 else "petal", rib=0, rim=.05, fold=.35, start=.010, round=6)
        parts += _sways(one, .02, .08, .5)
    return parts


# --- Coast rosemary: a round grey-green cushion on a few stems, stars of white with a lilac throat ----------------------------------------


def _coast_rosemary(young):
    c = _tones(15); k = .62 if young else 1.0; parts = []; mid = np.array([0, .53 * k + .01, 0])
    for i in range(4 if young else 5): a = i * 2 * np.pi / (4 if young else 5); parts.append(_stem([_out(a) * .03 + UP * .04, _out(a) * .12 * k + UP * (.20 * k + .02), _out(a) * .19 * k + UP * .42 * k], np.array([.036, .030, .022]) * (k + .1), "a08a74", rings=2, sides=5, stuff="bark"))
    P = space((-.45 * k, .10 * k, -.45 * k), (.45 * k, .98 * k, .45 * k), .024 * k); d = ball(P, mid, np.array([.305, .29, .305]) * k)
    for i in range(11): y = 1 - (i + .5) / 11 * 1.6; q = np.sqrt(max(0, 1 - y * y)); d = melt(d, ball(P, mid + np.array([np.cos(i * GOLD) * q, y * .92, np.sin(i * GOLD) * q]) * .22 * k, .135 * k), .035 * k)
    parts.append(cast(d, P, tris=230 if young else 420, color=lambda p, n: mix("5c785a", "a3b592", np.clip(.65 * step(-.6, 1, n[:, 1]) + .35 * step(.25 * k, .9 * k, p[:, 1]), 0, 1)), stuff="leaf_clump", sway=lambda p: .008 * step(.2, .9, p[:, 1])))
    n = 34 if young else 90
    for i in range(n):
        y = 1 - (i + .5) / n * 1.55; q = np.sqrt(max(0, 1 - y * y)); a = i * GOLD; w = np.array([np.cos(a) * q, y, np.sin(a) * q]); at = mid + w * .305 * k
        parts.append(_leaf(at, a, .115 * k + .012, .020 * k + .003, np.arcsin(np.clip(y, -1, 1)) * .85 + .35 + .2 * np.sin(i * 1.3), .35, mix("6f8a6a", "8aa080", .5 + .5 * np.sin(i * 2.9)) * c(), "dbe5cc", "dart", fold=.5, across=2, along=2, sway=.014, stuff="smooth"))
    return parts


def _coast_rosemary_gift():
    parts = []; mid = np.array([0, .52, 0])
    for i in range(20):
        y = .95 - i * .055; q = np.sqrt(max(0, 1 - y * y)); a = i * GOLD + .8; w = np.array([np.cos(a) * q, y, np.sin(a) * q]); at = mid + w * .375
        f = _flower(at, w + UP * .1, [(5, .068, .034, .30, .45, 2, "petal")], "f3ecfc", "ffffff", None, turn=i * 1.7, start=.004, rim=.35, sway=.012, stuff="smooth"); f.append(_lathe(at, w, [(.015, .002), (0, .022)], lambda v, u: mix("9a78c8", "f4df9a", v), sides=5, sway=.012)); parts += f
    return parts


# --- Finger lime: a small open tree, tiny shining leaves, long limes that hang on threads ---------------------------------------------------


def _finger_lime(young):
    c = _tones(16); k = .62 if young else 1.0; parts = []; bark = lambda u, v, p: mix("7a6a4c", "9a8c62", v)
    parts.append(tube([(0, .02, 0), (.01, .12, 0), (.035 * k, .45 * k, 0), (-.02 * k, .98 * k, .02 * k), (.0, 1.16 * k, .02 * k)], np.array([.070, .050, .038, .024, .013]) * (k + .06), bark, "bark", sides=7, rings=8, close=False))
    n = 6 if young else 10
    for i in range(n):
        a = i * GOLD; f = i / (n - 1); y = (.40 + .68 * f) * k; far = (.36 - .19 * f) * k; o = _out(a); start = np.array([.02 * k, y, .01 * k]); tip = o * far + UP * (y + (.19 + .06 * f) * k)
        path = [start, start * .45 + tip * .55 - UP * .02 * k, tip]; parts.append(_stem(path, np.array([.021, .016, .008]) * (k + .1), bark, rings=2, sides=4, stuff="bark"))
        for j in range(11 if not young else 7):
            t = .22 + .78 * j / (10 if not young else 6); at = (start * (1 - t) + tip * t) - UP * .045 * k * np.sin(t * np.pi) * .6; b = a + (1.15 if j % 2 else -1.15) * (1 - .8 * (t > .97)) + .3 * np.sin(j + i)
            parts.append(_leaf(at, b, (.125 + .012 * np.sin(i + j * 2)) * (k + (.30 if young else .12)), .040 * (k + (.34 if young else .12)), .65 + .25 * np.sin(j * 2.1 + i), .85, mix("2f7a40", "4c9650", .5 + .5 * np.sin(j * 1.9 + i)) * c(), "a9d878", "ovate", fold=.35, roll=.15, across=2, along=3, sway=.018, stuff="smooth", rim=.12))
    return parts


def _finger_lime_gift():
    parts = []; pairs = (("8fb53c", "cfe06a"), ("b8445a", "ef8f8a"), ("5f9434", "a9cc58"))
    for i in range(10):
        a = i * GOLD + .2; at = _out(a) * (.33 - .012 * i) + UP * (.55 + .07 * i); low, high = pairs[i % 3]
        parts.append(_stem([at + UP * .055 - _out(a) * .03, at + UP * .03, at - UP * .01], [.007, .008, .009], "8a8a50", rings=1, sides=3))
        w = np.array([.12, -1, .05]); parts.append(_lathe(at, w, [(.010, 0), (.026, .018), (.037, .065), (.036, .115), (.022, .158), (.008, .176), (0, .182)], lambda v, u, low=low, high=high: mix(high, low, step(.1, .95, v)) * (1 - .08 * (np.rint(u * 8) % 2))[:, None], sides=8, bumps=lambda u, v: .05 * np.where(np.rint(u * 8) % 2 == 0, 1, -1)))
    for p in parts: p["extras"][:, 0] = .012
    return parts


# --- Banksia: a crooked old trunk, whorls of saw leaves, candles of gold standing in them ------------------------------------------------------


def _heads(k=1.0):
    return [_out(i * GOLD) * (.44 - .03 * i) * k + UP * (1.42 + .13 * i) * k for i in range(6)]


def _banksia(young):
    c = _tones(17); k = .62 if young else 1.0; parts = []; bark = lambda u, v, p: mix("8a705e", "ab9280", v)
    parts.append(tube([(0, .02, 0), (.01, .10, 0), np.array([.10, .55, .02]) * k, np.array([-.04, 1.02, 0]) * k, np.array([.04, 1.38, .02]) * k], np.array([.165, .120, .088, .072, .045]) * (k + .05), bark, "bark", sides=8, rings=8 if young else 11, close=False, bumps=lambda u, v: .009 * np.sin(u * 4 * np.pi + v * 7)))
    heads = [h for i, h in enumerate(_heads(k)) if not young or i in (0, 1, 2, 5)]
    for i, h in enumerate(heads):
        parts.append(_stem([UP * (.90 + .07 * i) * k + [.0, 0, 0], h * [.62, .92, .62], h + UP * .02], np.array([.048, .036, .022]) * (k + .06), bark, rings=3 if young else 4, sides=5, stuff="bark"))
        n = 7 if young else 11
        for j in range(n):
            f = (j + .5) / n; b = j * GOLD + i; parts.append(_leaf(h - UP * .035 * f, b, (.265 - .04 * (1 - f)) * (k + .04), .044 * (k + (.5 if young else .1)), 1.0 - .92 * f, .45, mix("44703f", "63895a", 1 - f) * c(), "b9cc96", "saw", fold=.30, roll=.1, across=2, along=4 if young else 5, nip=.34, sway=.022, stuff="smooth", rib=.4, rim=.18))
        if young: parts.append(_lathe(h + UP * .0, UP, [(.018, 0), (.026, .03), (.018, .07), (0, .085)], lambda v, u: mix("a9b36a", "e3cf7a", v), stuff="cone_scale", sides=5, sway=.012))
    return parts


def _banksia_gift():
    parts = []
    for i, h in enumerate(_heads()[:5]):
        rows = [(.030, -.005), (.060, .012), (.073, .045), (.076, .085), (.075, .125), (.072, .165), (.064, .205), (.045, .240), (.0, .262)]
        s = 10; odd = lambda u, v: (np.rint(u * s) + np.rint(v * 8)) % 2 == 0
        parts.append(_lathe(h + UP * .005, UP + _out(i * GOLD) * .12, rows, lambda v, u: mix(mix("d0702a", "f3b23c", step(.0, .55, v)), "ffe08a", np.where(odd(u, v), .45, 0) * step(.1, .4, v)), stuff="cone_scale", sides=s, bumps=lambda u, v: np.where(odd(u, v), .075, -.045)))
    for p in parts: p["extras"][:, 0] = .014
    return parts


# --- Grass tree: a black stump in a skirt of straw, a burst of fine leaves, one tall cream spear ------------------------------------------------


def _grass_tree(young):
    c = _tones(18); k = .62 if young else 1.0; parts = []; h = .53 * k; top = np.array([0, h, 0]); rings = 5 if young else 10
    parts.append(tube([(0, .02, 0), (.01, .10, 0), (.02 * k, .30 * k, 0), top], np.array([.165, .150, .128, .115]) * (k + .03), lambda u, v, p: mix("3f3533", "6e5850", (np.rint(v * rings) % 2) * .8 + .1), "bark", sides=9, rings=rings, close=False, bumps=lambda u, v: .012 * (np.rint(v * rings) % 2) * k))
    parts.append(_lathe(top - UP * .02, UP, [(.115 * k, 0), (.09 * k, .06 * k), (0, .09 * k)], "7f8a4a", sides=8))
    for i in range(9 if young else 15):  # Old leaves, hanging dry.
        a = i * GOLD; parts.append(_leaf(top + _out(a) * .07 * k, a, .36 * k, .022 * k, -.35 - .1 * (i % 3), .95, "b9925a", "e3cc94", "blade", fold=.4, across=2, along=3, sway=.012, stuff="straw", start=.02))
    n = 46 if young else 104
    for i in range(n):
        f = (i + .5) / n; a = i * GOLD; lift = 1.45 - 1.62 * f; parts.append(_leaf(top + UP * .03 * k, a, .60 * k * c(.10), .0135 * (k + .2), lift, .42 + .25 * np.sin(f * np.pi), mix("5c8a3c", "7fa850", 1 - f) * c(.09), "d3e49a", "blade", fold=.5, across=2, along=3, sway=.045, stuff="smooth", rib=.1, rim=0, start=.02))
    return parts


def _grass_tree_gift():
    parts = [_stem([(0, .60, 0), (.01, 1.0, 0), (.008, 1.36, 0)], [.028, .026, .026], lambda u, v, p: mix("8a8a4a", "b0a060", v), rings=3, sides=6)]; s, n = 10, 19; v_ = np.linspace(0, 1, n + 1)
    rad = np.interp(v_, (0, .04, .15, .55, .85, .96, 1), (.030, .046, .054, .054, .040, .024, 0)); odd = lambda u, v: (np.rint(u * s) % 2 == 0) & (np.rint(v * n) % 2 == 0)
    spear = tube(np.c_[.008 + .010 * v_ ** 2, 1.30 + .88 * v_, 0 * v_], rad, lambda u, v, p: mix("cfa666", "fffdf0", np.where(odd(u, v), 1, .72) * step(-.1, .12, v)), "cone_scale", sides=s, rings=n, close=False, bumps=lambda u, v: np.where(odd(u, v), .010, -.002) * (v < .97))
    return _sways(parts + [spear], .03, .7, 2.2)


for _id in ("taro", "moonflower", "nest_fern", "ginger", "banana", "lilly_pilly", "silver_grass", "paper_daisy", "coast_rosemary", "finger_lime", "banksia", "grass_tree"): _grow(__name__, _id, globals()["_" + _id], globals()["_%s_gift" % _id])
