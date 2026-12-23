"""Trees of the island: palms, a broad shade tree, a mangrove on its roots, a banksia and a tree fern."""
from clay import *

FAR = {k: (.3, .08, 250) for k in ("palm_tall", "palm_lean", "broadleaf", "mangrove", "banksia", "tree_fern")}


def _corners(p, groups, many=3):
    """True for a few points spread round the outside of each group (rows of point numbers)."""
    out = np.zeros(len(p), bool)
    for g in groups:
        q = p[g] - p[g].mean(0); have = [int(np.linalg.norm(q, axis=1).argmax())]
        while len(have) < min(many, len(g)): have.append(int(np.min([np.linalg.norm(q - q[h], axis=1) for h in have], axis=0).argmax()))
        out[g[have]] = True
    return out


def _root_ends(p, made):
    """The feet of a mangrove stay blunt."""
    low = np.flatnonzero(p[:, 1] < p[:, 1].min() + .05); groups = []
    while len(low): near = np.linalg.norm(p[low] - p[low[0]], axis=1) < .28; groups.append(low[near]); low = low[~near]
    return _corners(p, groups)


def _candles(p, made):
    """Flower candles stay round: three points near the foot, three near the top, and the tip."""
    c = np.flatnonzero(np.rint(made) == STUFFS["cone_scale"][0]); groups = []
    while len(c):
        near = np.linalg.norm(p[c] - p[c[p[c, 1].argmax()]], axis=1) < .36; g = c[near]; c = c[~near]
        y = p[g, 1]; k = (y - y.min()) / np.ptp(y); groups += [g[(k > .1) & (k < .42)], g[(k > .55) & (k < .85)], g[k > .97][:1]]
    return _corners(p, [g for g in groups if len(g)])


FAR["mangrove"], FAR["banksia"] = (.3, .08, 325, _root_ends), (.3, .08, 325, _candles)


def _bent(P, path, radii, n=9):
    """A limb with a smooth bend instead of corners."""
    from scipy.interpolate import CubicSpline
    path = np.asarray(path, float); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; t = np.linspace(0, s[-1], n)
    return limb(P, CubicSpline(s, path)(t), np.interp(t, s, radii))


def _frond(at, yaw, long, wide, lift, bend, lobes, low, high, sway, fold=.5, across=4, swept=.5, side=0.0, narrow=.12, lobe=(.70, 1.12)):
    """A leaf of many leaflets from `at`: its rib starts out `lift` radians above level and bends down by `bend` on the way
    to the tip, and its halves hang from the rib. The edge goes in and out once for every one of `lobes`."""
    n = lobes * 2; t = np.linspace(0, 1, 101); a = lift - bend * t ** 1.25
    r = np.r_[0, np.cumsum(np.cos((a[1:] + a[:-1]) / 2))] * long / 100; y = np.r_[0, np.cumsum(np.sin((a[1:] + a[:-1]) / 2))] * long / 100
    out, across_ = np.array([np.sin(yaw), 0, np.cos(yaw)]), np.array([np.cos(yaw), 0, -np.sin(yaw)])
    def shape(u, v):
        s = u * 2 - 1; j = np.rint(v * n).astype(int); edge = np.abs(s) > .99; tip = edge & (j % 2 == 1); end = 1 - step(.75, 1, v)
        w = wide * (narrow + (1 - narrow) * step(0, .30, v)) * (1 - .95 * step(.45, 1.02, v)) * (v < 1) * np.where(edge, np.where(tip, lobe[1], lobe[0]), 1)
        b = np.interp(np.clip(v + tip * swept / n, 0, 1), t, a); x = np.clip(v + tip * end * swept / n * 1.6, 0, 1)
        rr, yy = np.interp(x, t, r), np.interp(x, t, y); hang = fold * np.abs(s) ** 1.4 * w; ww = w * s * (1 - .3 * fold)
        return at + out * rr[:, None] + np.array([0, 1, 0]) * (yy - hang)[:, None] + across_ * (ww + side * v * v)[:, None]
    color = lambda u, v, p: mix(low, high, np.clip(.75 * v + .25 * (np.abs(u - .5) < .1) + .15 * np.abs(u * 2 - 1), 0, 1))
    return sheet(shape, across, n, color, "frond", sway=lambda u, v: sway * v ** 1.3, up=True)


