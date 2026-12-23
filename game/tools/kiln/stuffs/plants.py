"""Leaves, petals, grass and what grows."""
from tiles import *


def leaf():
    u, v = grid()
    x = np.abs(u - 0.5) * 2
    rib = np.exp(-(x / 0.07) ** 2)
    t = v * 9 - x * 2.2
    vein = np.exp(-((t - np.round(t)) / 0.13) ** 2) * step(0.02, 0.2, x)
    h = 0.022 * rib + 0.008 * vein - 0.03 * x ** 2 + 0.012 * np.cos((t - np.round(t)) * 2 * np.pi) * -0.5
    return dict(tile=1.0, whole=True, relief=0.8, pool=0.8, coat=0.8, height=h)


def petal():
    u, v = grid()
    x = (u - 0.5) * 2
    h = 0.006 * np.cos(x * 22 * (1 - 0.4 * v)) - 0.03 * x ** 2
    return dict(tile=1.0, whole=True, relief=0.6, pool=0.55, coat=0.7, height=h)


def leaf_clump():
    r = rng(3)
    h = np.full((N, N), -0.02)
    for layer in range(3):
        for i in range(60):
            a, s = r.random() * 6.283, 0.075 + 0.03 * r.random()
            up = layer * 0.012 + r.random() * 0.008
            def one(x, y, a=a, s=s, up=up):
                p, q = turned(x, y, a)
                w = 0.42 * np.sqrt(np.clip(1 - (p / s) ** 2, 0, 1)) * (1 - 0.25 * p / s)
                d = np.abs(q) / (w * s + 1e-9)
                return np.where((np.abs(p) < s) & (d < 1), up + 0.010 * (1 - d ** 2) + 0.004 * np.exp(-(q / 0.004) ** 2) - 0.02 * (p / s) * 0.3, -np.inf)
            stamp(h, r.random(2), s, one)
    return dict(tile=0.8, relief=0.8, pool=1.1, coat=0.8, height=blur(h, 0.8))


def grass():
    r = rng(5)
    h = np.full((N, N), -0.03)
    for layer in range(4):
        for i in range(260):
            a, s = r.normal() * 0.7, 0.05 + 0.03 * r.random()
            up = layer * 0.006 + r.random() * 0.006
            def one(x, y, a=a, s=s, up=up):
                p, q = turned(x, y, a)
                t = np.clip(q / s * 0.5 + 0.5, 0, 1)
                w = 0.10 * s * (1 - t) ** 0.6 + 0.0004
                d = np.abs(p) / w
                return np.where((np.abs(q) < s) & (d < 1), up + 0.006 * (1 - d ** 2) + 0.012 * t, -np.inf)
            stamp(h, r.random(2), s, one)
    return dict(tile=1.1, ground=True, relief=0.6, pool=1.1, coat=0.14, height=blur(h, 0.7))


def moss():
    c, d = Cells(300, seed=4, even=0.5), Cells(1400, seed=5, even=0.4)
    h = 0.010 * np.sqrt(np.clip(1 - c.near / 0.04, 0, 1)) + 0.004 * np.sqrt(np.clip(1 - d.near / 0.02, 0, 1)) + 0.010 * noise(4, seed=3)
    return dict(tile=1.2, ground=True, relief=0.7, pool=1.0, coat=0.14, height=h)


def dry_grass():
    out = grass()
    out.update(tile=1.0, pool=0.8)
    return out


def frond():
    u, v = grid()
    x = np.abs(u - 0.5) * 2
    t = v * 16 - x * 3.0
    f = np.abs(t - np.round(t)) * 2
    h = 0.02 * np.sqrt(np.clip(1 - f ** 2, 0, 1)) + 0.02 * np.exp(-(x / 0.05) ** 2)
    return dict(tile=1.0, whole=True, relief=0.7, pool=1.0, coat=0.7, height=h)


def straw():
    r = rng(7)
    h = np.full((N, N), -0.01)
    for i in range(420):
        a, s = r.normal() * 0.12, 0.25 + 0.15 * r.random()
        w, up = 0.007 + 0.003 * r.random(), r.random() * 0.012
        def one(x, y, a=a, s=s, w=w, up=up):
            p, q = turned(x, y, a)
            return np.where((np.abs(q) < s) & (np.abs(p) < w), up + 0.006 * np.sqrt(np.clip(1 - (p / w) ** 2, 0, 1)), -np.inf)
        stamp(h, r.random(2), (0.08, s), one)
    return dict(tile=0.45, relief=0.8, pool=1.0, coat=0.4, height=h)
