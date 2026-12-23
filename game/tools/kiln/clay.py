"""Helpers for sculpting whole models. Metres, y up, front +z, foot at the origin. Everything here gives a "part": a dict of
points, normals, colors (0 to 1, as on screen), uvs, stuffs, extras (sway, glow) with a row for each point, and tris.
A sculpture is a list of parts.

Solid, smooth shapes: fill a box of space with distances (below 0 inside), melt shapes together, and cast it:
  P = space((-1, 0, -1), (1, 1.2, 1), .03)
  d = melt(ball(P, (0, .4, 0), (.6, .4, .5)), limb(P, [(0, 0, 0), (.5, .8, 0)], [.2, .05]), .1)
  part = cast(d, P, tris=500, color=lambda p, n: ..., stuff="stone")
Thin and long shapes: tube() and sheet()."""
import json, os, sys
import numpy as np
from skimage.measure import marching_cubes

here = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.normpath(here + "/..")]
STUFFS = {e["name"]: (i, e) for i, e in enumerate(json.load(open(here + "/../../look/stuffs.json")))}


def unit(a):
    return a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-20)


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    """Between two colours (codes or rows), t from 0 to 1 for each point."""
    a, b = (rgb(c) if isinstance(c, str) else np.asarray(c) for c in (a, b))
    t = np.asarray(t)[..., None]
    return a * (1 - t) + b * t


# --- Distances ------------------------------------------------------------------------------------------------------


def space(low, high, size):
    axes = [np.arange(l - 2 * size, h + 3 * size, size) for l, h in zip(low, high)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), -1)


def ball(P, at, radius):
    r = np.broadcast_to(np.asarray(radius, float), 3)
    q = (P - np.asarray(at)) / r
    k = np.linalg.norm(q, axis=-1)
    return (k - 1) * k / np.maximum(np.linalg.norm(q / r, axis=-1), 1e-6)


def block(P, at, half, turn=None, round_=0.0):
    q = P - np.asarray(at)
    if turn is not None: q = q @ np.asarray(turn)
    q = np.abs(q) - (np.asarray(half) - round_)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - round_


def limb(P, path, radii):
    """A bent, tapering rod."""
    out = np.full(P.shape[:-1], np.inf)
    for a, b, r, s in zip(path[:-1], path[1:], radii[:-1], radii[1:]):
        a, b = np.asarray(a, float), np.asarray(b, float)
        t = np.clip(((P - a) @ (b - a)) / max((b - a) @ (b - a), 1e-9), 0, 1)
        out = np.minimum(out, np.linalg.norm(P - a - t[..., None] * (b - a), axis=-1) - (r + (s - r) * t))
    return out


def plane(P, at, normal):
    """Below 0 behind it. np.maximum(d, plane(...)) chisels a flat face onto d."""
    return (P - np.asarray(at)) @ unit(np.asarray(normal, float))


def melt(a, b, k):
    """Both, flowing into each other over about k metres."""
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4


def carve(a, b, k):
    """a without b, with a soft edge."""
    return -melt(-a, b, k)


_grid = np.random.default_rng(7).normal(size=(32, 32, 32, 3))
_grid /= np.linalg.norm(_grid, axis=-1, keepdims=True)


def noise(P, size, seed=0, octaves=3, gain=.5):
    """Soft bumps from about -1 to 1, `size` metres across (a number or one for each axis)."""
    out, amp, total = 0, 1.0, 0.0
    q = P / np.asarray(size) + np.array([seed * 7.31, seed * 3.17, seed * 5.93])
    for _ in range(octaves):
        i = np.floor(q).astype(int); f = q - i; s = f ** 3 * (f * (f * 6 - 15) + 10)
        v = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    g = _grid[(i[..., 0] + dx) % 32, (i[..., 1] + dy) % 32, (i[..., 2] + dz) % 32]
                    w = np.where(dx, s[..., 0], 1 - s[..., 0]) * np.where(dy, s[..., 1], 1 - s[..., 1]) * np.where(dz, s[..., 2], 1 - s[..., 2])
                    v = v + w * (g * (f - np.array([dx, dy, dz]))).sum(-1)
        out = out + amp * v; total += amp; amp *= gain; q = q * 2.03 + 11.7
    return out / total * 1.7


# --- Parts ------------------------------------------------------------------------------------------------------------


def _paint(color, p, n):
    c = color(p, n) if callable(color) else (rgb(color) if isinstance(color, str) else np.asarray(color, float))
    return np.clip(np.broadcast_to(c, p.shape), 0, 1.6).astype(float)


def _row(x, p):
    return np.broadcast_to(np.asarray(x(p) if callable(x) else x, float), len(p))


