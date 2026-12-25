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


def _leaf(b, x0, y0, x1, y1, fat, bend=0.0, to=255):
    """A slim leaf or petal from one point to another, fattest a third of the way along."""
    t = np.linspace(0, 1, 26)
    dx, dy = x1 - x0, y1 - y0
    b.stroke(list(zip(x0 + dx * t - dy * bend * np.sin(np.pi * t), y0 + dy * t + dx * bend * np.sin(np.pi * t))), fat * np.sin(np.pi * np.clip(t ** 0.75 * 0.97 + 0.015, 0, 1)) + 0.003, to)


def cranes():  # White clay laid into cuts in the grey: a crane in a double ring, small clouds between, a band of zigzag above.
    b = _Brush()
    a = np.linspace(0, 2 * np.pi, 70)
    x0, y0 = 0.5, 0.52
    for rad, w in [(0.300, 0.014), (0.268, 0.008)]:
        b.stroke(list(zip(x0 + rad * np.cos(a), y0 + rad * np.sin(a))), w)
    # Flying up to the right: body, long neck, two spread wings, legs trailing.
    _leaf(b, x0 - 0.090, y0 - 0.055, x0 + 0.075, y0 + 0.045, 0.062)
    b.stroke([(x0 + 0.05, y0 + 0.032), (x0 + 0.105, y0 + 0.075), (x0 + 0.130, y0 + 0.125), (x0 + 0.165, y0 + 0.150)], [0.026, 0.017, 0.014, 0.020])
    b.stroke([(x0 + 0.165, y0 + 0.150), (x0 + 0.215, y0 + 0.158)], [0.012, 0.004])
    for i in range(6):  # Feathers.
        k = i / 5
        _leaf(b, x0 - 0.005 - 0.040 * k, y0 + 0.020 - 0.012 * k, x0 - 0.010 - 0.165 * k, y0 + 0.205 - 0.095 * k, 0.034, 0.10)
        _leaf(b, x0 + 0.025 - 0.050 * k, y0 - 0.010 - 0.018 * k, x0 + 0.150 - 0.170 * k, y0 - 0.150 - 0.045 * k, 0.032, -0.10)
    for s in (0, 0.022):
        b.stroke([(x0 - 0.085, y0 - 0.050 + s), (x0 - 0.200, y0 - 0.100 + s)], [0.009, 0.006])
    for x, y in [(0.0, 0.70), (0.0, 0.34)]:  # Clouds, with a tail.
        for dx, dy, rad in [(-0.045, 0, 0.030), (0, 0.020, 0.038), (0.045, 0, 0.030)]:
            c = np.linspace(-0.3, np.pi + 0.3, 24)
            b.stroke(list(zip(x + dx + rad * np.cos(c), y + dy + rad * np.sin(c))), 0.011)
        b.stroke([(x - 0.07, y - 0.012), (x, y - 0.022), (x + 0.075, y - 0.012), (x + 0.12, y + 0.004)], [0.006, 0.012, 0.009, 0.004])
    for y in (0.880, 0.955):
        b.ring(y, 0.009)
    k = np.arange(0, 17)
    b.stroke(list(zip(k / 16, np.where(k % 2, 0.940, 0.897))), 0.011)
    for y in (0.150, 0.135):
        b.ring(y, 0.007)
    ink = b.done()
    u, v = grid()
    return dict(tile=1.0, relief=0.4, pool=0.22, coat=1.0, height=0.0014 * noise(3, seed=31, octaves=2) - 0.001 * blur(ink, 1), ink=ink, ink_color="#f4f1e2", inked=0.93)


def _bloom(b, kind):
    if kind == "tulip":
        for s in (-1, 1):
            _leaf(b, 0.5 + 0.004 * s, 0.560, 0.5 + 0.105 * s, 0.840, 0.074, -0.24 * s)
        _leaf(b, 0.5, 0.555, 0.5, 0.835, 0.074)
        for s in (-1, 1):  # Two small buds beside it.
            _leaf(b, 0.5 + 0.270 * s, 0.560, 0.5 + 0.315 * s, 0.685, 0.044, -0.1 * s)
    else:
        a = np.linspace(np.pi * 0.02, np.pi * 0.98, 7)
        for k in a:  # A fan of petals with notched ends.
            for d in (-0.075, 0.075):
                _leaf(b, 0.5 + 0.03 * np.cos(k), 0.640 + 0.02 * np.sin(k), 0.5 + 0.165 * np.cos(k + d), 0.655 + 0.180 * np.sin(k + d), 0.050)
        b.shape([(0.455, 0.570), (0.545, 0.570), (0.570, 0.668), (0.430, 0.668)])
        for s in (-1, 1):
            b.dot(0.5 + 0.295 * s, 0.610, 0.034)
            b.dot(0.5 + 0.295 * s, 0.610, 0.013, 0)


