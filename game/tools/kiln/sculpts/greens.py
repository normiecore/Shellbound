"""Low plants: dune grass, reeds, ferns, flowering shrubs and a water lily."""
from clay import *
from trees import _frond, _leafy

FAR = {"shrub_pink": (.4, .16, 130), "shrub_white": (.4, .16, 130), "water_lily": (.4, .08, 70)}
GOLD = 2.39996  # The turn between one leaf and the next that never lines up.


def _blade(at, yaw, long, wide, lift, bend, low, high, sway, along=3, stuff="leaf"):
    """A thick bent grass blade with a fold down its middle and a rounded taper."""
    t = np.linspace(0, 1, 41); a = lift - bend * t ** 1.5
    r, y = (np.r_[0, np.cumsum(k((a[1:] + a[:-1]) / 2))] * long / 40 for k in (np.cos, np.sin))
    out, side = np.array([np.sin(yaw), 0, np.cos(yaw)]), np.array([np.cos(yaw), 0, -np.sin(yaw)])
    def shape(u, v):
        s = u * 2 - 1; w = wide * np.interp(v, [0, .3, .7, 1], [.62, 1, .80, 0]) * s; b = np.interp(v, t, a); up = .45 * np.abs(w)
        return np.asarray(at) + out * (np.interp(v, t, r) - np.sin(b) * up)[:, None] + side * w[:, None] + np.array([0, 1, 0]) * (np.interp(v, t, y) + np.cos(b) * up)[:, None]
    return sheet(shape, 2, along, lambda u, v, p: mix(low, high, v), stuff, sway=lambda u, v: sway * v ** 1.5, up=True)


def dune_grass():
    r = np.random.default_rng(4); parts = []; many = 24
    for i in range(many):
        a = i * GOLD; far = ((i + .5) / many) ** .6
        parts.append(_blade((np.sin(a) * .10 * far, -.03, np.cos(a) * .10 * far), a + .2 * r.normal(), .80 - .20 * far + .05 * r.normal(), .024, 1.52 - .40 * far, .35 + 1.15 * far, "7f9a55", "e6d894" if i % 3 else "c9cd80", .06))
    for a, high, lean in ((.5, .80, .16), (2.7, .72, .20), (4.6, .66, .15)):  # Seed heads, nodding outwards.
        o = np.array([np.sin(a), 0, np.cos(a)]); foot = o * .03 - [0, .03, 0]; e = o * lean + [0, high - .16, 0]; d = unit(o * .55 + [0, 1, 0]); side = np.cross(o, [0, 1, 0]); up = np.cross(side, d)
        parts.append(tube([foot, e], [.008, .007], "b9b26c", "smooth", sides=3, rings=1, close=False, sway=lambda u, v: .045 * v))
        def head(u, v):
            k = np.rint(v * 3).astype(int); w = np.array([.004, .024, .020, 0])[k]
            return e + d * np.array([-.01, .05, .11, .18])[k][:, None] + (side * np.cos(u * 2 * np.pi)[:, None] + up * np.sin(u * 2 * np.pi)[:, None]) * w[:, None]
        parts.append(sheet(head, 4, 3, lambda u, v, p: mix("cda65c", "f0dc9c", v), "cone_scale", wrap=True, sway=lambda u, v: .045 + .015 * v))
    return parts


def reeds():
    r = np.random.default_rng(2); parts = []
    for i in range(9):
        a = i * GOLD + .6; far = .4 + .6 * i / 8
        parts.append(_blade((np.sin(a) * .13 * far, -.05, np.cos(a) * .13 * far), a, 1.22 - .32 * far + .06 * r.normal(), .038, 1.52 - .14 * far, .15 + .75 * far, "4f7d44", "b9c873", .07))
    for x, z, top, lean in ((-.02, .02, 1.05, -.06), (.10, .05, .86, .13), (-.09, .06, .70, -.15)):
        foot = np.array([x, -.05, z]); e = np.array([x + lean, top, z + .02]); d = unit(e - foot)
        parts.append(tube([foot, e], [.013, .011], "7f9350", "smooth", sides=3, rings=1, close=False, sway=lambda u, v, y=top: .05 * (v * y) ** 1.5))
        def head(u, v):
            k = np.rint(v * 3).astype(int); q = e + d * np.array([-.025, .0, .19, .235])[k][:, None]; w = np.array([.010, .043, .041, .006])[k]
            return q + np.stack([np.cos(u * 2 * np.pi) * w, 0 * w, np.sin(u * 2 * np.pi) * w], -1)
        parts.append(sheet(head, 6, 3, lambda u, v, p: mix("6b3f2a", "95603a", v), "cloth", wrap=True, sway=lambda u, v, y=top: .05 * (y + .2 * v) ** 1.5))
    return parts


