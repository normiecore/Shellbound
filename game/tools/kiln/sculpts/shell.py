"""The shell of the giant hermit crab that the home stands on. In the crab's own units (1.5 m each), its face towards +z."""
from clay import *
from clay import _part, _face
from scipy.interpolate import PchipInterpolator, CubicSpline

# The shell is one skin wound round a bent axis. W counts whorls along it from the lip, and a seam runs round it like the
# thread of a screw, at W = START + turns. For some W: middle of the shell there, half its width and half its height.
START = .35
AXIS = np.array([
    [0.00, 0.00, 3.10, 2.60, 3.30, 2.25],
    [0.25, -.10, 3.30, 1.20, 3.95, 2.90],
    [0.50, -.25, 3.50, -.50, 4.40, 3.30],
    [0.75, -.50, 3.65, -2.30, 4.60, 3.50],
    [1.00, -.70, 3.80, -4.10, 4.50, 3.50],
    [1.25, -.70, 4.00, -5.70, 4.00, 3.25],
    [1.50, -.40, 4.30, -7.00, 3.35, 2.90],
    [2.00, 0.60, 5.10, -8.50, 2.35, 2.20],
    [2.50, 1.70, 6.00, -9.30, 1.65, 1.60],
    [3.00, 2.55, 6.80, -9.85, 1.12, 1.10],
    [3.50, 3.20, 7.45, -10.20, .74, .74],
    [4.00, 3.70, 7.95, -10.45, .45, .45],
    [4.50, 4.05, 8.30, -10.62, .24, .24],
    [5.45, 4.40, 8.65, -10.80, .03, .03]])
_mid = CubicSpline(AXIS[:, 0], AXIS[:, 1:4]); _wide = PchipInterpolator(AXIS[:, 0], AXIS[:, 4:6])
TURNS = 5

# The garden terraces, from Home: x and z of their edges, and how high the shell comes under each. Soil hangs from its lawn
# (6.47, 7.17 and 7.87) down 1.73, so this ends inside it.
BEDS = [((-2.2, 1.8, -1.13, 2.87), 6.10), ((-2.2, 2.47, -3.8, -1.13), 6.32), ((-3.53, .47, -7.8, -3.8), 7.0)]


def _soft(x, k):
    return k * np.logaddexp(0, x / k)


def _carry(p, up):
    """Shoulders that swell up under the terraces and never come through them."""
    y = p[:, 1].copy()
    for (x0, x1, z0, z1), top in BEDS:
        def off(less):
            dx = _soft(np.abs(p[:, 0] - (x0 + x1) / 2) - (x1 - x0) / 2 * less, .12); dz = _soft(np.abs(p[:, 2] - (z0 + z1) / 2) - (z1 - z0) / 2 * less, .12)
            return np.hypot(dx, dz)
        y = y + step(-.15, .55, up) * _soft(top - .1 - 1.25 * off(.74) ** 1.25 - y, .22)
    for (x0, x1, z0, z1), top in BEDS:
        dx = np.maximum(np.abs(p[:, 0] - (x0 + x1) / 2) - (x1 - x0) / 2 - .35, 0); dz = np.maximum(np.abs(p[:, 2] - (z0 + z1) / 2) - (z1 - z0) / 2 - .35, 0)
        y = y - _soft(y - (top + 3 * np.hypot(dx, dz)), .06)
    return np.c_[p[:, 0], y, p[:, 2]]


def _skin(turn, a, w):
    """Points of the skin: a is the angle from the top round to the right (+x), w is W."""
    m = _mid(w); size = _wide(w); t = unit(_mid(w, 1) + [0, 0, -.6])
    x = unit(np.cross(t, [0, 1, 0])); y = np.cross(x, t)
    # Round between its seams.
    seam = START + a / (2 * np.pi); young = step(.1, 1.3, a)
    back = 1 - 2 * (seam + turn - w); front = 1 - 2 * (w - seam - turn + 1)
    deep = .37 - .13 * step(1.6, 2.8, w)
    dip = deep * np.where(back > 0, np.abs(back) ** 2.4, 0) * (young if turn == 0 else 1)
    if turn > 0: dip = dip + deep * np.where(front > 0, np.abs(front) ** 2.4, 0) * (young if turn == 1 else 1)
    rib = .5 + .5 * np.cos(a * 11 - 2.2 * (w - seam))
    k = (1 - dip) * (1 + .016 * rib ** 2 * step(.0, .5, w))
    c, s = np.cos(a), np.sin(a)
    q = .88  # A little square, for broad shoulders.
    p = m + x * (size[:, 0] * k * np.sign(s) * np.abs(s) ** q)[:, None] + y * (size[:, 1] * k * np.sign(c) * np.abs(c) ** q)[:, None]
    p[:, 2] += (.2 - .42 * c) * step(.4, 0, w)  # It starts behind the lip, which leans.
    return p + (_carry(p, c) - p) * step(.02, .3, w)[:, None]


