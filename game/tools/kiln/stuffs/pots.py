"""What is painted, cut or carved on a pot. Each picture goes once from the foot (the top of the picture) to the rim, and
several times round. The traditions, and where they are described, are in the notes; nothing here copies one pot."""
from PIL import Image, ImageDraw
from tiles import *

BIG = 4  # Drawn this much larger, then made small.


class _Brush:
    """Draws in parts of the picture, over the seam at the sides."""
    def __init__(self):
        self.im = Image.new("L", (N * BIG, N * BIG), 0)
        self.d = ImageDraw.Draw(self.im)

    def shape(self, points, to=255):
        for by in (-1, 0, 1):
            self.d.polygon([((x + by) * N * BIG, y * N * BIG) for x, y in points], fill=to)

    def dot(self, x, y, r, to=255, high=None):
        a = np.linspace(0, 2 * np.pi, 28)
        self.shape(list(zip(x + r * np.cos(a), y + (high or r) * np.sin(a))), to)

    def stroke(self, points, wide, to=255):
        """A line that may swell: wide is one number, or one for each point."""
        p = np.array(points, float)
        w = np.broadcast_to(wide, len(p)) / 2
        t = np.gradient(p, axis=0)
        t /= np.maximum(np.hypot(t[:, 0], t[:, 1]), 1e-9)[:, None]
        side = np.stack([-t[:, 1], t[:, 0]], 1) * w[:, None]
        for i in range(len(p) - 1):
            self.shape([tuple(p[i] + side[i]), tuple(p[i + 1] + side[i + 1]), tuple(p[i + 1] - side[i + 1]), tuple(p[i] - side[i])], to)
            self.dot(*p[i], w[i], to)
        self.dot(*p[-1], w[-1], to)

    def ring(self, y, wide, wander=0.0015, seed=1):
        u = np.linspace(-0.02, 1.02, 60)
        self.stroke(list(zip(u, y + wander * np.sin(u * 2 * np.pi * 2 + seed))), wide)

    def done(self):
        return np.asarray(self.im.resize((N, N), Image.LANCZOS), float) / 255


def tobikanna():  # A springy iron blade skips over the turning clay and nicks through the white slip, row on row.
    b, r = _Brush(), rng(3)
    rows, many = 13, 12
    for j in range(rows):
        y = 0.15 + 0.76 * j / (rows - 1)
        for i in range(many):
            x = (i + j * 0.37 + 0.12 * r.random()) / many
            k = 0.85 + 0.3 * r.random()
            b.shape([(x - 0.026 * k, y - 0.017), (x - 0.006, y - 0.023 * k), (x + 0.018 * k, y + 0.012), (x + 0.016, y + 0.024 * k), (x - 0.006, y + 0.007)])
    ink = b.done()
    return dict(tile=1.0, relief=0.7, pool=0.12, coat=1.0, height=-0.004 * blur(ink, 1.0), ink=ink, ink_color="#6b3a1e", inked=0.92)