def tulips():  # Heads only. The stems are in garden_stems, in their own colour.
    b = _Brush()
    _bloom(b, "tulip")
    ink = b.done()
    return dict(tile=1.0, relief=0.3, pool=0.10, coat=1.0, height=0.0007 * noise(2, seed=32, octaves=2), ink=ink * (0.88 + 0.12 * norm(noise(6, seed=33))), ink_color="#1c3c9e", inked=1.0)


def carnations():  # Red laid on so thick that it can be felt.
    b = _Brush()
    _bloom(b, "carnation")
    ink = b.done()
    return dict(tile=1.0, relief=0.8, pool=0.10, coat=1.0, height=0.004 * blur(ink, 2.0), ink=ink, ink_color="#c6321d", inked=1.0)


def garden_stems():  # Stems and long saw-edged leaves, growing from one tuft.
    b = _Brush()
    b.stroke([(0.5, 0.16), (0.488, 0.34), (0.5, 0.57)], [0.016, 0.013, 0.012])
    for s in (-1, 1):
        t = np.linspace(0, 1, 30)
        b.stroke(list(zip(0.5 + s * 0.290 * t ** 1.3, 0.17 + 0.41 * t ** 0.8)), 0.010)
        x1, y1 = 0.5 + 0.200 * s, 0.500
        _leaf(b, 0.5 + 0.01 * s, 0.150, x1, y1, 0.082, 0.26 * s)
        _leaf(b, 0.5 + 0.01 * s, 0.150, 0.5 + 0.320 * s, 0.300, 0.060, -0.22 * s)
    b.ring(0.110, 0.014)
    ink = b.done()
    return dict(tile=1.0, relief=0.3, pool=0.10, coat=1.0, height=0.0007 * noise(2, seed=34, octaves=2), ink=ink, ink_color="#1f7a5c", inked=0.96)


def octopus():  # One octopus reaching all round the pot, with urchins and weed in every gap, as in Crete 3500 years ago.
    b, r = _Brush(), rng(41)
    x0, y0 = 0.5, 0.60
    arms = []
    for i in range(8):
        s = -1 if i < 4 else 1
        k = i % 4
        t = np.linspace(0, 1, 90)
        aim = [0.62, 0.10, -0.30, -0.85][k]
        long = [0.36, 0.36, 0.36, 0.40][k]
        out = long * t
        turn = aim + [0.75, 0.75, -0.75, -0.75][k] * np.sin(t * np.pi * 1.1)
        x = np.cumsum(np.cos(turn)) * long / 90
        y = np.cumsum(np.sin(turn)) * long / 90
        # The tip curls.
        n = 46
        a0 = np.arctan2(y[-1] - y[-3], x[-1] - x[-3])
        q = np.linspace(0, 1, n)
        w = [1, 1, -1, -1][k]
        ang = a0 + w * q * 2 * np.pi * 1.25
        rad = 0.0085 * (1 - 0.75 * q)
        cx = x[-1] + np.cumsum(np.cos(ang) * rad)
        cy = y[-1] + np.cumsum(np.sin(ang) * rad)
        px = x0 + s * (0.045 + np.concatenate([x, cx]))
        py = y0 - 0.02 + np.concatenate([y, cy])
        wide = np.linspace(0.044, 0.010, len(px))
        b.stroke(list(zip(px, py)), wide)
        arms.append((px, py, wide))
    _leaf(b, x0, y0 - 0.10, x0, y0 + 0.21, 0.150)
    b.dot(x0, y0 - 0.02, 0.080, high=0.075)
    for px, py, wide in arms:  # Suckers, left bare.
        for j in range(6, len(px) - 26, 7):
            b.dot(px[j], py[j], wide[j] * 0.26, 0)
    for s in (-1, 1):
        b.dot(x0 + 0.040 * s, y0 + 0.022, 0.030, 0)
        b.dot(x0 + 0.040 * s, y0 + 0.022, 0.014)
    for x, y in [(0.04, 0.60), (0.24, 0.90), (0.78, 0.90), (0.30, 0.17), (0.72, 0.16), (0.98, 0.30)]:  # Urchins.
        for k in range(12):
            a = k * np.pi / 6
            b.stroke([(x + 0.014 * np.cos(a), y + 0.014 * np.sin(a)), (x + 0.036 * np.cos(a), y + 0.036 * np.sin(a))], [0.008, 0.004])
        b.dot(x, y, 0.016)
    for x, y, s in [(0.5, 0.13, 1), (0.02, 0.82, 1), (0.03, 0.12, -1)]:  # Weed.
        for k in range(-2, 3):
            _leaf(b, x, y - 0.03, x + 0.030 * k, y + 0.060 - 0.010 * abs(k), 0.016)
    b.ring(0.965, 0.026)
    b.ring(0.045, 0.030)
    ink = b.done()
    return dict(tile=1.0, relief=0.3, pool=0.14, coat=0.55, height=0.0010 * noise(3, seed=42, octaves=3), ink=ink * (0.84 + 0.16 * norm(noise(7, seed=43))), ink_color="#3a1c12", inked=1.0)


