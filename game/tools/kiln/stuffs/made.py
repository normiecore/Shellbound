"""Wood, cloth, rope and other things people work with."""
from tiles import *


def wood():
    u, v = grid()
    x = u + 0.05 * noise(2, 1, seed=2, octaves=3)
    rings = x * 9 + 0.8 * noise(2, 1, seed=4, octaves=2)
    line = np.abs((rings % 1) - 0.5) * 2
    fine = noise(48, 2, seed=5, octaves=2)
    h = 0.004 * step(0.0, 0.5, line) + 0.0012 * fine
    return dict(tile=0.5, along=True, relief=0.9, pool=1.0, coat=0.75, height=h)


def bark():
    n = noise(9, 2, seed=5, octaves=4)
    h = 0.02 * np.abs(n) + 0.004 * noise(20, 8, seed=6, octaves=3)
    return dict(tile=0.7, along=True, relief=0.8, pool=1.1, coat=0.5, height=h)


def cloth():
    u, v = grid()
    k = 40
    a, b = u * k, v * k
    over = (np.floor(a) + np.floor(b)) % 2
    warp_, weft = np.abs(np.sin(a * np.pi)), np.abs(np.sin(b * np.pi))
    h = 0.0022 * np.where(over > 0, warp_ * (0.6 + 0.4 * weft), weft * (0.6 + 0.4 * warp_)) + 0.002 * noise(3, seed=2, octaves=2)
    return dict(tile=0.5, relief=0.7, pool=0.55, coat=0.3, height=blur(h, 0.8))


def knit():
    u, v = grid()
    a = u * 14
    x = a % 1
    t = (v * 18 + np.where(x < 0.5, x, 1 - x) * 1.6) % 1
    h = 0.008 * np.sin(np.pi * ((x * 2) % 1)) ** 0.7 * np.sin(np.pi * t) ** 0.6
    return dict(tile=0.4, relief=0.7, pool=1.0, coat=0.25, height=blur(h, 1.0))


def wicker():
    u, v = grid()
    a, b = u * 10, v * 14
    over = (np.floor(a) + np.floor(b)) % 2
    band = np.sqrt(np.clip(1 - (2 * (b % 1) - 1) ** 2, 0, 1))
    bow = np.sin(np.pi * (a % 1))
    h = 0.012 * band * np.where(over > 0, 0.45 + 0.55 * bow, 0.45 - 0.35 * bow)
    return dict(tile=0.4, relief=0.8, pool=1.2, coat=0.6, height=blur(h, 1.0))


def rope():
    u, v = grid()
    t = (u * 3 + v * 6) % 1
    h = 0.02 * np.sqrt(np.clip(1 - (2 * t - 1) ** 2, 0, 1)) + 0.002 * np.sin((u * 3 * 6 + v * 2) * 2 * np.pi)
    return dict(tile=0.12, along=True, relief=0.8, pool=1.1, coat=0.35, height=blur(h, 1.0))


def hair():
    h = 0.004 * noise(26, 2, seed=5, octaves=3) + 0.004 * noise(7, 1, seed=6, octaves=2)
    return dict(tile=0.3, along=True, relief=0.8, pool=0.9, coat=0.8, height=h)