def takokarakusa():  # Octopus scroll: a winding stem with curled arms, and leaves along them as round as suckers.
    b = _Brush()
    for y, w in [(0.105, 0.018), (0.145, 0.009), (0.900, 0.009), (0.945, 0.022)]:
        b.ring(y, w)
    def curl(x, y, size, way, start):
        t = np.linspace(0, 1, 70)
        a = start + way * t * 2 * np.pi * 1.9
        rad = size * (1 - 0.86 * t)
        px, py = x + rad * np.cos(a), y + rad * np.sin(a)
        b.stroke(list(zip(px, py)), 0.030 - 0.012 * t)
        for k in np.arange(2, 64, 3.6):  # The suckers sit along the outside.
            i = int(k)
            big = 0.0165 * (1 - 0.45 * t[i])
            b.dot(px[i] + np.cos(a[i]) * (big * 1.15), py[i] + np.sin(a[i]) * (big * 1.15), big)
        b.dot(px[-1], py[-1], 0.012)
    for row, y in enumerate([0.335, 0.695]):
        for i in range(2):
            x = (i + 0.5 * (row % 2) + 0.25) / 2
            way = 1 if row % 2 else -1
            curl(x, y, 0.135, way, np.pi * 0.5)
            u = np.linspace(0, 1, 20)  # The stem from one arm to the next.
            b.stroke(list(zip(x + u / 2, y + 0.135 + 0.022 * np.sin(u * np.pi))), 0.019)
            b.dot(x + 1 / 4, y - 0.045, 0.022, high=0.034)
            b.dot(x + 1 / 4 - 0.040, y - 0.005, 0.017)
            b.dot(x + 1 / 4 + 0.040, y - 0.005, 0.017)
    ink = b.done()
    wash = 0.86 + 0.14 * norm(noise(7, seed=5))  # Cobalt is never one even blue.
    return dict(tile=1.0, relief=0.3, pool=0.10, coat=1.0, height=0.0007 * noise(2, seed=2, octaves=2), ink=ink * wash, ink_color="#16357f", inked=1.0)


def aztec_lines():  # Fine black lines on orange, in the way of the Valley of Mexico's household dishes: rings, circles, combs.
    b, r = _Brush(), rng(9)
    for i, y in enumerate([0.955, 0.925, 0.895, 0.865]):
        b.ring(y, 0.0135, seed=i)
    many = 9
    for i in range(many):
        x = (i + 0.5) / many
        b.dot(x, 0.800, 0.040, 255)
        b.dot(x, 0.800, 0.025, 0)
        b.dot(x, 0.800, 0.011, 255)
    for i, y in enumerate([0.735, 0.708]):
        b.ring(y, 0.0135, seed=i + 5)
    for i in range(30):  # A comb of short strokes, broken now and then by a curl.
        x = (i + 0.5) / 30
        if i % 10 in (4, 5):
            continue
        b.stroke([(x, 0.700), (x + 0.004, 0.655), (x + 0.002, 0.610 + 0.008 * r.random())], [0.0135, 0.012, 0.007])
    for i in range(3):
        x = (i * 10 + 5) / 30
        t = np.linspace(0, 1, 40)
        a = np.pi * 0.5 + t * 2 * np.pi * 1.4
        b.stroke(list(zip(x + 0.030 * (1 - 0.8 * t) * np.cos(a), 0.655 + 0.036 * (1 - 0.8 * t) * np.sin(a))), 0.0135)
    for i, y in enumerate([0.585, 0.558, 0.531]):
        b.ring(y, 0.0135, seed=i + 8)
    ink = b.done()
    return dict(tile=1.0, relief=0.3, pool=0.14, coat=0.35, height=0.0008 * noise(3, seed=4, octaves=2), ink=ink, ink_color="#1d1512", inked=1.0)


def water_weed():  # Swaying stems with slim leaves, painted in black under a clear turquoise glaze.
    b, r = _Brush(), rng(12)
    b.ring(0.955, 0.030)
    b.ring(0.915, 0.007)
    b.ring(0.165, 0.007)
    b.ring(0.140, 0.012)
    many = 4
    for i in range(many):
        x0 = (i + 0.5) / many
        y = np.linspace(0.18, 0.885, 50)
        x = x0 + 0.020 * np.sin((y - 0.18) * 13 + i * np.pi)
        b.stroke(list(zip(x, y)), np.linspace(0.018, 0.010, 50))
        for k in range(8):
            at = 4 + k * 6
            s = 1 if k % 2 else -1
            for s in (1, -1):
                long = 0.115 * (1 - 0.35 * k / 8)
                q = np.linspace(0, 1, 14)
                lx = x[at] + s * long * 0.80 * q ** 0.85
                ly = y[at] + long * (0.35 * q + 0.60 * q ** 2) + (0.030 if s < 0 else 0)
                b.stroke(list(zip(lx, np.minimum(ly, 0.90))), 0.031 * np.sin(np.pi * np.clip(q * 0.92 + 0.06, 0, 1)) + 0.002)
    ink = b.done()
    return dict(tile=1.0, relief=0.3, pool=0.12, coat=1.0, height=0.0008 * noise(3, seed=6, octaves=2), ink=ink, ink_color="#0c2226", inked=1.0)