def dolphins():  # Black figures on orange, with scratched lines, between a key pattern and a row of rays.
    b = _Brush()
    b.ring(0.970, 0.040)
    many = 6
    for y in (0.905, 0.795):
        b.ring(y, 0.011, 0.0)
    for i in range(many):  # The key pattern, all one line.
        w = 1 / many
        x = i * w
        p = [(0, 0), (0.84, 0), (0.84, 0.92), (0.30, 0.92), (0.30, 0.45), (0.56, 0.45)]
        b.stroke([(x + px * w, 0.815 + py * 0.072) for px, py in p], 0.0125)
        b.stroke([(x, 0.815), (x + w, 0.815)], 0.0125)
    for i in range(2):
        x, y, s = (i + 0.5) / 2, 0.555 + 0.030 * (1 if i else -1), 1
        t = np.linspace(0, 1, 40)
        cx = x - 0.185 + 0.370 * t
        cy = y - 0.060 + 0.115 * np.sin(np.pi * (0.10 + 0.80 * t))
        b.stroke(list(zip(cx, cy)), 0.098 * np.sin(np.pi * np.clip(t ** 0.80, 0, 1)) ** 0.75 + 0.008)
        b.stroke([(cx[-3], cy[-3]), (cx[-1] + 0.030, cy[-1] - 0.022)], [0.026, 0.008])  # The beak.
        _leaf(b, cx[20], cy[20] + 0.035, cx[12], cy[12] + 0.105, 0.040, 0.2)
        _leaf(b, cx[25], cy[25] - 0.030, cx[19], cy[19] - 0.110, 0.034, -0.2)
        for k in (-1, 1):
            _leaf(b, cx[1], cy[1], cx[0] - 0.060, cy[0] + 0.052 * k - 0.010, 0.034, 0.15 * k)
        b.dot(cx[34], cy[34] + 0.010, 0.0065, 0)
        b.stroke([(cx[30], cy[30] + 0.040), (cx[31], cy[31]), (cx[30], cy[30] - 0.034)], 0.0055, 0)
        b.stroke(list(zip(cx[6:29], cy[6:29] - 0.012)), 0.005, 0)
    for y in (0.385, 0.360):
        b.ring(y, 0.011, 0.0)
    for i in range(12):
        x = (i + 0.5) / 12
        b.shape([(x - 0.028, 0.09), (x + 0.028, 0.09), (x, 0.315)])
    b.ring(0.080, 0.030, 0.0)
    ink = b.done()
    return dict(tile=1.0, relief=0.25, pool=0.10, coat=0.75, height=0.0006 * noise(3, seed=44, octaves=2), ink=ink, ink_color="#17110f", inked=1.0)


def hares_fur():  # Rust-brown streaks as fine as fur, running down out of the rim through a black glaze.
    u, v = grid()
    fine = 0.5 * noise(48, 2, seed=51, octaves=2) + 0.6 * noise(24, 1, seed=52, octaves=3)
    a = step(0.05, 0.75, fine + 1.35 * step(0.42, 1.0, v) - 0.72)
    ink = a * step(0.16, 0.45, v)
    ink = np.maximum(ink, 0.9 * step(0.93, 0.985, v))
    return dict(tile=1.0, relief=0.35, pool=0.35, coat=1.15, height=0.0010 * noise(4, 2, seed=53, octaves=3), ink=blur(ink, (2.5, 0.7)), ink_color="#a8642c", inked=0.80)


def feathered():  # Bands of dark slip trailed on cream, then a point drawn through them, up and down by turns.
    u, v = grid()
    many = 6
    x = u * many
    d = np.abs(x % 1 - 0.5) * 2  # 0 at one line, 1 at the next.
    pull = 0.060 * np.exp(-d / 0.20) - 0.060 * np.exp(-(1 - d) / 0.20)
    y = (v + pull + 0.006 * noise(3, 3, seed=61, octaves=2)) * 11
    line = np.abs(y % 1 - 0.5) * 2
    ink = step(0.60, 0.42, line)
    ink *= step(0.10, 0.14, v) * step(0.965, 0.945, v)
    return dict(tile=1.0, relief=0.7, pool=0.28, coat=1.0, height=blur(0.0022 * ink, 1.5) + 0.0009 * noise(3, seed=62, octaves=2), ink=ink * (0.88 + 0.12 * norm(noise(6, seed=63))), ink_color="#4a2212", inked=0.97)