def _palm(path, radii, seed, long):
    r = np.random.default_rng(seed); path = np.asarray(path, float); top = path[-1]
    rings = 13
    parts = [tube(path, radii, lambda u, v, p: mix("8f6d4d", "b8956b", v) * (1 - .16 * (np.rint(v * rings) % 2))[:, None], "bark", sides=8, rings=rings, close=False,
                  bumps=lambda u, v: .026 * (np.rint(v * rings) % 2) - .008)]
    # The heart that every frond grows out of.
    parts.append(tube([top - [0, .16, 0], top, top + [0, .16, 0], top + [0, .30, 0]], [.10, .165, .13, .02], lambda u, v, p: mix("8f7a48", "7ba552", v), "bark", sides=7, rings=4, close=False, sway=.004))
    for i in range(7):
        parts.append(_frond(top + [0, .05, 0], i * 2 * np.pi / 7 + r.normal() * .10, long * (1 + .08 * r.normal()), .36, .62 + .1 * r.normal(), 1.85 + .12 * r.normal(), 6, "4c8a45", "b4d06c", .10, side=.12 * r.normal()))
    for i in range(4):
        parts.append(_frond(top + [0, .14, 0], i * 2 * np.pi / 4 + .4, long * .78, .27, 1.12 + .06 * r.normal(), 1.55, 5, "5f9d4c", "c6da78", .09, across=2))
    for i in range(3):
        a = i * 2.1 + .5; c = top + np.array([np.sin(a) * .20, -.19, np.cos(a) * .20])
        parts.append(tube([c - [0, .16, 0], c - [0, .085, 0], c + [0, .06, 0], c + [0, .145, 0]], [.02, .135, .135, .03], "c98d4a", "smooth", sides=7, rings=4, close=False, sway=.004))
    return parts


def palm_tall():
    return _palm([(0, -.05, 0), (.03, .30, 0), (.20, 1.6, .06), (.42, 2.9, .16), (.50, 3.95, .22)], [.27, .19, .145, .12, .105], 3, 1.75)


def palm_lean():
    return _palm([(0, -.05, 0), (.13, .26, .02), (.80, 1.15, .08), (1.35, 2.15, .12), (1.58, 3.0, .12)], [.27, .19, .15, .12, .105], 8, 1.6)


def _pads(P, pads, seed, flat=.35, soft=.10):
    """Cushions of leaves: each a heap of round clumps with a flatter underside."""
    r = np.random.default_rng(seed); d = None
    for at, wide, high, many in pads:
        at = np.asarray(at, float); one = ball(P, at + [0, high * .15, 0], (wide * .72, high * .85, wide * .72))
        for i in range(many):
            a = i * 2 * np.pi / many + r.random() * .5; q = at + np.array([np.sin(a) * wide * .62, high * (-.12 + .22 * r.random()), np.cos(a) * wide * .62])
            one = melt(one, ball(P, q, (wide * .43, high * .60, wide * .43)), soft)
        one = np.maximum(one, at[1] - high * flat - P[..., 1])
        d = one if d is None else melt(d, one, soft * .5)
    return d


def _leafy(low, high, ys):
    return lambda p, n: mix(low, high, np.clip(.62 * step(-.5, 1, n[:, 1]) + .38 * step(*ys, p[:, 1]), 0, 1))