def _part(p, n, uv, tris, color, stuff, sway, glow):
    return dict(points=p, normals=n, colors=_paint(color, p, n), uvs=uv, stuffs=np.full(len(p), STUFFS[stuff][0], float),
                extras=np.stack([_row(sway, p), _row(glow, p)], -1), tris=tris)


def cast(d, P, tris=500, color="b8b2a6", stuff="stone", sway=0.0, glow=0.0, detail=.35, keep=None, settle=.5, paint=.06, scale=1.0):
    """The skin of a solid, with at most about `tris` triangles. Its shading comes from the full sculpture, so carve finer
    than the triangles can show. `detail` and `paint` are how much folds and colours matter against outline when it is lightened. `keep(p, n)` true
    leaves a point out, such as those under the ground. `settle` (0 to 1) leans the shading toward the triangles that are
    left, so that the two never disagree at an edge."""
    import meshoptimizer.simplifier as simplifier
    import bake  # Sets the argument types that the package forgets.
    size = P[1, 0, 0, 0] - P[0, 0, 0, 0]
    v, f, _, _ = marching_cubes(d, 0.0)
    g = np.stack(np.gradient(d), -1)
    from scipy.ndimage import map_coordinates
    n = unit(np.stack([map_coordinates(g[..., i], v.T, order=1) for i in range(3)], -1))
    p = v * size + P[0, 0, 0]
    if (np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]) * n[f].mean(1)).sum() < 0: f = f[:, ::-1]
    if keep is not None:
        bad = keep(p, n); f = f[~bad[f].all(1)]
    I = np.ascontiguousarray(f.astype("u4").ravel()); span = np.ptp(p, axis=0).max(); out = np.zeros(len(I), "u4")
    c = _paint(color, p, n)
    look = np.c_[n, c].astype("f4"); weight = (np.array([detail * .12] * 3 + [paint] * 3)).astype("f4")
    k = simplifier.simplify_with_attributes(out, I, p.astype("f4"), look, weight, target_index_count=int(tris) * 3, target_error=1.0, options=0)
    used, f = np.unique(out[:k], return_inverse=True); f = f.reshape(-1, 3); p, n = p[used], n[used]
    big = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); own = np.zeros_like(n)
    for i in range(3): np.add.at(own, f[:, i], unit(big) * np.sqrt(np.linalg.norm(big, axis=1, keepdims=True)))
    n = unit(n * (1 - settle) + unit(own) * settle)
    return laid(p, n, f, color, stuff, sway, glow, scale)


def laid(p, n, f, color, stuff, sway=0.0, glow=0.0, scale=1.0):
    """Lays the stuff's picture on a solid from the side each triangle faces most, upright on the sides.
    `scale` lays it that many times larger."""
    tile = STUFFS[stuff][1]["tile"] * scale
    flat = unit(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]))
    ax = np.abs(flat * [1, 1.15, 1]).argmax(1)
    key = np.stack([f.ravel(), np.repeat(ax, 3)], -1); u, back = np.unique(key, axis=0, return_inverse=True); f = back.reshape(-1, 3)
    p, n, ax = p[u[:, 0]], n[u[:, 0]], u[:, 1]
    uv = np.where((ax == 0)[:, None], p[:, [2, 1]] * [1, -1], np.where((ax == 1)[:, None], p[:, [0, 2]], p[:, [0, 1]] * [1, -1] + [.37, .21])) / tile
    return _part(p, n, uv, f, color, stuff, sway, glow)