def ships():  # Blue on white tin glaze: a small ship on a line of sea, and flower sprays between.
    b, r = _Brush(), rng(71)
    for y, w in [(0.965, 0.022), (0.925, 0.008), (0.115, 0.008), (0.085, 0.016)]:
        b.ring(y, w)
    x, y = 0.27, 0.40
    b.shape([(x - 0.130, y + 0.045), (x + 0.120, y + 0.045), (x + 0.150, y + 0.085), (x + 0.085, y - 0.010), (x - 0.095, y - 0.010), (x - 0.150, y + 0.080)])
    for dx, high in [(-0.070, 0.27), (0.035, 0.33)]:
        b.stroke([(x + dx, y + 0.03), (x + dx, y + high)], 0.008)
        for k in range(2):
            y0 = y + 0.075 + k * 0.105 + (0.02 if dx > 0 else 0)
            w = 0.046 - 0.010 * k
            q = np.linspace(0, 1, 12)
            bulge = [(x + dx + w + 0.030 * np.sin(np.pi * t), y0 + 0.088 * t) for t in q]
            b.shape([(x + dx - w, y0), (x + dx + w, y0)] + bulge + [(x + dx + w, y0 + 0.088), (x + dx - w, y0 + 0.088)], 150)
            b.stroke([(x + dx - w, y0)] + bulge + [(x + dx - w, y0 + 0.088), (x + dx - w, y0)], 0.007)
        b.shape([(x + dx, y + high), (x + dx - 0.065, y + high - 0.010), (x + dx, y + high - 0.026)])
    for k in range(3):
        u = np.linspace(-0.21 + 0.03 * k, 0.21 - 0.03 * k, 40)
        b.stroke(list(zip(x + u, y - 0.030 - 0.036 * k + 0.008 * np.sin(u * 60 + k))), 0.008)
    x, y = 0.76, 0.30
    b.stroke([(x, y - 0.10), (x + 0.012, y + 0.12), (x, y + 0.29)], 0.010)
    for dy, dx, rad in [(0.33, 0.0, 0.052), (0.17, -0.100, 0.036), (0.21, 0.105, 0.036)]:
        if dx:
            b.stroke([(x + 0.008, y + dy - 0.12), (x + dx * 0.6, y + dy - 0.05), (x + dx, y + dy)], 0.008)
        for k in range(6):
            a = k * np.pi / 3 + 0.3
            b.dot(x + dx + rad * 0.66 * np.cos(a), y + dy + rad * 0.66 * np.sin(a), rad * 0.42, 215)
        b.dot(x + dx, y + dy, rad * 0.30, 0)
        b.dot(x + dx, y + dy, rad * 0.16)
    for s, dy in [(-1, 0.02), (1, 0.05), (-1, -0.05), (1, -0.03)]:
        _leaf(b, x + 0.005, y + dy, x + 0.095 * s, y + dy + 0.055, 0.032, 0.15 * s)
    ink = b.done()
    return dict(tile=1.0, relief=0.3, pool=0.10, coat=1.0, height=0.0008 * noise(3, seed=72, octaves=3), ink=ink * (0.80 + 0.20 * norm(noise(6, seed=73))), ink_color="#1d4596", inked=0.98)


def gold_mended():  # Broken once, and mended with lacquer and gold, which stands a little proud.
    b, r = _Brush(), rng(86)
    def crack(points, w):
        p = [points[0]]
        for q in points[1:]:
            q = np.array(q); a = np.array(p[-1])
            n = 7
            for k in range(1, n + 1):
                c = a + (q - a) * k / n
                p.append(tuple(c + (r.normal(0, 0.0060, 2) if k < n else 0)))
        b.stroke(p, w * (0.85 + 0.3 * r.random(len(p))))
    hub = (0.40, 0.55)
    for to in [[(0.30, 0.80), (0.33, 1.01)], [(0.62, 0.66), (0.71, 0.85), (0.69, 1.01)], [(0.18, 0.42), (-0.02, 0.36), (-0.18, 0.22), (-0.20, -0.01)], [(0.49, 0.30), (0.44, -0.01)]]:
        crack([hub] + to, 0.019)
    crack([(0.62, 0.66), (0.80, 0.50), (0.82, 0.36)], 0.014)
    crack([(0.49, 0.30), (0.64, 0.22), (0.80, 0.22)], 0.014)
    b.dot(*hub, 0.021)
    ink = b.done()
    return dict(tile=1.0, relief=1.2, pool=0.10, coat=1.2, height=0.006 * blur(ink, 2.5) + 0.0006 * noise(2, seed=87, octaves=2), ink=step(0.25, 0.7, ink), ink_color="#d9a02c", inked=1.0)
