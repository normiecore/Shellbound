"""Fur, feathers, scales and shells of living things."""
from tiles import *


def fur():
    r = rng(5)
    h = np.zeros((N, N))
    for i in range(900):
        a, s = r.normal() * 0.35, 0.04 + 0.03 * r.random()
        up = r.random() * 0.006
        def one(x, y, a=a, s=s, up=up):
            p, q = turned(x, y, a)
            t = np.clip(q / s * 0.5 + 0.5, 0, 1)
            w = 0.16 * s * np.sin(np.pi * np.clip(1 - t, 0.02, 1)) ** 0.7
            return np.where((np.abs(q) < s) & (np.abs(p) < w), up + 0.006 * (1 - (p / w) ** 2) * t, -np.inf)
        stamp(h, r.random(2), s, one)
    return dict(tile=0.4, along=True, relief=0.6, pool=0.8, coat=0.3, height=blur(h, 0.8))


def _rows(across, down, shape, seed=1):
    """Overlapping rows, each hanging over the one below, like roof tiles. `shape(x, t)` gives height for x from -1 to 1 across and t from 0 at the root to 1 at the tip."""
    h = np.full((N, N), -np.inf)
    r = rng(seed)
    for j in range(-1, down + 1):  # From the tail to the head, so that each row covers the next one's roots.
        pass
    u, v = grid()
    best = np.full((N, N), -np.inf)
    for back in range(3):
        row = np.floor(v * down) - back
        t = (v * down - row) / 2.2
        x = (u * across + 0.5 * (row % 2)) % 1 * 2 - 1
        best = np.maximum(best, np.where(best == -np.inf, shape(x, t), best))
    return np.where(np.isfinite(best), best, 0)


def feather():
    def one(x, t):
        w = np.sqrt(np.clip(1 - np.clip((t - 0.55) / 0.45, 0, 1) ** 2, 0, 1)) * 0.98
        inside = (np.abs(x) < w) & (t < 1)
        barb = 0.0012 * np.sin((t * 16 + np.abs(x) * 3) * 2 * np.pi)
        return np.where(inside, 0.010 * t + 0.003 * np.exp(-(x / 0.07) ** 2) - 0.004 * x ** 2 + barb, -np.inf)
    h = _rows(8, 8, one)
    return dict(tile=0.35, along=True, relief=0.7, pool=0.9, coat=0.5, height=blur(h, 0.8))


def scale():
    def one(x, t):
        d = np.hypot(x, (t - 0.45) * 1.7)
        return np.where((d < 1) & (t < 1), 0.010 * np.sqrt(np.clip(1 - d ** 2, 0, 1)) + 0.006 * t, -np.inf)
    h = _rows(14, 14, one)
    return dict(tile=0.35, along=True, relief=0.8, pool=1.0, coat=0.9, height=blur(h, 0.8))


def wet_skin():
    c = Cells(150, seed=4, even=0.35)
    h = 0.005 * step(0.03, 0.0, c.near) * c.each(2) + 0.004 * noise(3, seed=2, octaves=2)
    return dict(tile=0.4, relief=0.6, pool=0.6, coat=1.2, height=h)


def crab_shell():
    c, d = Cells(90, seed=4, even=0.35), Cells(600, seed=6, even=0.4)
    h = 0.010 * step(0.035, 0.0, c.near) * step(0.35, 0.8, c.each(2)) + 0.0025 * step(0.014, 0.0, d.near) + 0.008 * noise(3, seed=2, octaves=3)
    return dict(tile=1.0, relief=0.7, pool=0.8, coat=1.0, height=h, ink=step(0.02, 0.008, d.near) * step(0.80, 0.9, d.each(3)), ink_color="#fbe3c6", inked=0.5)


def wing():
    c = Cells(40, seed=4, even=0.5, squash=1.0)
    line = step(0.02, 0.0, c.edge)
    return dict(tile=1.0, whole=True, relief=0.6, pool=0.6, coat=0.9, height=0.006 * blur(line, 1.5), ink=line, ink_color="#2b2430", inked=0.6)