def carved_petals():  # Long petals cut into the clay, one row behind another. The green lies deep in the cuts.
    u, v = grid()
    h = np.full((N, N), 0.0)
    many = 5
    def row(shift, tip):
        x = ((u * many + shift) % 1 - 0.5) * 2
        end = np.clip((v - 0.30) / (tip - 0.30), 0, 1.2)
        half = np.sqrt(np.clip(1 - end ** 3.2, 0, 1))
        inside = np.abs(x) < half
        d = np.abs(x) / np.maximum(half, 1e-3)
        return inside & (v < tip) & (v > 0.11), 0.010 * np.sqrt(np.clip(1 - d ** 2.4, 0, 1)) + 0.0045 * np.exp(-(x / 0.06) ** 2)
    back, hb = row(0.5, 0.90)
    front, hf = row(0.0, 0.82)
    h = np.where(back, hb * 0.8, 0.002)
    h = np.where(front, hf + 0.0045, h)
    return dict(tile=1.0, relief=1.5, pool=0.85, coat=1.0, height=blur(h, 1.6))


def poured():  # A second glaze let run from a ladle at even steps round the rim. It goes as far as it likes, and ends in a drop.
    u, v = grid()
    r = rng(21)
    many = 5
    at = np.full((N, N), -1.0)
    wander = 0.006 * noise(3, 5, seed=3, octaves=2)
    for i in range(many):
        x0, half = (i + 0.5 + 0.16 * (r.random() - 0.5)) / many, 0.040 + 0.018 * r.random()
        end = [0.30, 0.52, 0.22, 0.44, 0.36][i]
        x = (u + wander - x0 + 0.5) % 1 - 0.5
        down = 1 - v
        wide = half * (0.80 + 0.45 * np.exp(-((v - end - 0.03) / 0.055) ** 2) + 1.1 * step(0.80, 1.0, v))
        body = wide - np.abs(x)
        tip = np.hypot(x, v - end - wide * 0.9)
        inside = np.where(v > end + wide * 0.9, body, wide - tip)
        at = np.maximum(at, inside)
    at = np.maximum(at, v - 0.93 + 0.012 * noise(4, 1, seed=8, octaves=2))
    ink = step(-0.003, 0.004, at)
    fat = np.sqrt(np.clip(at, 0, 0.03) / 0.03)
    return dict(tile=1.0, relief=0.9, pool=0.25, coat=1.0, height=blur(0.005 * fat, 1.5), ink=ink * (0.86 + 0.14 * norm(noise(5, 3, seed=9))), ink_color="#5a3413", inked=0.96)


def copper_splash():  # Copper brushed on before the firing, which spreads into soft purple clouds in a blue glaze.
    u, v = grid()
    a = -0.55 + 0.42 * noise(5, 3, seed=14, octaves=4)
    for x, y, wide, high in [(0.12, 0.64, 0.10, 0.24), (0.33, 0.44, 0.09, 0.18), (0.56, 0.70, 0.10, 0.19), (0.80, 0.48, 0.10, 0.24)]:
        a += 1.25 * np.exp(-(((u - x + 0.5) % 1 - 0.5) / wide) ** 2 - ((v - y) / high) ** 2)
    ink = step(-0.05, 0.55, a) * (0.82 + 0.18 * norm(noise(12, seed=16)))
    ink *= step(0.10, 0.22, v) * step(1.0, 0.90, v)
    return dict(tile=1.0, relief=0.3, pool=0.18, coat=1.0, height=0.0010 * noise(3, seed=17, octaves=3), ink=blur(ink, 2), ink_color="#6d3a72", inked=0.85)