def _fern(long, wide, seed, low, high, outer, inner):
    """A full rosette: a low ring, a higher one between, and short upright fronds in the middle."""
    r = np.random.default_rng(seed); parts = []; o = np.zeros(3)
    for i in range(outer):
        up = i % 2; a = (i + .12 * r.normal()) * 2 * np.pi / outer + seed
        parts.append(_frond(o, a, long * (.98 if up else .92) * (1 + .04 * r.normal()), wide, 1.27 if up else .92, 1.75 if up else 1.45, 4, mix(low, high, .12 * up), high, .05, fold=.35, across=2, narrow=.12, swept=.7, lobe=(.72, 1.12)))
    for i in range(inner):
        a = i * 2 * np.pi / inner + seed + .3
        parts.append(_frond(o, a, long * (.80 + .06 * (i % 2)), wide * .8, 1.45, .85, 4, mix(low, high, .5), mix(high, "e4f0a0", .3), .05, fold=.35, across=2, narrow=.12, swept=.7, lobe=(.72, 1.12)))
    return parts


def fern_a():
    return _fern(1.08, .092, 1, "3a7d4c", "a3cf66", 10, 4)


def fern_b():
    return _fern(.68, .066, 6, "3f8450", "b2d670", 9, 3)


def _flower(at, n, size, heart, petal, rim, sway, glow, great=True):
    """Five petals in one cupped dish that starts in the leaves, with a raised heart. Small ones have simpler petals."""
    x = unit(np.cross(n, [.2, .1, 1])); y = np.cross(n, x); many = 15 if great else 10; sides = 5 if great else 3
    ring = lambda u: x * np.cos(u * 2 * np.pi)[:, None] + y * np.sin(u * 2 * np.pi)[:, None]
    def dish(u, v):
        k = np.rint(u * many).astype(int) % (many // 5) == 0
        return at + ring(u) * (size * v * np.where(k, .60, 1))[:, None] + n * (size * np.where(k, .26, .38) * v)[:, None]
    def bead(u, v): return at + ring(u) * (size * .30 * (1 - v))[:, None] + n * (size * (.13 + .22 * v))[:, None]
    out = [sheet(dish, many, 1, lambda u, v, q: mix(petal, rim, v), "smooth", sway=sway, glow=glow), sheet(bead, sides, 1, heart, "smooth", sway=sway, glow=glow)]
    for p in out:
        if (p["normals"] @ n).sum() < 0: p["normals"] *= -1; p["tris"] = p["tris"][:, ::-1]
        p["normals"] = unit(p["normals"] * .5 + n * .5 + [0, .7, 0])
    return out


def _bud(at, n, size, petal, rim, sway, glow):
    x = unit(np.cross(n, [.2, .1, 1])); y = np.cross(n, x)
    def shape(u, v):
        k = np.rint(v * 2).astype(int)
        return at + (x * np.cos(u * 2 * np.pi)[:, None] + y * np.sin(u * 2 * np.pi)[:, None]) * (size * np.array([.55, 1, 0])[k])[:, None] + n * (size * np.array([-.3, .7, 2.2])[k])[:, None]
    return sheet(shape, 4, 2, lambda u, v, q: mix(petal, rim, v), "smooth", wrap=True, sway=sway, glow=glow)


def _on(part, start, way):
    """Where a line from inside leaves the finished triangles, and which way they face there."""
    p, f = part["points"], part["tris"]; a, e, g = p[f[:, 0]], p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]
    h = np.cross(way, g); k = (e * h).sum(1); k = np.where(np.abs(k) < 1e-12, 1e-12, k); s = start - a; u = (s * h).sum(1) / k; q = np.cross(s, e); v = (q @ way) / k; t = (q * g).sum(1) / k
    t = np.where((u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6), t, -1); i = t.argmax(); n = unit(np.cross(e[i], g[i]))
    return start + way * t[i], n * np.sign(n @ way)


def _clear(part, at, n, size):
    """How far a flower must come forward so that no leaves poke through its dish."""
    x = unit(np.cross(n, [.2, .1, 1])); y = np.cross(n, x); more = -.004
    for far in (.12, .3, .6, .95):
        for a in np.arange(12) * np.pi / 6:
            q = at + (x * np.cos(a) + y * np.sin(a)) * size * far; way = unit(q - [0, .20, 0]); hit = _on(part, np.array([0, .20, 0]), way)[0]
            more = max(more, (hit - at) @ n - size * .24 * far + .008)
    p = part["points"] - at; high = p @ n; far = np.linalg.norm(p - high[:, None] * n, axis=1); near = (far < size) & (high > -.1)
    return max([more, *(high[near] - .24 * far[near] + .008)])