def _paint_skin(p, a, across, turn, w):
    """Bands that run along the whorls. `across` is 0 at the seam in front and 1 at the one behind."""
    t = across - _wave(a)
    c = mix("f3dfc0", "e6b58c", .3 * (.5 + .5 * np.cos(a * 11 - 2.2 * across)) + .45 * step(.2, .3, t) * step(.66, .56, t))
    c = mix(c, "b4513f", .92 * step(.29, .33, t) * step(.51, .47, t))
    for at in (.75, -.25): c = mix(c, "4f8d8c", .9 * step(.065, .03, np.abs(t - at)))
    c = mix(c, "7d4840", .8 * np.maximum(step(.06, -.01, across) * (turn > 0), step(.94, 1.0, across)) * (step(.1, 1.3, a) if turn == 0 else 1))
    green = step(3.1, 1.2, p[:, 1] + .7 * noise(p, 1.6, 3))
    return mix(c, "5f7f5c", .85 * green)


def _wave(a):
    """The bands wander a little, as a brush does."""
    return .018 * np.sin(a * 4) + .01 * np.sin(a * 9 + 1)


# Where the rows of points run, from the seam in front (0) to the one behind (1): along the edges of the bands, so that
# those stay crisp. The first whorl begins at the lip, up to START before the seam in front would be.
LINES = np.array([-.025, .035, .12, .21, .285, .335, .40, .465, .515, .60, .685, .72, .78, .815, .90, .965, 1.025])
BEFORE = np.array([-9, -.315, -.28, -.22, -.185, -.10, .0, .11])


def _whorl(turn, sides):
    lines = np.r_[BEFORE, LINES[3:]] if turn == 0 else LINES; rows = len(lines) - 1
    A, V = np.meshgrid(np.linspace(0, 2 * np.pi, sides + 1), lines); A, V = A.ravel(), V.ravel()
    seam = START + A / (2 * np.pi)
    V = V + _wave(A) * step(0, .1, V) * step(1, .9, V) if turn else np.maximum(V + _wave(A) * step(1, .9, V), 1 - seam)
    W = seam + turn - 1 + V
    p = _skin(turn, A, W); e = 1e-3
    n = unit(np.cross(_skin(turn, A + e, W) - _skin(turn, A - e, W), _skin(turn, A, W + e) - _skin(turn, A, W - e)))
    out = p - _mid(W); n[(n * out).sum(1) < 0] *= -1
    i = (np.arange(rows)[:, None] * (sides + 1) + np.arange(sides)).ravel(); s = sides + 1
    f = np.concatenate([np.stack([i, i + 1, i + s], -1), np.stack([i + 1, i + s + 1, i + s], -1)])
    uv = np.stack([A / (2 * np.pi) * max(1, round(float(_wide(W.mean())[0]) * 1.4)), (W - seam) * 5 / 9], -1)  # Five cords to a whorl.
    across = W - seam - turn + 1
    part = _part(p, n, uv, f, _paint_skin(p, A, across, turn, W), "spiral_shell", 0, 0)
    part["tris"] = f[np.linalg.norm(np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]), axis=1) > 1e-5]
    _face(part)
    return part


def _ring(t, wide=3.35, high=2.25):
    return np.stack([np.sin(t) * wide, 3.1 + np.cos(t) * high, 2.8 - .42 * np.cos(t)], -1)