def broadleaf():
    P = space((-1.95, -.1, -1.75), (1.95, 3.9, 1.75), .055)
    d = _bent(P, [(0, -.1, 0), (.03, .35, 0), (.12, 1.0, .02), (.05, 1.6, 0)], [.32, .20, .17, .17])
    for a in range(5): d = melt(d, limb(P, [(0, .26, 0), (np.sin(a * 1.26 + .3) * .42, -.08, np.cos(a * 1.26 + .3) * .42)], [.14, .07]), .18)
    for end in ((-1.05, 2.15, .25), (1.05, 2.0, .2), (.02, 3.4, 0), (.05, 2.3, -.8)): d = melt(d, _bent(P, [(.10, 1.1, 0), np.array(end) * [.5, .74, .5] + [.03, 0, 0], end], [.14, .11, .07], 6), .12)
    wood = cast(d, P, tris=350, color=lambda p, n: mix("6d4f3d", "9a7760", step(0, 1.8, p[:, 1])), stuff="bark", keep=lambda p, n: p[:, 1] < -.05)
    c = _pads(P, [((-1.12, 2.22, .22), .66, .38, 5), ((1.14, 2.08, .22), .62, .36, 5), ((.02, 2.25, -.98), .70, .38, 5), ((.10, 2.36, .85), .62, .36, 5),
                  ((-.52, 2.86, .12), .68, .40, 5), ((.60, 2.74, -.12), .66, .40, 5), ((.02, 3.34, 0), .60, .42, 5)], 4)
    return [wood, cast(c, P, tris=1130, color=_leafy("2c6b48", "93bd5c", (1.9, 3.7)), stuff="leaf_clump", sway=lambda p: .035 * step(1.8, 3.6, p[:, 1]) + .01)]


def mangrove():
    P = space((-1.5, -.75, -1.5), (1.5, 3.0, 1.5), .045); r = np.random.default_rng(6)
    fork = np.array([0, .95, 0]); d = limb(P, [fork - [0, .1, 0], fork + [.14, .55, .08], fork + [.02, 1.1, 0]], [.20, .155, .12])
    for i in range(7):
        a = i * 2 * np.pi / 7 + r.random() * .35; o = np.array([np.sin(a), 0, np.cos(a)]); far = .82 + .22 * r.random(); y = -.12 + .22 * (i % 2)
        t = np.linspace(0, 1, 7); path = [fork + [0, y, 0] + o * far * np.sin(k * np.pi / 2) ** 1.0 + np.array([0, .10 * np.sin(k * np.pi) - (1.72 + y) * (1 - np.cos(k * np.pi / 2)) ** 1.0, 0]) for k in t]
        d = melt(d, limb(P, path, np.linspace(.105, .068, 7)), .07)
    for end in ((-.7, 2.05, .2), (.7, 1.95, .3), (.1, 2.3, -.6)): d = melt(d, limb(P, [fork + [.12, .5, .06], end], [.09, .05]), .08)
    wood = cast(d, P, tris=680, color=lambda p, n: mix("6f5c4b", "9a8370", step(-.5, 1.6, p[:, 1])), stuff="bark", keep=lambda p, n: p[:, 1] < -.69)
    c = _pads(P, [((-.80, 2.02, .12), .60, .33, 5), ((.80, 1.90, .22), .58, .32, 5), ((.08, 2.10, -.72), .60, .33, 5), ((-.05, 2.14, .62), .54, .31, 5), ((.04, 2.52, 0), .70, .40, 6)], 9)
    return [wood, cast(c, P, tris=790, color=_leafy("3f7350", "93b868", (1.7, 2.9)), stuff="leaf_clump", sway=lambda p: .03 * step(1.6, 2.9, p[:, 1]) + .008)]