def _shrub(seed, heart, petal, rim, low, high, glow):
    r = np.random.default_rng(seed); P = space((-.65, -.1, -.65), (.65, .7, .65), .02); d = ball(P, (0, .22, 0), (.36, .32, .36)); tops = [(.02, .33, 0, .245)]
    for i in range(6):
        a = i * np.pi / 3 + .10 * r.normal() + .2; far = .265; tops.append((np.sin(a) * far, .17 + .07 * (i % 2), np.cos(a) * far, .175 + .010 * r.normal()))
    for x, y, z, s in tops: d = melt(d, ball(P, (x, y, z), (s, s, s)), .035)
    leaves = cast(d, P, tris=238, color=_leafy(low, high, (.05, .55)), stuff="leaf_clump", detail=.2, keep=lambda p, n: p[:, 1] < -.03, sway=lambda p: .02 * np.clip(p[:, 1] / .5, 0, 1))
    leaves["uvs"] = leaves["uvs"] * 1.7; parts = [leaves]  # Small leaves for a small bush.
    # Great flowers low and high in turn, small ones and buds between them: (way round, height of the look, kind).
    spots = [(.3, .35, 0), (1.35, .75, 0), (2.4, .35, 0), (3.5, .8, 0), (4.5, .35, 0), (5.5, .85, 0), (.7, 3.2, 0)]
    spots += [(.25, 1.25, 1), (.95, .28, 1), (1.9, 1.3, 1), (3.0, .4, 1), (3.9, 1.9, 1), (5.15, .5, 1), (5.9, .38, 2), (1.8, .5, 2), (4.6, 1.2, 2)]
    for a, high_, kind in spots:
        way = unit(np.array([np.sin(a), high_, np.cos(a)])); at, n = _on(leaves, np.array([0, .20, 0]), way); n = unit(n * .6 + way * .4); 
        if kind < 2: at = at + n * _clear(leaves, at, n, .080 if kind == 0 else .056)
        if kind == 2: parts.append(_bud(at, n, .026, petal, rim, .02, glow))
        else: parts += _flower(at, n, .080 if kind == 0 else .056, heart, petal, rim, .02, glow, kind == 0)
    return parts


def shrub_pink():
    return _shrub(3, "f5cf62", "dd5f90", "f59cbc", "35704a", "86b85c", -2.25)


def shrub_white():
    return _shrub(8, "f2bf4e", "fff6e4", "fffdf4", "3a7352", "8fb970", -3.0)  # Below -2 is light of its own in shade.


def water_lily():
    turn = .55; cut = .20
    def pad(u, v):
        a = turn + cut + u * (2 * np.pi - 2 * cut); j = np.rint(v * 3).astype(int)
        r = .34 * np.array([0, .55, .95, 1.0])[j] * (1 + .025 * np.sin(a * 5) * v); y = np.array([.012, .014, .034, .004])[j] + .006 * np.sin(a * 3 + 1) * v * (j < 3)
        return np.stack([np.sin(a) * r, y, np.cos(a) * r], -1)
    parts = [sheet(pad, 18, 3, lambda u, v, p: mix("76ad58", "4a8a48", np.clip(v * 1.1, 0, 1)) * np.where(np.rint(v * 3) == 3, .82, 1)[:, None], "petal", repeat=(4, 1), sway=.004)]
    at = np.array([-.05, .02, -.04])
    for many, long, wide, lift, bend, low, high in ((8, .175, .056, .42, -.45, "ee86ae", "ffe6ee"), (6, .150, .048, .98, -.30, "f29dbd", "fff4f5")):
        for i in range(many):
            a = (i + .5 * (many == 6)) * 2 * np.pi / many
            def one(u, v, a=a):
                s = u * 2 - 1; q = lift - bend * v; r = .020 + long * v * np.cos(q); y = long * v * np.sin(q); w = wide * np.interp(v, [0, .33, .67, 1], [.50, .95, .85, 0]) * s; y = y + .35 * np.abs(w)
                return at + np.stack([np.sin(a) * r + np.cos(a) * w, y, np.cos(a) * r - np.sin(a) * w], -1)
            parts.append(sheet(one, 2, 3, lambda u, v, p: mix(low, high, v), "petal", sway=.004, up=True))
    parts.append(tube([at + [0, .02, 0], at + [0, .06, 0], at + [0, .08, 0]], [.018, .036, .008], lambda u, v, p: mix("e0a13c", "f8d877", v), "coral", sides=7, rings=3, close=False, sway=.004))
    return parts
