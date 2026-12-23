"""Plain glazed clay and its cousins."""
from tiles import *


def clay():
    u, v = grid()
    h = 0.0016 * noise(3, seed=1, octaves=3) + 0.0004 * noise(12, seed=2, octaves=3)
    return dict(tile=0.7, relief=1.0, pool=0.5, coat=1.0, height=h, ink=specks(16, 0.006, 5) * 0.8, ink_color="#5a3a26", inked=0.5)


def smooth():
    return dict(tile=1.0, relief=0.5, pool=0.15, coat=1.0, height=0.0006 * noise(2, seed=3, octaves=2))


def thrown():
    u, v = grid()
    rings = np.sin((v + 0.012 * noise(2, 1, seed=4, octaves=2)) * 2 * np.pi * 14)
    h = 0.0028 * rings + 0.0012 * noise(2, 5, seed=6, octaves=3)
    return dict(tile=0.35, relief=0.8, pool=0.7, coat=1.0, height=h, ink=specks(14, 0.007, 5) * 0.8, ink_color="#4a2c1c", inked=0.5)


def crackle():
    c = Cells(60, seed=8, even=0.55)
    d = Cells(260, seed=9, even=0.5)
    line = step(0.006, 0.0, c.edge) + 0.4 * step(0.004, 0.0, d.edge)
    h = 0.0010 * noise(3, seed=1, octaves=3) - 0.0006 * blur(line, 1.5)
    return dict(tile=0.45, relief=1.0, pool=0.5, coat=1.0, height=h, ink=np.clip(line, 0, 1), ink_color="#4a3524", inked=0.45)


def skin():
    return dict(tile=0.4, relief=0.35, pool=0.25, coat=0.55, height=0.0008 * noise(4, seed=12, octaves=2))


def eye():
    return dict(tile=1.0, relief=0.0, pool=0.0, coat=1.25, height=np.zeros((N, N)))


def iron():
    c = Cells(70, seed=14, even=0.6)
    h = -0.006 * step(0.09, 0.0, c.near) + 0.0006 * noise(8, seed=2, octaves=3)
    return dict(tile=0.4, relief=0.9, pool=0.8, coat=0.8, height=h)