def tube(path, radii, color, stuff, sides=8, rings=12, sway=0.0, glow=0.0, close=True, bumps=None, blunt=None):
    """A smooth tube through points. `bumps(around, along)` (0 to 1 each) is added to its radius, in metres.
    `blunt` rounds the two ends off over these parts of its length, with rings closer together there."""
    from scipy.interpolate import CubicSpline
    path, radii = np.asarray(path, float), np.asarray(radii, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; t = np.linspace(0, 1, rings + 1)
    if blunt: t = .45 * t + .55 * (.5 - .5 * np.cos(t * np.pi))
    c = CubicSpline(s / s[-1], path)(t) if len(path) > 2 else path[0] + (path[1] - path[0]) * t[:, None]
    r = np.interp(t, s / s[-1], radii); d = unit(np.gradient(c, axis=0))
    round_ = np.ones(rings + 1)
    if blunt:
        for x, w in ((t, blunt[0]), (1 - t, blunt[1])): round_ = np.minimum(round_, np.sqrt(np.clip(1 - np.clip(1 - x / w, 0, .9) ** 2, 0, 1)))
    x = np.zeros_like(d); a = np.array([.13, .2, .97]) if abs(d[0, 2]) < .9 else np.array([1, .1, 0]); x[0] = unit(np.cross(d[0], a))
    for i in range(1, len(d)): x[i] = unit(x[i - 1] - d[i] * (x[i - 1] @ d[i]))
    y = np.cross(d, x)
    def shape(u, v):
        i = np.rint(v * rings).astype(int); rr = (r[i] + (bumps(u, v) if bumps else 0)) * round_[i]
        return c[i] + (x[i] * np.cos(u * 2 * np.pi)[:, None] + y[i] * np.sin(u * 2 * np.pi)[:, None]) * rr[:, None]
    tile = STUFFS[stuff][1]["tile"]; about = max(1, round(2 * np.pi * r.max() / tile))
    p = sheet(shape, sides, rings, color, stuff, sway, glow, wrap=True, repeat=(about, s[-1] / tile))
    if close:
        for end, i, sign in ((0, 0, -1), (1, rings, 1)):
            row = np.arange(sides) + i * (sides + 1); m = len(p["points"])
            for k in ("colors", "uvs", "stuffs", "extras"): p[k] = np.concatenate([p[k], p[k][row], p[k][row[:1]]])
            p["points"] = np.concatenate([p["points"], p["points"][row], c[i:i + 1]]); p["normals"] = np.concatenate([p["normals"], np.repeat(d[i:i + 1] * sign, sides + 1, 0)])
            q = np.arange(sides); tri = np.stack([np.full(sides, m + sides), m + q, m + (q + 1) % sides], -1)
            p["tris"] = np.concatenate([p["tris"], tri])
        _face(p)
    return p


def sheet(shape, across, along, color, stuff, sway=0.0, glow=0.0, wrap=False, repeat=(1, 1), up=False):
    """A bent sheet: shape(u, v) takes two rows from 0 to 1 and gives points. One leaf is one picture of "leaf" with u across
    and v from stem to tip. `up` turns the shading of thin leaves partly to the sky, which looks fuller."""
    j, i = np.meshgrid(np.arange(along + 1), np.arange(across + 1), indexing="ij"); u, v = i.ravel() / across, j.ravel() / along
    p = np.asarray(shape(u, v), float); w = across + 1
    a = (np.arange(along)[:, None] * w + np.arange(across)).ravel(); f = np.concatenate([np.stack([a, a + 1, a + w], -1), np.stack([a + 1, a + w + 1, a + w], -1)])
    big = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); f, big = f[np.linalg.norm(big, axis=1) > 1e-12], big[np.linalg.norm(big, axis=1) > 1e-12]
    n = np.zeros_like(p)
    for k in range(3): np.add.at(n, f[:, k], big)
    if wrap:
        l = np.arange(along + 1) * w; both = n[l] + n[l + across]; n[l] = n[l + across] = both
        if ((p - p.mean(0)) * n).sum() < 0: n = -n; f = f[:, ::-1]
    elif n[:, 1].sum() < 0: n = -n; f = f[:, ::-1]
    n = unit(n)
    if up: n = unit(n + [0, .8, 0])
    colour = color if not callable(color) else (lambda q, m: color(u, v, q))
    return _part(p, n, np.stack([u * repeat[0], v * repeat[1]], -1), f, colour, stuff, sway(u, v) if callable(sway) else sway, glow)


def _face(p):
    f = p["tris"]; q = p["points"]; turn = (np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]]) * p["normals"][f].mean(1)).sum(1) < 0
    f[turn] = f[turn][:, ::-1]


def moved(part, at=(0, 0, 0), turn=None, size=1.0):
    """A copy put somewhere else. `turn` is a 3 x 3 matrix whose columns are the new axes (see turning)."""
    out = {k: v.copy() for k, v in part.items()}; m = np.eye(3) if turn is None else np.asarray(turn)
    out["points"] = (part["points"] * size) @ m.T + np.asarray(at); out["normals"] = unit((part["normals"] / size) @ m.T)
    return out


def turning(yaw=0.0, pitch=0.0, roll=0.0):
    c, s = np.cos, np.sin
    Y = np.array([[c(yaw), 0, s(yaw)], [0, 1, 0], [-s(yaw), 0, c(yaw)]]); X = np.array([[1, 0, 0], [0, c(pitch), -s(pitch)], [0, s(pitch), c(pitch)]])
    Z = np.array([[c(roll), -s(roll), 0], [s(roll), c(roll), 0], [0, 0, 1]])
    return Y @ X @ Z


def together(parts):
    at = 0; tris = []
    for p in parts: tris.append(p["tris"] + at); at += len(p["points"])
    return {k: np.concatenate([p[k] for p in parts]) for k in ("points", "normals", "colors", "uvs", "stuffs", "extras")} | {"tris": np.concatenate(tris)}