def banksia():
    P = space((-.9, -.1, -.8), (1.35, 2.1, .8), .035)
    d = _bent(P, [(0, -.1, 0), (-.03, .2, 0), (.17, .52, .04), (.03, .85, .02), (.30, 1.25, 0)], [.21, .14, .115, .10, .075])
    for a in range(4): d = melt(d, limb(P, [(0, .15, 0), (np.sin(a * 1.57 + .6) * .24, -.08, np.cos(a * 1.57 + .6) * .24)], [.10, .05]), .10)
    for path in (((.05, .82, .02), (-.22, 1.05, .10), (-.42, 1.36, .10)), ((.12, 1.0, 0), (.5, 1.10, .15), (.80, 1.30, .12)), ((.2, 1.1, 0), (.22, 1.4, -.25), (.2, 1.55, -.3))): d = melt(d, _bent(P, path, [.08, .065, .05], 6), .08)
    wood = cast(d, P, tris=330, color=lambda p, n: mix("7a5f4f", "a28672", step(0, 1.2, p[:, 1])), stuff="bark", keep=lambda p, n: p[:, 1] < -.05)
    c = _pads(P, [((-.44, 1.42, .10), .40, .25, 5), ((.84, 1.36, .12), .42, .25, 5), ((.22, 1.62, -.28), .44, .27, 5), ((.26, 1.55, .30), .36, .24, 5)], 2, soft=.07)
    parts = [wood, cast(c, P, tris=760, color=_leafy("4f7352", "a3b67c", (1.2, 1.9)), stuff="leaf_clump", sway=lambda p: .02 * step(1.1, 1.9, p[:, 1]) + .005)]
    for x, y, z, lean in ((-.50, 1.60, .22, -.25), (.92, 1.54, .22, .22), (.16, 1.82, -.22, 0), (.36, 1.72, .36, .10), (.62, 1.50, .42, .3)):
        e = np.array([np.sin(lean), np.cos(lean), .12]); q = np.array([x, y, z])
        parts.append(tube([q - e * .06, q, q + e * .20, q + e * .27], [.065, .082, .074, .022], lambda u, v, p: mix("c9822f", "f3c95a", v), "cone_scale", sides=7, rings=5, close=False, sway=.022))
    return parts


def tree_fern():
    r = np.random.default_rng(5); top = np.array([.10, 1.98, .06]); rings = 8
    parts = [tube([(0, -.05, 0), (.0, .25, 0), (.05, 1.1, .02), top], [.24, .17, .135, .17], lambda u, v, p: mix("4b3b32", "75594a", v), "bark", sides=8, rings=rings, close=False, bumps=lambda u, v: .014 * (np.rint(v * rings) % 2))]
    parts.append(tube([top - [0, .1, 0], top + [0, .06, 0], top + [0, .2, 0]], [.17, .16, .03], lambda u, v, p: mix("75594a", "7d9a4c", v), "bark", sides=8, rings=3, close=False, sway=.003))
    for i in range(9):
        parts.append(_frond(top + [0, .04, 0], i * 2 * np.pi / 9 + r.normal() * .06, (1.5 if i % 2 else 1.3), .30, .72 + .07 * r.normal(), 1.5 + .1 * r.normal(), 6, "2f7a4a", "9fcb68", .07, fold=.35, side=.06 * r.normal()))
    for i in range(4):
        parts.append(_frond(top + [0, .12, 0], i * np.pi / 2 + .5, .95, .20, 1.15, 1.35, 5, "3f8a4c", "b7d873", .06, fold=.35, across=2))
    for i in range(2):  # Young fronds, still curled up.
        a = i * 2.6 + 1.0; o = np.array([np.sin(a), 0, np.cos(a)]); k = np.linspace(0, 1, 7) * 5.0
        path = [top + [0, .1, 0], top + [0, .34, 0] + o * .05] + [top + [0, .58, 0] + o * .17 + (o * -np.cos(q) + np.array([0, 1, 0]) * np.sin(q)) * .10 * (1 - .13 * q) for q in k]
        parts.append(tube(path, np.linspace(.040, .034, len(path)), "a9bd62", "bark", sides=5, rings=12, sway=.02))
    return parts