def _lip():
    """A rolled lip: a full ring round the opening, leaning back at the top so that the ladder hangs in front of it."""
    def shape(u, v):
        t = v * 2 * np.pi + np.pi; mid = _ring(t); out = unit(np.stack([np.sin(t) / 3.35, np.cos(t) / 2.25, 0 * t], -1))
        r = .58 + .02 * np.sin(t * 5 + 1) + .05 * step(-.2, -1, np.cos(t)); b = u * 2 * np.pi; x, z = np.cos(b), np.sin(b)
        wide = r * np.where(x > 0, 1.45 - .3 * step(.5, 1, np.cos(t)), 1 + .42 * step(.45, .95, np.cos(t)))  # Flared outwards, and rolled back at its edge.
        return mid + out * (x * wide)[:, None] + np.array([0, 0, 1]) * (z * r - .28 * np.maximum(x, 0) ** 2 * r)[:, None]
    def color(u, v, p):
        inner = .5 - .5 * np.cos(u * 2 * np.pi); front = np.sin(u * 2 * np.pi)
        c = mix("f7e6cc", "f0c09c", step(.25, .5, inner)); c = mix(c, "d9826a", step(.5, .8, inner)); c = mix(c, "a04a40", step(.85, 1, inner))
        c = mix(c, "e6b58c", .8 * step(.0, -.7, front) * step(.5, .1, inner))
        return mix(c, "5f7f6c", .6 * step(.9, .2, p[:, 1]) * step(.6, .2, inner))
    p = sheet(shape, 10, 52, color, "smooth", wrap=True); n = p["normals"]
    n[:11] = n[-11:] = unit(n[:11] + n[-11:])  # The ring closes under the chin.
    return p


def _throat():
    """The dark inside: a deep bowl that shuts the opening off from the sea and has room for the head."""
    def shape(u, v):
        t = u * 2 * np.pi; k = v * np.pi / 2; r = np.cos(k) ** .7; p = _ring(t, 2.95, 1.85)
        mid = np.array([0, 3.1, 2.8])
        p = mid + (p - mid) * r[:, None] + np.array([0, .15, -4.3]) * np.sin(k)[:, None]
        p[:, 1] = np.minimum(p[:, 1], 4.47 + .5 * (v < .01))  # Under the soil of the first terrace, which would hang into it.
        return p
    p = sheet(shape, 30, 5, lambda u, v, q: mix(mix("b5594c", "743c46", step(0, .3, v)), "4a2a3a", step(.2, .9, v)), "smooth")
    into = np.array([0, 3.1, 1.5]) - p["points"]
    if (p["normals"] * into).sum() < 0: p["normals"] *= -1
    _face(p)
    return p


def _barnacle(at, up, size, seed):
    r = np.random.default_rng(seed); side = unit(np.cross(up, [.3, .2, 1])); other = np.cross(up, side); sides = 10
    def shape(u, v):
        a = u * 2 * np.pi; i = np.rint(v * 4).astype(int)
        rad = np.array([1.15, .92, .60, .40, .0])[i]; h = np.array([-.2, .34, .70, .66, .42])[i]
        return at + size * (side * (np.cos(a) * rad)[:, None] + other * (np.sin(a) * rad)[:, None] + up * h[:, None])
    return sheet(shape, sides, 4, lambda u, v, p: mix(mix("dccfae", "fff3dc", step(0, .5, v)), "b89a86", step(.7, 1, v)), "smooth", wrap=True)


def crab_shell():
    parts = [_whorl(0, 56)] + [_whorl(i, s) for i, s in zip(range(1, TURNS), (54, 44, 32, 20))]
    parts += [_lip(), _throat()]
    r = np.random.default_rng(4)
    # Clusters low on the sides: angle from the top (left is positive), W, how many.
    for a, w, many in ((1.72, .50, 3), (2.05, 1.9, 3), (-1.80, .45, 4), (-1.92, 1.22, 3)):
        a %= 2 * np.pi; turn = max(0, int(np.floor(w - START - a / 2 / np.pi)) + 1)
        for i in range(many):
            size = (.44, .32, .25, .2)[i]; turned = i * 2.4 + a; far = 0 if i == 0 else .62 + .02 * i
            A = np.array([a + np.cos(turned) * far / 3.4]); W = np.array([w + np.sin(turned) * far / 4.2]); e = .02
            p = _skin(turn, A, W); n = unit(np.cross(_skin(turn, A + e, W) - _skin(turn, A - e, W), _skin(turn, A, W + e) - _skin(turn, A, W - e)))
            if ((p - _mid(W)) * n).sum() < 0: n = -n
            parts.append(_barnacle(p[0], n[0], size, r.integers(99)))
    return parts
