"""Helpers for sculpting surfaces that repeat without a seam. Everything is an N x N array of floats, and every edge
meets the opposite one. The first index runs down the picture (v), the second across (u)."""
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree

N = 512


def grid(n=N):
    """u and v of each pixel, 0 to 1."""
    a = (np.arange(n) + 0.5) / n
    return np.meshgrid(a, a)


def rng(seed):
    return np.random.default_rng(seed)


def step(a, b, x):
    """Smooth step from 0 at a to 1 at b. a may be larger than b."""
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def norm(a, low=1, high=99):
    """Stretched so that nearly all of it lies from 0 to 1."""
    p, q = np.percentile(a, [low, high])
    return np.clip((a - p) / max(q - p, 1e-9), 0, 1)


def noise(across, down=None, seed=1, octaves=4, gain=0.5, n=N):
    """Soft bumps from about -1 to 1, `across` and `down` of them over the picture (whole numbers)."""
    down = across if down is None else down
    u, v = grid(n)
    r = rng(seed)
    out, size, total = np.zeros((n, n)), 1.0, 0.0
    for o in range(octaves):
        fx, fy = across * 2 ** o, down * 2 ** o
        if max(fx, fy) > n // 2:
            break
        a = r.random((fy, fx)) * 2 * np.pi
        gx, gy = np.cos(a), np.sin(a)
        x, y = u * fx, v * fy
        i, j = np.floor(x).astype(int), np.floor(y).astype(int)
        s, t = x - i, y - j
        S, T = s ** 3 * (s * (s * 6 - 15) + 10), t ** 3 * (t * (t * 6 - 15) + 10)
        def d(di, dj):
            q, w = (j + dj) % fy, (i + di) % fx
            return gx[q, w] * (s - di) + gy[q, w] * (t - dj)
        out += size * ((d(0, 0) * (1 - S) + d(1, 0) * S) * (1 - T) + (d(0, 1) * (1 - S) + d(1, 1) * S) * T) * 1.5
        total += size
        size *= gain
    return out / total * 1.4


def blur(a, pixels):
    """Pixels may be one number, or (down, across)."""
    return nd.gaussian_filter(a, pixels, mode='wrap')


def warp(a, du, dv):
    """The same picture with each pixel fetched from du, dv further on (in parts of the picture)."""
    n = a.shape[0]
    y, x = np.mgrid[0:n, 0:n].astype(float)
    return nd.map_coordinates(a, [y + dv * n, x + du * n], order=1, mode='grid-wrap')


class Cells:
    """The picture cut into cells round scattered points. near and next are distances to the closest two points, id says
    whose cell a pixel is in, dx and dy point from that point to the pixel. All in parts of the picture."""
    def __init__(self, count, seed=1, even=0.75, squash=1.0, n=N, points=None):
        r = rng(seed)
        if points is None:
            k = max(1, round(np.sqrt(count * squash))); m = max(1, round(count / k))
            gx, gy = np.meshgrid(np.arange(k), np.arange(m))
            j = 1 - even
            points = np.stack([(gx + 0.5 + (r.random(gx.shape) - 0.5) * 2 * j + 0.5 * (gy % 2)) / k, (gy + 0.5 + (r.random(gx.shape) - 0.5) * 2 * j) / m], -1).reshape(-1, 2) % 1
        self.points = points
        self.count = len(points)
        copies = np.concatenate([points + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
        self.squash = squash
        u, v = grid(n)
        at = np.stack([u, v * squash], -1).reshape(-1, 2)
        d, i = cKDTree(copies * [1, squash]).query(at, k=2, workers=-1)
        self.near, self.next = d[:, 0].reshape(n, n), d[:, 1].reshape(n, n)
        self.id = (i[:, 0] % self.count).reshape(n, n)
        off = at - (copies * [1, squash])[i[:, 0]]
        self.dx, self.dy = off[:, 0].reshape(n, n), off[:, 1].reshape(n, n)
        self.edge = self.next - self.near  # 0 on the line between two cells.

    def each(self, seed=1):
        """One random number, 0 to 1, for each cell."""
        return rng(seed).random(self.count)[self.id]


def stamp(onto, at, reach, shape, how=np.maximum):
    """Draws one thing onto a picture that repeats. `at` is (u, v), `reach` how far it goes in parts of the picture (or
    (across, down)), and `shape(x, y)` gives heights from offsets in parts of the picture, or -inf where there is
    nothing. `how` joins it to what is there."""
    n = onto.shape[0]
    rx, ry = (reach, reach) if np.isscalar(reach) else reach
    cx, cy = at[0] * n, at[1] * n
    xs = np.arange(int(np.floor(cx - rx * n)), int(np.ceil(cx + rx * n)) + 1)
    ys = np.arange(int(np.floor(cy - ry * n)), int(np.ceil(cy + ry * n)) + 1)
    x, y = np.meshgrid((xs + 0.5 - cx) / n, (ys + 0.5 - cy) / n)
    put = np.ix_(ys % n, xs % n)
    onto[put] = how(onto[put], shape(x, y))


def turned(x, y, angle):
    """x and y as seen by a thing turned by `angle`."""
    c, s = np.cos(angle), np.sin(angle)
    return x * c + y * s, -x * s + y * c


def dome(d):
    """Height of a round pebble at distance d from its middle, 1 being its rim. -inf outside."""
    return np.where(d < 1, np.sqrt(np.clip(1 - d * d, 0, 1)), -np.inf)


def specks(count, size, seed=1, n=N, spread=0.5):
    """Scattered round dots, 1 inside and 0 outside. Size is their radius in parts of the picture."""
    r = rng(seed)
    out = np.zeros((n, n))
    for i in range(count):
        s = size * (1 + spread * (r.random() * 2 - 1))
        k, a = 1 + 0.35 * r.random(), r.random() * np.pi
        def dot(x, y, s=s, k=k, a=a):
            p, q = turned(x, y, a)
            return step(1.15, 0.75, np.hypot(p / s, q * k / s))
        stamp(out, r.random(2), s * 1.6, dot)
    return out
