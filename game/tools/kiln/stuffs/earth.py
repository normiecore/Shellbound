"""Stone, sand, soil and shells."""
from tiles import *


def stone():
    c = Cells(26, seed=3, even=0.45)
    h = 0.012 * noise(3, seed=1, octaves=5, gain=0.55) + 0.006 * step(0.0, 0.06, c.edge) - 0.004 * specks(40, 0.012, 4)
    return dict(tile=0.8, relief=0.8, pool=0.9, coat=0.7, height=h)


def rock():
    u, v = grid()
    w = v + 0.03 * noise(3, 2, seed=5, octaves=4)
    layers = np.abs(((w * 7) % 1) - 0.5) * 2
    c = Cells(14, seed=6, even=0.3)
    h = 0.05 * step(0.0, 0.35, layers) + 0.03 * noise(4, 8, seed=7, octaves=5) - 0.04 * step(0.012, 0.0, c.edge + 0.01 * noise(12, seed=9))
    return dict(tile=2.0, relief=0.8, pool=1.0, coat=0.6, height=h)


def shingle():
    c = Cells(210, seed=8, even=0.6)
    k = 0.6 + 0.4 * c.each(3)
    h = 0.03 * np.sqrt(np.clip(1 - (c.near / 0.045) ** 2, 0, 1)) * k * step(0, 0.012, c.edge)
    return dict(tile=1.2, ground=True, relief=0.8, pool=1.2, coat=0.6, height=blur(h, 0.8), ink=c.each(5) * 0.35, ink_color="#f0e6d0", inked=0.5)


def sand():
    u, v = grid()
    ph = v * 11 + 0.9 * noise(2, 2, seed=2, octaves=2) + 0.25 * noise(6, 6, seed=3, octaves=2)
    t = ph % 1
    ripple = np.where(t < 0.7, t / 0.7, (1 - t) / 0.3)
    h = 0.010 * blur(ripple, 4) * step(-0.6, 0.4, noise(2, seed=8, octaves=2)) + 0.0016 * noise(60, seed=4, octaves=2)
    return dict(tile=2.0, ground=True, relief=0.7, pool=0.55, coat=0.12, height=h, ink=specks(60, 0.004, 9), ink_color="#fff6e6", inked=0.7)


def wet_sand():
    out = sand()
    out.update(coat=0.7, pool=0.9)
    return out


def soil():
    c, d = Cells(160, seed=3, even=0.4), Cells(700, seed=4, even=0.4)
    h = 0.012 * np.sqrt(np.clip(1 - c.near / 0.055, 0, 1)) * c.each(2) + 0.005 * np.sqrt(np.clip(1 - d.near / 0.026, 0, 1)) + 0.006 * noise(4, seed=5)
    return dict(tile=0.7, ground=True, relief=0.8, pool=1.0, coat=0.14, height=h)


def spiral_shell():
    u, v = grid()
    t = (v * 22 + 0.35 * noise(3, 6, seed=2, octaves=3)) % 1
    h = 0.006 * np.where(t < 0.75, t / 0.75, (1 - t) / 0.25) + 0.002 * noise(4, 30, seed=3, octaves=2)
    return dict(tile=0.6, relief=0.7, pool=0.8, coat=1.0, height=blur(h, 1.0))


def coral():
    c = Cells(180, seed=3, even=0.6)
    h = 0.012 * step(0.012, 0.028, c.near) - 0.006 * step(0.02, 0.0, c.near)
    return dict(tile=0.35, relief=0.7, pool=1.0, coat=0.6, height=blur(h, 1.0))


def ice():
    c = Cells(18, seed=3, even=0.3)
    h = 0.02 * c.each(2) * step(0, 0.05, c.edge) + 0.01 * noise(3, seed=4)
    return dict(tile=1.4, relief=0.5, pool=0.6, coat=1.2, height=h)
