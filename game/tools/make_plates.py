#!/usr/bin/env python3
"""Paints the plates of the mending tray in blue on cream, one 512 pixel picture each in game/look/tex/plates/.

    python3 game/tools/make_plates.py              all of them
    python3 game/tools/make_plates.py heron wave   some of them
    SHEET=/tmp/sheet.png ...                       and all of them side by side to look at

Everything is a brush stroke through a few points, or a wash inside an outline, kept as how much blue lies where. Only
at the end does that become colour, so strokes darken where they cross and washes pool at their edges as cobalt does.
The plate's edge is at 1, its flat middle ends at about 0.58, and y goes down.
"""
import math
import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "look/tex/plates"
SIZE = 512
N = SIZE * 3
INKS = [(0.0, (246, 238, 219)), (0.14, (205, 217, 224)), (0.34, (140, 173, 208)), (0.58, (67, 111, 178)), (0.80, (32, 66, 143)), (1.05, (15, 32, 92))]


def noise(seed, scale):
    r = np.random.default_rng(seed)
    n = max(3, int(N / scale))
    small = Image.fromarray((r.random((n, n)) * 255).astype("u1"))
    return np.asarray(small.resize((N, N), Image.BICUBIC), dtype="f4") / 255.0


CLOUDS = noise(1, 170) * 0.6 + noise(2, 60) * 0.4
GRAIN = noise(3, 9)


def curve(pts, closed=False, per=26):
    """A smooth line through the points."""
    p = np.array(pts, dtype="f8")
    if len(p) < 3 and not closed:
        t = np.linspace(0, 1, per * 2)[:, None]
        return p[0] * (1 - t) + p[-1] * t
    q = np.vstack([p[-1], p, p[0], p[1]]) if closed else np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        t = np.linspace(0, 1, per, endpoint=False)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.vstack(out + [q[-2][None]])


def ring(cx, cy, rx, ry=None, n=16, turn=0.0, a0=0.0, a1=math.tau):
    ry = rx if ry is None else ry
    out = []
    for i in range(n + (0 if a1 - a0 >= math.tau - 1e-6 else 1)):
        a = a0 + (a1 - a0) * i / n
        x, y = math.cos(a) * rx, math.sin(a) * ry
        out.append((cx + x * math.cos(turn) - y * math.sin(turn), cy + x * math.sin(turn) + y * math.cos(turn)))
    return out


class Plate:
    def __init__(self, seed):
        self.ink = np.zeros((N, N), dtype="f4")
        self.rng = np.random.default_rng(seed)

    def px(self, pts):
        return (np.asarray(pts, dtype="f8") * 0.5 + 0.5) * N

    def _on(self, draw_it, pad=8):
        """Draws into a mask and gives the part of it that was touched."""
        im = Image.new("L", (N, N), 0)
        draw_it(ImageDraw.Draw(im))
        box = im.getbbox()
        if box is None:
            return None
        x0, y0, x1, y1 = max(0, box[0] - pad), max(0, box[1] - pad), min(N, box[2] + pad), min(N, box[3] + pad)
        return im.crop((x0, y0, x1, y1)), (slice(y0, y1), slice(x0, x1))

    def wash(self, pts, d, pool=0.16, closed=True, smooth=True, keep=False, fade=None):
        """Blue inside an outline. It covers what was there, or lies over it with `keep`. `fade` is (dx, dy, how much)."""
        p = curve(pts, True) if smooth else np.asarray(pts)
        got = self._on(lambda g: g.polygon([tuple(q) for q in self.px(p)], fill=255), 24)
        if got is None:
            return
        im, at = got
        m = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2)), dtype="f4") / 255.0
        soft = np.asarray(im.filter(ImageFilter.GaussianBlur(13)), dtype="f4") / 255.0
        tone = d * (0.78 + 0.44 * CLOUDS[at]) + (pool * np.clip(1.75 - soft * 1.75, 0, 1) if d > 0 else 0.0)
        if fade:
            h, w = m.shape
            yy, xx = np.mgrid[0:h, 0:w]
            t = (xx / w - 0.5) * fade[0] + (yy / h - 0.5) * fade[1]
            tone = tone * np.clip(1 + t * fade[2], 0.0, 2.2)
        old = self.ink[at]
        self.ink[at] = np.maximum(old, tone * m) if keep else old * (1 - m) + tone * m

    def line(self, pts, w=0.012, d=0.88, how="both", smooth=True, closed=False, wobble=0.12):
        """One stroke of the brush. `how`: both ends thin, "in" begins thick, "out" ends thick, or "even"."""
        p = curve(pts, closed) if smooth or closed else np.asarray(pts, dtype="f8")
        step = np.hypot(*np.diff(p, axis=0).T)
        far = np.concatenate([[0], np.cumsum(step)])
        if far[-1] <= 0:
            return
        n = max(4, int(far[-1] / max(w * 0.16, 0.0022)))
        at = np.linspace(0, far[-1], n)
        x, y = np.interp(at, far, p[:, 0]), np.interp(at, far, p[:, 1])
        t = at / far[-1]
        shape = {"both": 0.22 + 0.78 * np.sin(np.pi * np.clip(t, 0, 1)) ** 0.6, "in": 1.0 - 0.86 * t**1.4, "out": 0.14 + 0.86 * t**0.8, "even": np.ones(n)}[how]
        a, b = self.rng.random(2) * math.tau
        shape = shape * (1 + wobble * (np.sin(t * far[-1] * 23 + a) * 0.6 + np.sin(t * far[-1] * 57 + b) * 0.4))
        q = self.px(np.stack([x, y], 1))
        r = np.maximum(w * 0.5 * shape * N * 0.5, 0.9)

        def paint(g):
            for (cx, cy), k in zip(q, r):
                g.ellipse((cx - k, cy - k, cx + k, cy + k), fill=255)

        im, to = self._on(paint)
        m = np.asarray(im.filter(ImageFilter.GaussianBlur(0.9)), dtype="f4") / 255.0
        old = self.ink[to]
        if d <= 0.0:  # Scratched out again, down to the cream.
            self.ink[to] = old * (1 - m)
        else:
            self.ink[to] = np.maximum(old, (d * (0.86 + 0.22 * CLOUDS[to]) + 0.05 * GRAIN[to]) * m)

    def dot(self, x, y, r, d=0.88):
        self.line([(x - r * 0.1, y), (x + r * 0.1, y)], r * 2, d, "even")

    def shape(self, pts, d, w=0.012, ink=0.9, **k):
        self.wash(pts, d, **k)
        self.line(pts, w, ink, "even", closed=True, wobble=0.30)

    def leaf(self, x, y, angle, long, wide, d=0.7, vein=True):
        """One press of a full brush, with its vein left open."""
        c, s = math.cos(angle), math.sin(angle)
        f = lambda u, v: (x + c * u - s * v, y + s * u + c * v)
        self.wash([f(0, 0), f(long * 0.30, -wide * 0.46), f(long * 0.72, -wide * 0.36), f(long, 0), f(long * 0.70, wide * 0.40), f(long * 0.28, wide * 0.46)], d, 0.22)
        if vein:
            self.line([f(long * 0.08, 0), f(long * 0.5, wide * 0.05), f(long * 0.86, 0)], wide * 0.13, 0.0, "in")

    # Edges --------------------------------------------------------------------------------------------------------

    def circle(self, r, w=0.010, d=0.85):
        self.line(ring(0, 0, r, n=40), w, d, "even", closed=True, wobble=0.22)

    def band(self, r0, r1, d):
        """A broad turn of the wheel under a full brush."""
        yy, xx = np.mgrid[0:N, 0:N]
        r = np.hypot(xx / N * 2 - 1, yy / N * 2 - 1)
        e = 0.004
        m = np.clip((r - r0) / e, 0, 1) * np.clip((r1 - r) / e, 0, 1)
        t = (r - r0) / (r1 - r0)
        tone = d * (0.76 + 0.40 * CLOUDS + 0.10 * GRAIN) + 0.14 * np.clip(np.abs(t - 0.5) * 2, 0, 1) ** 6
        self.ink = self.ink * (1 - m) + tone.astype("f4") * m

    def around(self, n, what, turn=0.0):
        for i in range(n):
            what(i, turn + i * math.tau / n)


def polar(a, r):
    return math.cos(a) * r, math.sin(a) * r


def edge_scales(p):
    """Waves behind waves."""
    p.circle(0.725, 0.012)
    for row, r in enumerate([0.955, 0.885, 0.815]):
        n = 34
        for i in range(n):
            a = (i + 0.5 * (row % 2)) * math.tau / n
            x, y = polar(a, r)
            back = a + math.pi
            for k, w in [(0.078, 0.010), (0.050, 0.008), (0.024, 0.009)]:
                if k == 0.078:
                    p.wash([(x + math.cos(back + b) * k, y + math.sin(back + b) * k) for b in np.linspace(-1.5, 1.5, 9)], 0.10 + 0.10 * row, 0.05, smooth=False)
                p.line([(x + math.cos(back + b) * k, y + math.sin(back + b) * k) for b in np.linspace(-1.35, 1.35, 7)], w, 0.78, "both")
    p.band(0.958, 1.02, 0.86)


def edge_vine(p, leaves=26, fruit=True):
    p.circle(0.735, 0.016)
    p.circle(0.710, 0.006, 0.6)
    p.line([polar(i * math.tau / 78, 0.852 + 0.026 * math.sin(i * math.tau / 78 * 13)) for i in range(78)], 0.011, 0.80, "even", closed=True)
    for i in range(leaves):
        a = i * math.tau / leaves
        s = 1 if i % 2 else -1
        x, y = polar(a, 0.852 + 0.02 * s)
        p.leaf(x, y, a + (0.75 if s > 0 else math.pi - 0.75), 0.118, 0.074, 0.72 if s > 0 else 0.46)
        if fruit:
            x, y = polar(a + 0.115, 0.852 - 0.040 * s)
            p.dot(x, y, 0.016, 0.8)
    p.band(0.955, 1.02, 0.80)


def edge_rope(p):
    p.band(0.735, 0.765, 0.62)
    p.band(0.925, 1.02, 0.84)
    for i in range(46):
        a = i * math.tau / 46
        p.line([polar(a, 0.785), polar(a + 0.045, 0.825), polar(a + 0.095, 0.862), polar(a + 0.14, 0.905)], 0.034, 0.60, "both")
    p.circle(0.778, 0.007, 0.7)
    p.circle(0.912, 0.007, 0.7)


def edge_drops(p):
    """A dark edge with drops left open in it."""
    p.band(0.775, 1.02, 0.80)
    for i in range(30):
        a = i * math.tau / 30
        x, y = polar(a, 0.945)
        p.leaf(x, y, a + math.pi, 0.115, 0.062, 0.0, False)
        x, y = polar(a, 0.905)
        p.dot(x, y, 0.012, 0.8)
        x, y = polar(a + math.pi / 30, 0.835)
        p.dot(x, y, 0.013, 0.0)
    p.circle(0.745, 0.009, 0.8)


def edge_net(p):
    """Fishing net, with floats."""
    p.band(0.735, 0.752, 0.75)
    for i in range(48):
        a = i * math.tau / 48
        for s in (-1, 1):
            p.line([polar(a, 0.755), polar(a + s * 0.075, 0.845), polar(a + s * 0.131, 0.955)], 0.0085, 0.72, "even")
    for i in range(12):
        x, y = polar(i * math.tau / 12, 0.852)
        p.shape(ring(x, y, 0.052, n=10), 0.0, 0.012)
        p.wash(ring(x, y, 0.030, n=9), 0.66)
    p.band(0.955, 1.02, 0.84)


def edge_steps(p):
    """Little hills with something growing on every other one."""
    p.circle(0.725, 0.010)
    for i in range(20):
        a = i * math.tau / 20
        w = math.pi / 20
        p.wash([polar(a - w, 0.965), polar(a - w * 0.55, 0.850), polar(a, 0.812), polar(a + w * 0.55, 0.850), polar(a + w, 0.965)], 0.46 if i % 2 else 0.24, 0.24)
        p.line([polar(a - w * 0.95, 0.94), polar(a - w * 0.5, 0.85), polar(a, 0.812), polar(a + w * 0.5, 0.85), polar(a + w * 0.95, 0.94)], 0.010, 0.85)
        if i % 2 == 0:
            p.line([polar(a, 0.815), polar(a + 0.01, 0.775)], 0.009)
            for s in (-1, 1):
                x, y = polar(a, 0.795)
                p.leaf(x, y, a + math.pi + s * 0.9, 0.042, 0.026, 0.75, False)
        else:
            p.dot(*polar(a, 0.775), 0.010)
    p.band(0.952, 1.02, 0.84)


def edge_strokes(p, n=44):
    """Quick strokes of the brush, long and short."""
    p.circle(0.735, 0.018, 0.85)
    for i in range(n):
        a = i * math.tau / n
        far = 0.915 if i % 2 else 0.865
        p.line([polar(a, 0.775), polar(a + 0.012, far)], 0.030 if i % 2 else 0.022, 0.62 if i % 2 else 0.85, "out")
    p.band(0.945, 1.02, 0.78)


def edge_flowers(p):
    p.band(0.750, 1.02, 0.74)
    p.circle(0.725, 0.007, 0.7)
    for i in range(14):
        a = i * math.tau / 14
        cx, cy = polar(a, 0.868)
        for k in range(5):
            b = k * math.tau / 5 + a
            p.leaf(cx, cy, b, 0.060, 0.050, 0.0, False)
        p.dot(cx, cy, 0.015, 0.75)
        cx, cy = polar(a + math.pi / 14, 0.870)
        for s in (-1, 0, 1):
            p.line([(cx, cy), polar(a + math.pi / 14 + s * 0.055, 0.915 - 0.02 * abs(s))], 0.013, 0.0, "out")
        p.dot(*polar(a + math.pi / 14, 0.815), 0.010, 0.0)


# Small things that turn up in several paintings ----------------------------------------------------------------------


def water(p, y, x0, x1, n=3, d=0.55, gap=0.055, w=0.013):
    for i in range(n):
        off = 0.05 * (i % 2)
        a, b = x0 + 0.05 * i + off, x1 - 0.07 * i + off
        k = max(3, int((b - a) / 0.11))
        pts = [(a + (b - a) * j / k, y + i * gap + (0.010 if j % 2 else -0.010)) for j in range(k + 1)]
        p.line(pts, w, d * (1 - 0.12 * i))


def bird(p, x, y, s, d=0.85):
    p.line([(x - s, y - s * 0.25), (x - s * 0.5, y - s * 0.42), (x, y)], s * 0.20, d, "out")
    p.line([(x, y), (x + s * 0.45, y - s * 0.52), (x + s, y - s * 0.40)], s * 0.20, d, "in")


def star(p, x, y, s, d=0.8):
    for k in range(4):
        a = k * math.pi / 4 + 0.2
        c = 1.0 if k % 2 == 0 else 0.6
        p.line([(x - math.cos(a) * s * c, y - math.sin(a) * s * c), (x + math.cos(a) * s * c, y + math.sin(a) * s * c)], s * 0.26, d)


def boat(p, x, y, s, sail=True):
    p.shape([(x - s, y - s * 0.22), (x - s * 0.62, y + s * 0.22), (x + s * 0.55, y + s * 0.24), (x + s, y - s * 0.28), (x, y - s * 0.10)], 0.72, s * 0.08)
    if sail:
        p.line([(x, y - s * 0.1), (x + s * 0.02, y - s * 1.5)], s * 0.10)
        p.shape([(x + s * 0.10, y - s * 1.42), (x + s * 0.78, y - s * 0.72), (x + s * 0.72, y - s * 0.34), (x + s * 0.12, y - s * 0.28)], 0.10, s * 0.07)
        p.shape([(x - s * 0.08, y - s * 1.20), (x - s * 0.60, y - s * 0.40), (x - s * 0.08, y - s * 0.30)], 0.34, s * 0.07)


def cup(p, x, y, s, steam=True, d=0.12):
    p.line([(x + s * 0.70, y - s * 0.30), (x + s * 1.18, y - s * 0.32), (x + s * 1.10, y + s * 0.16), (x + s * 0.55, y + s * 0.26)], s * 0.16)
    p.shape([(x - s * 0.78, y - s * 0.5), (x - s * 0.64, y + s * 0.22), (x - s * 0.28, y + s * 0.55), (x + s * 0.28, y + s * 0.55), (x + s * 0.64, y + s * 0.22), (x + s * 0.78, y - s * 0.5)], d, s * 0.12)
    p.shape(ring(x, y - s * 0.5, s * 0.78, s * 0.20, 14), 0.55, s * 0.10)
    p.line([(x - s * 0.62, y + s * 0.02), (x, y + s * 0.14), (x + s * 0.62, y + s * 0.02)], s * 0.12, 0.7)
    if steam:
        for k in (-0.28, 0.22):
            p.line([(x + s * k, y - s * 0.95), (x + s * (k + 0.18), y - s * 1.30), (x + s * (k - 0.10), y - s * 1.65), (x + s * (k + 0.12), y - s * 2.05)], s * 0.13, 0.50)


def teapot(p, x, y, s, flip=1, turn=0.0, d=0.52):
    c, q = math.cos(turn), math.sin(turn)

    def f(u, v):
        u, v = u * flip * s, v * s
        return x + u * c - v * q, y + u * q + v * c

    p.line([f(-0.72, -0.42), f(-1.28, -0.50), f(-1.38, 0.10), f(-0.74, 0.40)], s * 0.17)
    p.shape([f(0.62, 0.36), f(1.02, 0.16), f(1.12, -0.32), f(1.42, -0.60), f(1.22, -0.74), f(0.92, -0.46), f(0.74, -0.20)], d, s * 0.08)
    p.shape([f(-0.44, -0.66), f(-0.86, -0.24), f(-0.88, 0.28), f(-0.52, 0.70), f(0.0, 0.78), f(0.52, 0.70), f(0.88, 0.28), f(0.86, -0.24), f(0.44, -0.66)], d, s * 0.09)
    p.wash([f(-0.40, -0.30), f(-0.58, 0.05), f(-0.42, 0.38), f(0, 0.48), f(0.42, 0.38), f(0.58, 0.05), f(0.40, -0.30), f(0, -0.40)], 0.0)
    for k in range(5):
        a = k * math.tau / 5 - math.pi / 2
        p.line([f(0, 0.04), f(math.cos(a) * 0.29, 0.04 + math.sin(a) * 0.29)], s * 0.18, 0.72, "out")
    p.shape([f(-0.48, -0.64), f(-0.30, -0.86), f(0, -0.94), f(0.30, -0.86), f(0.48, -0.64), f(0, -0.58)], d * 0.8, s * 0.08)
    p.dot(*f(0, -1.03), s * 0.12)


def small_crab(p, x, y, s, d=0.62):
    for k in (-1, 1):
        for i in range(3):
            p.line([(x + k * s * 0.55, y + s * (0.05 + 0.14 * i)), (x + k * s * (1.05 - 0.10 * i), y - s * 0.10 + s * 0.24 * i), (x + k * s * (1.25 - 0.14 * i), y + s * (0.52 + 0.10 * i))], s * 0.15, 0.85, "in")
        p.line([(x + k * s * 0.6, y - s * 0.1), (x + k * s * 1.08, y - s * 0.32), (x + k * s * 0.98, y - s * 0.66)], s * 0.19)
        p.shape([(x + k * s * 0.90, y - s * 0.60), (x + k * s * 0.66, y - s * 0.92), (x + k * s * 0.80, y - s * 1.22), (x + k * s * 0.98, y - s * 0.96), (x + k * s * 1.18, y - s * 1.24), (x + k * s * 1.30, y - s * 0.90), (x + k * s * 1.10, y - s * 0.60)], d, s * 0.08)
        p.line([(x + k * s * 0.20, y - s * 0.36), (x + k * s * 0.24, y - s * 0.66)], s * 0.11, 0.85, "even")
    p.shape([(x - s * 0.80, y - s * 0.10), (x - s * 0.45, y - s * 0.42), (x, y - s * 0.48), (x + s * 0.45, y - s * 0.42), (x + s * 0.80, y - s * 0.10), (x + s * 0.50, y + s * 0.36), (x, y + s * 0.46), (x - s * 0.50, y + s * 0.36)], d, s * 0.09)
    for k in (-1, 1):
        p.shape(ring(x + k * s * 0.25, y - s * 0.74, s * 0.14, n=9), 0.0, s * 0.07)
        p.dot(x + k * s * 0.26, y - s * 0.73, s * 0.055, 1.0)
    p.line([(x - s * 0.24, y + s * 0.08), (x, y + s * 0.20), (x + s * 0.24, y + s * 0.08)], s * 0.08, 0.0)


def house(p, x, y, w, h, roof=0.70, wall=0.0, chimney=False, tilt=0.0):
    f = lambda u, v: (x + u * w + v * h * tilt, y - v * h)
    if chimney:
        p.wash([f(0.18, 1.0), f(0.18, 1.62), f(0.36, 1.62), f(0.36, 1.0)], 0.75, 0.1, smooth=False)
    p.wash([f(-0.5, 0), f(-0.5, 1), f(0.5, 1), f(0.5, 0)], wall, 0.05, smooth=False)
    p.line([f(-0.5, 0), f(-0.5, 1)], 0.010, 0.85, "even")
    p.line([f(0.5, 0), f(0.5, 1)], 0.010, 0.85, "even")
    p.wash([f(-0.66, 0.92), f(0, 1.62), f(0.66, 0.92)], roof, 0.15, smooth=False)
    p.wash([f(-0.12, 0), f(-0.12, 0.42), f(0.14, 0.42), f(0.14, 0)], 0.8, 0.0, smooth=False)
    p.dot(*f(0.30, 0.62), 0.010, 0.8)


def puff(p, x, y, rx, ry, d, lobes=9, ink=0.62, w=0.011, inside=True):
    """A cloud, or the top of a tree: round lobes along its edge, and curls inside. `ink` 0 leaves the edge soft."""
    out = []
    for i in range(lobes):
        a = i * math.tau / lobes + p.rng.uniform(-0.06, 0.06)
        k = p.rng.uniform(0.92, 1.08)
        cx, cy = x + math.cos(a) * rx * 0.76 * k, y + math.sin(a) * ry * 0.72 * k
        r = (rx + ry) * 0.5 * (2.9 / lobes) * p.rng.uniform(0.95, 1.12)
        for b in np.linspace(a - 1.35, a + 1.35, 9):
            out.append((cx + math.cos(b) * r, cy + math.sin(b) * r))
    p.wash(out, d, 0.24, smooth=False)
    if ink:
        p.line(out + out[:1], w, ink, "even", smooth=False, wobble=0.35)
    if inside:
        for i in range(3):
            a = p.rng.uniform(0, math.tau)
            cx, cy = x + math.cos(a + i * 2.1) * rx * 0.36, y + math.sin(a + i * 2.1) * ry * 0.34
            p.line(ring(cx, cy, rx * 0.20, ry * 0.18, 8, a0=2.6, a1=6.6), w * 0.9, max(ink, 0.5) * 0.9)


# The paintings -------------------------------------------------------------------------------------------------------


def crab_tree(p):
    edge_vine(p)
    p.wash([(-0.56, 0.50), (-0.30, 0.44), (0.05, 0.46), (0.36, 0.43), (0.57, 0.50), (0.36, 0.585), (0, 0.61), (-0.36, 0.585)], 0.26, 0.2)
    # The tree has grown bent, from walking.
    p.wash([(-0.085, 0.20), (-0.045, 0.02), (-0.110, -0.14), (-0.035, -0.32), (0.030, -0.30), (-0.012, -0.12), (0.070, 0.02), (0.090, 0.20)], 0.70, 0.3)
    p.line([(-0.06, -0.08), (-0.20, -0.17), (-0.30, -0.18)], 0.034, 0.85, "in")
    p.line([(0.02, -0.03), (0.17, -0.10), (0.28, -0.10)], 0.030, 0.85, "in")
    for x, y, r, d in [(-0.35, -0.23, 0.175, 0.26), (0.34, -0.17, 0.175, 0.30), (-0.17, -0.40, 0.200, 0.40), (0.19, -0.37, 0.200, 0.46), (0.01, -0.50, 0.155, 0.28)]:
        puff(p, x, y, r, r * 0.80, d, 9, 0.80, 0.012, False)
        for i in range(8):  # Leaves, each one dab.
            a, k = i * 2.4, 0.25 + 0.42 * (i % 3) / 2
            p.leaf(x + math.cos(a) * r * k, y + math.sin(a) * r * 0.72 * k, -0.9 + 0.5 * math.sin(i * 2.0), 0.060, 0.036, 0.84, False)
    p.wash([(-0.33, -0.205), (-0.29, -0.165), (-0.22, -0.160), (-0.18, -0.205), (-0.25, -0.19)], 0.95, 0)  # A nest, and somebody in it.
    p.shape([(-0.29, -0.21), (-0.285, -0.265), (-0.245, -0.275), (-0.215, -0.235), (-0.22, -0.205)], 0.0, 0.010)
    p.wash([(-0.295, -0.262), (-0.335, -0.250), (-0.292, -0.240)], 0.95, 0)
    p.dot(-0.262, -0.250, 0.007, 1)
    small_crab(p, 0.0, 0.32, 0.255, 0.58)
    p.leaf(0.40, 0.15, 1.2, 0.070, 0.040, 0.6)
    p.leaf(-0.47, 0.17, 2.1, 0.060, 0.036, 0.5)


def whale_moon(p):
    edge_scales(p)
    p.wash(ring(0, 0, 0.700, n=30), 0.30, 0.10, fade=(0, -1, 0.9))
    p.wash(ring(-0.24, -0.32, 0.225, n=20), 0.0)
    p.line(ring(-0.24, -0.32, 0.225, n=20), 0.012, 0.85, "even", closed=True)
    p.wash([(-0.30, -0.40), (-0.24, -0.43), (-0.20, -0.38), (-0.26, -0.35)], 0.13, 0.1)
    p.wash([(-0.17, -0.27), (-0.12, -0.28), (-0.12, -0.22), (-0.17, -0.22)], 0.13, 0.1)
    for x, y, s in [(0.16, -0.50, 0.038), (0.40, -0.34, 0.030), (0.30, -0.13, 0.022), (-0.55, -0.12, 0.025), (0.02, -0.18, 0.018), (0.54, -0.12, 0.020)]:
        star(p, x, y, s, 0.0)
    # The whale fills the lower half, with its tail out over the edge.
    body = [(-0.58, 0.18), (-0.50, 0.02), (-0.28, -0.07), (0.02, -0.03), (0.28, 0.07), (0.45, 0.03), (0.54, -0.10), (0.60, -0.02), (0.55, 0.14), (0.38, 0.30), (0.08, 0.38), (-0.26, 0.41), (-0.50, 0.34)]
    p.wash(body, 0.86, 0.12, fade=(0, -1, 0.35))
    p.wash([(0.55, -0.04), (0.44, -0.18), (0.36, -0.22), (0.46, -0.25), (0.57, -0.17), (0.66, -0.27), (0.76, -0.26), (0.70, -0.18), (0.61, -0.03)], 0.88, 0.1)
    p.wash([(-0.575, 0.21), (-0.36, 0.215), (-0.10, 0.27), (0.10, 0.36), (-0.24, 0.405), (-0.50, 0.335)], 0.0)
    for i in range(6):
        p.line([(-0.55 + i * 0.035, 0.245 + i * 0.026), (-0.30 + i * 0.03, 0.250 + i * 0.026), (-0.04 + i * 0.005, 0.300 + i * 0.016)], 0.010, 0.70)
    p.wash([(-0.17, 0.27), (-0.02, 0.29), (0.02, 0.42), (-0.05, 0.53), (-0.15, 0.42)], 0.86, 0.1)
    p.line([(-0.13, 0.32), (-0.06, 0.40), (-0.05, 0.48)], 0.011, 0.0)
    p.line([(-0.49, 0.135), (-0.455, 0.115), (-0.42, 0.135)], 0.016, 0.0)  # Asleep, more or less.
    for i in range(13):
        p.dot(-0.36 + i * 0.055, 0.045 + 0.035 * math.sin(i * 1.7) + i * 0.008, 0.007 + 0.004 * (i % 2), 0.0)
    # Somebody small has put up a lamp on its back.
    p.line([(-0.10, -0.06), (-0.10, -0.19)], 0.012, 0.0, "even")
    p.shape(ring(-0.10, -0.205, 0.028, 0.034, 9), 0.0, 0.010)
    water(p, 0.50, -0.42, 0.44, 3, 0.75, 0.050)


def gulls_teapot(p):
    edge_strokes(p)
    p.wash([(-0.58, 0.39), (0, 0.34), (0.58, 0.39), (0.44, 0.52), (0, 0.585), (-0.44, 0.52)], 0.30, 0.2)
    for i in range(5):
        p.line([(-0.46 + i * 0.03, 0.40 + 0.036 * i), (0, 0.385 + 0.040 * i), (0.46 - i * 0.03, 0.40 + 0.036 * i)], 0.007, 0.55)

    def gull(k, bow, up):
        f = lambda u, v: (k * (0.36 + u), v)
        for u in (-0.02, 0.07):
            p.line([f(u, 0.20), f(u - 0.01, 0.405)], 0.016, 0.88, "even")
            p.line([f(u - 0.06, 0.420), f(u, 0.400), f(u + 0.03, 0.415)], 0.014)
        body = [f(-0.10, -0.10 + bow), f(-0.16, 0.05), f(-0.11, 0.19), f(0.05, 0.25), f(0.18, 0.17), f(0.31, 0.02), f(0.19, 0.03), f(0.06, -0.06)]
        p.shape(body, 0.0, 0.014)
        p.wash([f(-0.03, 0.02), f(0.05, -0.035), f(0.17, 0.02), f(0.34, 0.00), f(0.22, 0.12), f(0.06, 0.15)], 0.62, 0.3)
        for i in range(3):
            p.line([f(0.02 + i * 0.04, 0.09 - 0.01 * i), f(0.12 + i * 0.05, 0.085 - 0.015 * i), f(0.22 + i * 0.03, 0.045 - 0.01 * i)], 0.010, 0.0)
        p.wash([f(0.24, 0.045), f(0.40, 0.01), f(0.30, -0.01)], 0.95, 0)
        hx, hy = -0.13 - 0.03 * (up < 0), -0.17 + bow
        p.shape([f(hx + 0.10, hy + 0.01), f(hx + 0.05, hy - 0.085), f(hx - 0.04, hy - 0.085), f(hx - 0.085, hy - 0.01), f(hx - 0.04, hy + 0.085), f(hx + 0.035, hy + 0.11)], 0.0, 0.014)
        p.wash([f(hx + 0.035, hy + 0.035), f(hx + 0.10, hy + 0.05), f(hx + 0.065, hy + 0.15), f(hx - 0.025, hy + 0.12)], 0.0)
        p.wash([f(hx - 0.075, hy - 0.025), f(hx - 0.195, hy + 0.012 + up), f(hx - 0.190, hy + 0.036 + up), f(hx - 0.07, hy + 0.03)], 0.80, 0.1)
        p.dot(*f(hx - 0.015, hy - 0.022), 0.014, 1.0)
        p.line([f(hx - 0.05, hy - 0.062), f(hx + 0.0, hy - 0.068)], 0.010)

    gull(-1, 0.0, 0.0)
    gull(1, -0.05, 0.0)
    teapot(p, 0.0, 0.235, 0.155, 1)
    cup(p, -0.17, 0.475, 0.075, False)
    cup(p, 0.17, 0.480, 0.075, False)
    for k, h in ((-0.02, 0.0), (0.05, 0.06)):
        p.line([(k, 0.02 - h), (k + 0.05, -0.07 - h), (k - 0.03, -0.16 - h), (k + 0.03, -0.26 - h)], 0.020, 0.45)
    p.shape(ring(0.0, -0.43, 0.085, n=14), 0.40, 0.012)
    for i in range(12):
        a = i * math.tau / 12
        p.line([(math.cos(a) * 0.11, -0.43 + math.sin(a) * 0.11), (math.cos(a) * 0.150, -0.43 + math.sin(a) * 0.150)], 0.014, 0.7)
    for x, y, s in ((-0.37, -0.40, 0.17), (0.38, -0.42, 0.15)):
        p.shape([(x - s, y + s * 0.25), (x - s * 0.72, y - s * 0.12), (x - s * 0.25, y - s * 0.10), (x + s * 0.05, y - s * 0.42), (x + s * 0.52, y - s * 0.14), (x + s, y + s * 0.22), (x + s * 0.4, y + s * 0.36), (x - s * 0.4, y + s * 0.36)], 0.13, 0.010, 0.6)


def lighthouse(p):
    edge_rope(p)
    p.wash(ring(0, 0, 0.705, n=30), 0.44, 0.1, fade=(0, -1, 0.8))
    p.wash([(0.06, -0.36), (0.66, -0.56), (0.78, -0.30), (0.74, -0.12)], 0.0, smooth=False)  # Light as far as the edge of the sky.
    p.wash([(0.02, -0.36), (-0.62, -0.44), (-0.70, -0.24), (-0.66, -0.10)], 0.0, smooth=False)
    yy, xx = np.mgrid[0:N, 0:N]
    out = np.hypot(xx / N * 2 - 1, yy / N * 2 - 1) > 0.703
    self_ring = Plate(4)
    edge_rope(self_ring)
    p.ink = np.where(out, self_ring.ink, p.ink)
    for x, y, s in [(-0.33, -0.52, 0.026), (0.23, -0.60, 0.022), (-0.47, 0.06, 0.020), (0.44, 0.06, 0.022), (-0.10, -0.60, 0.018)]:
        star(p, x, y, s, 0.0)
    p.wash([(-0.70, 0.22), (0, 0.19), (0.70, 0.22), (0.58, 0.40), (0.38, 0.59), (0, 0.70), (-0.38, 0.59), (-0.58, 0.40)], 0.18, 0.1)
    p.shape([(-0.44, 0.40), (-0.36, 0.28), (-0.24, 0.25), (-0.15, 0.15), (0.02, 0.12), (0.18, 0.15), (0.26, 0.25), (0.40, 0.30), (0.46, 0.40), (0.20, 0.47), (-0.20, 0.47)], 0.72, 0.014)
    for pts in ([(-0.30, 0.31), (-0.22, 0.36), (-0.24, 0.42)], [(-0.08, 0.24), (-0.02, 0.33), (-0.09, 0.41)], [(0.20, 0.25), (0.17, 0.34), (0.24, 0.42)], [(0.31, 0.32), (0.34, 0.38)]):
        p.line(pts, 0.011, 0.0)
    t = lambda v: 0.075 + 0.055 * v  # Half as wide as the tower is, from its top down.
    p.shape([(-t(0), -0.24), (t(0), -0.24), (t(1), 0.17), (-t(1), 0.17)], 0.0, 0.0, smooth=False)
    for i in range(3):
        a, b = 0.05 + i * 0.34, 0.22 + i * 0.34
        y = lambda v: -0.24 + 0.41 * v
        p.wash([(-t(a), y(a)), (t(a), y(a) + 0.02), (t(b), y(b) + 0.02), (-t(b), y(b))], 0.70, 0.14, smooth=False)
    for s in (-1, 1):
        p.line([(s * t(0), -0.24), (s * t(1), 0.17)], 0.014, 0.9, "even")
    p.wash([(-0.115, -0.265), (0.115, -0.265), (0.10, -0.232), (-0.10, -0.232)], 0.9, 0, smooth=False)
    p.shape([(-0.055, -0.27), (-0.055, -0.40), (0.055, -0.40), (0.055, -0.27)], 0.0, 0.012, smooth=False)
    star(p, 0.0, -0.335, 0.045, 0.75)
    p.wash([(-0.085, -0.40), (0, -0.50), (0.085, -0.40)], 0.88, 0.1, smooth=False)
    p.dot(0, -0.51, 0.014)
    p.wash([(-0.035, 0.17), (-0.035, 0.09), (0, 0.065), (0.035, 0.09), (0.035, 0.17)], 0.92, 0)
    small_crab(p, 0.285, 0.265, 0.058, 0.0)
    boat(p, -0.40, 0.53, 0.085)
    water(p, 0.50, -0.20, 0.48, 3, 0.62, 0.052)


def wave(p):
    edge_net(p)
    p.shape(ring(0.30, -0.36, 0.135, n=16), 0.0, 0.013)
    for i in range(5):
        p.line([(0.20 + 0.01 * i, -0.42 + 0.036 * i), (0.30, -0.425 + 0.036 * i), (0.40 - 0.01 * i, -0.42 + 0.036 * i)], 0.008, 0.45)
    # Up from the left, over, and down.
    p.wash([(-0.70, 0.30), (-0.66, -0.06), (-0.50, -0.34), (-0.24, -0.50), (0.04, -0.49), (0.22, -0.36), (0.27, -0.18), (0.20, -0.06), (0.12, -0.19), (-0.02, -0.25), (-0.15, -0.15), (-0.18, 0.02), (-0.08, 0.20), (0.14, 0.31), (0.42, 0.33), (0.70, 0.20), (0.62, 0.36), (0.36, 0.60), (0, 0.70), (-0.38, 0.59), (-0.60, 0.38)], 0.70, 0.2, fade=(-0.2, -1, 0.35))
    for i in range(6):  # Lines of water, left open.
        k = i / 5.0
        p.line([(-0.62 + 0.36 * k, 0.40 - 0.02 * k), (-0.58 + 0.32 * k, 0.0), (-0.42 + 0.22 * k, -0.26 + 0.05 * k), (-0.16 + 0.07 * k, -0.42 + 0.10 * k), (0.06, -0.41 + 0.10 * k)], 0.017 - 0.006 * k, 0.0)
    for i in range(4):
        p.line([(-0.40 + 0.10 * i, 0.32 + 0.065 * i), (-0.14 + 0.06 * i, 0.38 + 0.055 * i), (0.20 + 0.03 * i, 0.42 + 0.045 * i), (0.52 - 0.07 * i, 0.36 + 0.055 * i)], 0.014, 0.0)
    foam = [(-0.42, -0.42), (-0.28, -0.52), (-0.12, -0.565), (0.04, -0.555), (0.18, -0.48), (0.28, -0.37), (0.335, -0.23), (0.31, -0.08), (0.21, 0.00), (0.13, -0.07), (0.05, -0.14), (-0.05, -0.17)]
    for i, (x, y) in enumerate(foam[:-2]):  # Foam like fingers.
        r = 0.050 + 0.016 * (i % 3)
        p.shape(ring(x, y, r, r * 0.92, 10), 0.0, 0.012)
        p.line(ring(x + r * 0.05, y, r * 0.48, n=8, a0=0.4 + i, a1=4.4 + i), 0.009, 0.65)
    for x, y, r in [(0.36, 0.05, 0.020), (0.27, 0.12, 0.016), (0.42, -0.06, 0.014), (0.17, 0.10, 0.014), (0.45, -0.17, 0.012), (0.33, 0.16, 0.011)]:
        p.shape(ring(x, y, r, n=8), 0.0, 0.008)
    # In the hollow a teacup, and somebody in it who has done this before.
    cup(p, 0.0, 0.20, 0.120, False, 0.0)
    p.wash([(-0.050, 0.135), (-0.055, 0.055), (-0.02, 0.020), (0.020, 0.055), (0.025, 0.135)], 0.85, 0.1)
    p.shape(ring(-0.016, 0.004, 0.036, n=10), 0.0, 0.011)
    p.wash([(-0.080, -0.010), (-0.016, -0.072), (0.048, -0.010), (-0.016, -0.026)], 0.9, 0)
    p.line([(0.01, 0.085), (0.12, 0.10), (0.20, 0.27)], 0.016)
    bird(p, 0.51, -0.42, 0.055)
    bird(p, 0.52, -0.25, 0.040)


def tortoise_town(p):
    edge_steps(p)
    p.shape(ring(-0.41, -0.33, 0.070, n=12), 0.0, 0.011)
    p.wash(ring(-0.41, -0.33, 0.045, n=12), 0.30)
    p.wash([(-0.60, 0.40), (0, 0.36), (0.60, 0.40), (0.40, 0.56), (0, 0.61), (-0.40, 0.56)], 0.24, 0.2)
    for x, d in ((-0.27, 0.60), (0.22, 0.60), (-0.15, 0.46), (0.33, 0.46)):
        p.shape([(x - 0.075, 0.24), (x - 0.085, 0.40), (x - 0.055, 0.455), (x + 0.065, 0.455), (x + 0.085, 0.40), (x + 0.075, 0.24)], d, 0.013)
        for k in (-0.04, 0.0, 0.04):
            p.line([(x + k, 0.425), (x + k, 0.45)], 0.010, 0.0, "even")
    p.wash([(0.44, 0.22), (0.56, 0.27), (0.44, 0.31)], 0.8, 0.1)
    p.shape([(-0.36, 0.24), (-0.46, 0.13), (-0.545, 0.035), (-0.615, 0.05), (-0.655, 0.13), (-0.600, 0.20), (-0.52, 0.23), (-0.43, 0.33), (-0.34, 0.33)], 0.42, 0.014)
    p.dot(-0.590, 0.105, 0.015, 1.0)
    p.line([(-0.645, 0.160), (-0.600, 0.172), (-0.565, 0.155)], 0.010)
    p.shape([(-0.44, 0.27), (-0.41, 0.09), (-0.28, -0.07), (-0.04, -0.15), (0.20, -0.10), (0.38, 0.04), (0.48, 0.25), (0.22, 0.32), (-0.18, 0.32)], 0.66, 0.018, fade=(0, -1, 0.3))
    for cx, cy, r in [(-0.24, 0.12, 0.105), (0.01, 0.09, 0.125), (0.26, 0.13, 0.105)]:
        p.line(ring(cx, cy, r, r * 0.92, 6, 0.2), 0.014, 0.0, "even", closed=True)
        p.line(ring(cx, cy, r * 0.5, r * 0.46, 6, 0.2), 0.010, 0.0, "even", closed=True)
    p.line([(-0.42, 0.245), (0, 0.285), (0.45, 0.235)], 0.014, 0.0, "even")
    # A town that nobody has told.
    house(p, -0.295, -0.045, 0.110, 0.115, 0.55)
    house(p, 0.305, -0.015, 0.120, 0.115, 0.55, chimney=True)
    house(p, -0.165, -0.105, 0.130, 0.170, 0.80, chimney=True)
    house(p, 0.165, -0.090, 0.135, 0.150, 0.72)
    p.shape([(-0.055, -0.13), (-0.055, -0.40), (0.065, -0.40), (0.065, -0.13)], 0.0, 0.012, smooth=False)
    p.wash([(-0.085, -0.39), (0.005, -0.545), (0.095, -0.39)], 0.85, 0.1, smooth=False)
    p.shape(ring(0.005, -0.325, 0.036, n=10), 0.0, 0.010)
    p.line([(0.005, -0.350), (0.005, -0.325), (0.022, -0.315)], 0.008)
    p.wash([(-0.025, -0.13), (-0.025, -0.20), (0.005, -0.225), (0.035, -0.20), (0.035, -0.13)], 0.9, 0)
    p.line([(0.005, -0.54), (0.005, -0.635)], 0.009, 0.9, "even")
    p.wash([(0.008, -0.632), (0.10, -0.606), (0.008, -0.575)], 0.75, 0, smooth=False)
    for x, y in ((-0.125, -0.405), (0.345, -0.225)):
        p.line([(x, y), (x + 0.035, y - 0.055), (x - 0.005, y - 0.105), (x + 0.05, y - 0.165)], 0.024, 0.36, "out")
    for x in (-0.60, -0.02, 0.10, 0.46, 0.53):
        for k in (-0.5, 0, 0.5):
            p.line([(x, 0.50), (x + k * 0.05, 0.445)], 0.012, 0.75, "in")


def octopus_tea(p):
    edge_flowers(p)
    head = [(0.0, -0.56), (0.17, -0.51), (0.255, -0.36), (0.225, -0.19), (0.155, -0.05), (0.13, 0.06), (-0.13, 0.06), (-0.155, -0.05), (-0.225, -0.19), (-0.255, -0.36), (-0.17, -0.51)]
    arms = [  # Each has something to do.
        ([(0.10, 0.03), (0.28, 0.11), (0.42, 0.04), (0.45, -0.11), (0.37, -0.20)], 0.095),
        ([(-0.10, 0.03), (-0.28, 0.12), (-0.43, 0.06), (-0.49, -0.08), (-0.44, -0.20)], 0.095),
        ([(0.11, 0.05), (0.27, 0.23), (0.44, 0.25), (0.545, 0.16)], 0.090),
        ([(-0.11, 0.05), (-0.27, 0.24), (-0.43, 0.29), (-0.54, 0.22)], 0.090),
        ([(0.07, 0.05), (0.15, 0.30), (0.30, 0.42), (0.40, 0.37), (0.36, 0.31)], 0.095),
        ([(-0.07, 0.05), (-0.14, 0.31), (-0.29, 0.44), (-0.40, 0.42), (-0.38, 0.35)], 0.095),
        ([(0.03, 0.06), (0.03, 0.30), (0.10, 0.46), (0.03, 0.56), (-0.04, 0.51)], 0.100),
    ]
    for pts, w in reversed(arms):
        p.line(pts, w + 0.024, 0.92, "in", wobble=0.04)
        p.line(pts, w, 0.0, "in", wobble=0.04)
        p.line(pts, w, 0.50, "in", wobble=0.04)
        c = curve(pts)
        for i in range(1, 12):  # Suckers along one side.
            k = int(len(c) * (0.10 + 0.066 * i))
            if k >= len(c) - 1:
                break
            d = c[min(k + 2, len(c) - 1)] - c[k - 2]
            d = d / np.hypot(*d)
            s = -1 if pts[0][0] < 0 else 1
            r = w * 0.5 * (1.0 - 0.8 * (k / len(c)) ** 1.4)
            q = c[k] + np.array([-d[1], d[0]]) * s * r * 0.45
            p.dot(q[0], q[1], max(r * 0.24, 0.006), 0.0)
    p.shape(head, 0.62, 0.016, fade=(0, -1, 0.5))
    p.wash([(-0.12, 0.0), (0, 0.03), (0.12, 0.0), (0.12, 0.09), (0, 0.13), (-0.12, 0.09)], 0.58, 0.0)
    for x, y, r in [(-0.10, -0.42, 0.030), (0.02, -0.47, 0.022), (0.11, -0.40, 0.026), (0.0, -0.37, 0.016), (-0.16, -0.32, 0.016), (0.17, -0.31, 0.016)]:
        p.wash(ring(x, y, r, r * 0.8, 9), 0.22, 0.05)
    for k in (-1, 1):
        p.shape(ring(k * 0.105, -0.175, 0.058, 0.050, 12), 0.0, 0.013)
        p.line([(k * 0.105 - 0.035, -0.172), (k * 0.105 + 0.035, -0.172)], 0.022, 1.0)
        p.line([(k * 0.105 - 0.055, -0.250), (k * 0.105, -0.268), (k * 0.105 + 0.05, -0.247)], 0.012)
    p.line([(-0.035, -0.065), (0, -0.048), (0.035, -0.065)], 0.012)
    teapot(p, 0.385, -0.305, 0.105, 1, 0.42, 0.42)
    cup(p, 0.565, 0.075, 0.062, False, 0.0)
    p.line([(0.545, -0.275), (0.578, -0.16), (0.565, 0.01)], 0.016, 0.62, "even")
    cup(p, -0.44, -0.265, 0.075, True, 0.0)
    cup(p, -0.545, 0.150, 0.066, False, 0.0)
    p.shape(ring(0.375, 0.275, 0.050, 0.020, 12), 0.0, 0.010)  # A biscuit on a dish.
    p.wash(ring(0.375, 0.262, 0.026, 0.012, 9), 0.6)
    for x, y, r in [(-0.36, -0.47, 0.020), (-0.31, -0.54, 0.013), (0.30, -0.52, 0.016), (-0.24, 0.53, 0.014), (0.24, 0.54, 0.018)]:
        p.shape(ring(x, y, r, n=9), 0.0, 0.009)


def heron(p):
    edge_strokes(p, 60)
    p.wash(ring(0.20, -0.24, 0.275, n=20), 0.24, 0.12)
    p.wash([(-0.58, 0.36), (0, 0.33), (0.58, 0.36), (0.44, 0.52), (0, 0.61), (-0.44, 0.52)], 0.20, 0.15)
    for x, top, lean in [(-0.50, -0.22, 0.05), (-0.42, -0.42, 0.08), (-0.35, -0.10, 0.05), (0.42, -0.12, -0.05), (0.50, 0.00, -0.03), (0.35, 0.05, -0.05)]:
        p.line([(x, 0.43), (x + lean * 0.4, (0.43 + top) * 0.5), (x + lean, top)], 0.013, 0.80, "in")
        p.line([(x + lean * 0.98, top + 0.015), (x + lean * 1.12, top - 0.105)], 0.036, 0.88, "both")
    for x, k, h in [(-0.47, 1, 0.38), (-0.39, -1, 0.34), (0.45, -1, 0.34), (0.38, 1, 0.28), (-0.53, 1, 0.24), (0.53, -1, 0.22)]:
        p.line([(x, 0.44), (x + k * 0.03, 0.44 - h * 0.6), (x + k * 0.13, 0.44 - h), (x + k * 0.20, 0.44 - h * 0.86)], 0.024, 0.52, "in")
    # Legs, one of them put away for later.
    p.line([(0.045, 0.14), (0.040, 0.32), (0.050, 0.485)], 0.019, 0.92, "even")
    p.line([(0.050, 0.485), (-0.02, 0.500)], 0.014)
    p.line([(0.050, 0.485), (0.11, 0.500)], 0.014)
    p.line([(0.09, 0.14), (0.155, 0.235), (0.060, 0.275)], 0.018, 0.92)
    p.shape([(-0.10, -0.02), (-0.045, -0.12), (0.08, -0.13), (0.22, -0.02), (0.36, 0.155), (0.20, 0.145), (0.05, 0.175), (-0.07, 0.11)], 0.0, 0.015)
    p.wash([(-0.03, -0.055), (0.08, -0.105), (0.21, -0.01), (0.375, 0.185), (0.19, 0.13), (0.05, 0.09)], 0.66, 0.25)
    for i in range(4):
        p.line([(0.02 + 0.035 * i, -0.035 + 0.02 * i), (0.12 + 0.035 * i, 0.03 + 0.025 * i), (0.20 + 0.035 * i, 0.10 + 0.018 * i)], 0.011, 0.0)
    neck = [(-0.055, 0.00), (-0.135, -0.09), (-0.10, -0.21), (-0.025, -0.30), (-0.050, -0.41), (-0.115, -0.445)]
    p.line(neck, 0.094, 0.92, "in", wobble=0.0)
    p.line(neck, 0.068, 0.0, "in", wobble=0.0)
    p.wash([(-0.10, 0.02), (-0.09, -0.09), (-0.02, -0.08), (0.02, 0.0)], 0.0)
    for i in range(4):
        p.line([(-0.115 + i * 0.012, -0.12 + i * 0.045), (-0.090 + i * 0.012, -0.08 + i * 0.045)], 0.011, 0.75)
    p.shape([(-0.040, -0.43), (-0.075, -0.485), (-0.140, -0.485), (-0.180, -0.445), (-0.135, -0.410), (-0.075, -0.400)], 0.0, 0.013)
    p.wash([(-0.165, -0.468), (-0.400, -0.405), (-0.165, -0.428)], 0.82, 0.05, smooth=False)
    p.line([(-0.155, -0.465), (-0.075, -0.478), (0.045, -0.420), (0.105, -0.355)], 0.022, 0.95, "in")
    p.dot(-0.128, -0.447, 0.012, 1.0)
    for i, y in enumerate((0.50, 0.535)):
        p.line(ring(0.05, y - 0.015 * i, 0.12 + 0.09 * i, 0.022 + 0.018 * i, 14, a0=0.2, a1=5.9), 0.010, 0.55)
    # The fish knows.
    p.wash([(-0.33, 0.440), (-0.26, 0.415), (-0.18, 0.440), (-0.13, 0.415), (-0.135, 0.475), (-0.18, 0.450), (-0.26, 0.470)], 0.62, 0.1)
    p.dot(-0.297, 0.438, 0.007, 0.0)
    bird(p, -0.20, -0.56, 0.045)


def lemon_branch(p):
    edge_drops(p)
    p.line([(0.54, -0.44), (0.32, -0.36), (0.10, -0.26), (-0.10, -0.24), (-0.32, -0.30), (-0.52, -0.22)], 0.044, 0.88, "in")
    p.line([(0.12, -0.27), (0.18, -0.12), (0.17, 0.0)], 0.022, 0.88, "in")
    p.line([(-0.12, -0.25), (-0.19, -0.12), (-0.20, 0.02)], 0.022, 0.88, "in")
    p.line([(0.33, -0.36), (0.43, -0.24), (0.45, -0.12)], 0.018, 0.88, "in")

    def lemon(x, y, s, turn, d):
        f = lambda u, v: (x + (u * math.cos(turn) - v * math.sin(turn)) * s, y + (u * math.sin(turn) + v * math.cos(turn)) * s)
        p.shape([f(-0.98, 0.0), f(-0.80, -0.30), f(-0.35, -0.62), f(0.25, -0.62), f(0.74, -0.32), f(0.98, -0.12), f(1.14, 0.0), f(0.98, 0.12), f(0.74, 0.32), f(0.25, 0.62), f(-0.35, 0.62), f(-0.80, 0.30)], d, 0.016, fade=(0, 1, 1.2))
        p.line([f(-0.62, 0.30), f(-0.1, 0.50), f(0.46, 0.36)], s * 0.12, 0.42)
        for k in range(12):
            u, v = p.rng.uniform(-0.55, 0.6), p.rng.uniform(-0.38, 0.34)
            p.dot(*f(u, v), 0.0055, 0.55)

    for x, y, a, l, w, d in [(0.44, -0.40, -0.9, 0.17, 0.090, 0.66), (0.24, -0.33, -1.6, 0.20, 0.100, 0.80), (0.02, -0.26, -1.95, 0.22, 0.105, 0.58), (-0.22, -0.28, -1.2, 0.21, 0.100, 0.78),
            (-0.42, -0.27, -2.2, 0.17, 0.090, 0.60), (-0.51, -0.22, 2.2, 0.20, 0.095, 0.78), (0.30, -0.35, 0.95, 0.24, 0.105, 0.50), (-0.02, -0.25, 1.45, 0.25, 0.110, 0.74), (-0.34, -0.29, 1.75, 0.24, 0.105, 0.52),
            (0.45, -0.13, 1.8, 0.21, 0.100, 0.74)]:
        p.leaf(x, y, a, l, w, d)
    lemon(0.185, 0.175, 0.175, 1.45, 0.17)
    lemon(-0.235, 0.215, 0.190, 1.75, 0.17)
    # One has come down, and somebody has cut it.
    p.shape(ring(0.045, 0.475, 0.115, n=16), 0.0, 0.017)
    p.line(ring(0.045, 0.475, 0.092, n=16), 0.007, 0.5, "even", closed=True)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        p.leaf(0.045 + math.cos(a) * 0.018, 0.475 + math.sin(a) * 0.018, a, 0.068, 0.046, 0.38, False)
    for x, y in ((-0.435, 0.02), (0.355, 0.055)):  # Blossom.
        for k in range(5):
            a = k * math.tau / 5 - 0.3
            f = [(x, y), (x + math.cos(a - 0.35) * 0.060, y + math.sin(a - 0.35) * 0.060), (x + math.cos(a) * 0.082, y + math.sin(a) * 0.082), (x + math.cos(a + 0.35) * 0.060, y + math.sin(a + 0.35) * 0.060)]
            p.shape(f, 0.0, 0.009)
        p.dot(x, y, 0.017, 0.75)
    # A bee on its way home.
    x, y = 0.40, 0.33
    for k in (-0.6, 0.3):
        p.shape(ring(x + k * 0.03, y - 0.050, 0.020, 0.036, 9, 0.5 * k), 0.0, 0.008)
    p.shape(ring(x, y, 0.050, 0.033, 12), 0.0, 0.011)
    for k in (-0.018, 0.008, 0.032):
        p.line([(x + k, y - 0.026), (x + k + 0.004, y + 0.026)], 0.013, 0.95, "even")
    for i in range(7):
        a = i / 6.0
        p.dot(x + 0.075 + 0.10 * a, y - 0.03 + 0.09 * math.sin(a * 5.0) - 0.06 * a, 0.0055, 0.6)


def fox_boat(p):
    edge_scales(p)
    p.wash(ring(0, 0, 0.700, n=30), 0.40, 0.1, fade=(0, -1, 1.0))
    p.wash([(-0.69, 0.13), (0, 0.10), (0.69, 0.13), (0.60, 0.36), (0.38, 0.59), (0, 0.70), (-0.38, 0.59), (-0.60, 0.36)], 0.30, 0.1)
    p.wash(ring(0.27, -0.37, 0.155, n=18), 0.0)  # The moon, three days old, holding the rest of itself.
    p.wash(ring(0.215, -0.395, 0.135, n=18), 0.44, 0.0)
    for x, y, s in [(-0.42, -0.36, 0.036), (-0.18, -0.52, 0.026), (0.02, -0.33, 0.020), (-0.56, -0.12, 0.020), (0.54, -0.16, 0.024), (-0.27, -0.20, 0.018), (0.50, -0.42, 0.018)]:
        star(p, x, y, s, 0.0)
    for x, y, l in [(0.20, 0.42, 0.10), (0.26, 0.47, 0.14), (0.20, 0.52, 0.09), (0.25, 0.57, 0.05)]:  # And its light on the water.
        p.line([(x - l, y), (x + l, y + 0.004)], 0.019, 0.0)
    # A curled fox: back, tail round to the nose, one ear up.
    p.shape([(-0.37, 0.20), (-0.36, 0.03), (-0.24, -0.085), (-0.05, -0.105), (0.15, -0.07), (0.28, 0.04), (0.33, 0.20)], 0.56, 0.016, fade=(0, -1, 0.4))
    p.line([(0.09, -0.055), (0.17, 0.02), (0.16, 0.13)], 0.012, 0.0)
    p.shape([(-0.32, 0.18), (-0.355, 0.08), (-0.30, 0.00), (-0.20, -0.015), (-0.09, 0.03), (0.00, 0.115), (0.01, 0.18), (-0.15, 0.22)], 0.60, 0.015)
    p.shape([(-0.285, 0.015), (-0.300, -0.120), (-0.205, -0.030)], 0.70, 0.014, smooth=False)
    p.shape([(-0.165, -0.005), (-0.120, -0.125), (-0.075, 0.035)], 0.70, 0.014, smooth=False)
    p.wash([(-0.155, -0.015), (-0.122, -0.080), (-0.097, 0.015)], 0.0, 0, smooth=False)
    p.wash([(-0.27, 0.13), (-0.16, 0.10), (-0.04, 0.12), (0.005, 0.165), (-0.13, 0.20), (-0.27, 0.20)], 0.0)
    p.line([(-0.195, 0.065), (-0.160, 0.088), (-0.120, 0.075)], 0.015, 1.0)
    p.dot(0.005, 0.145, 0.018, 1.0)
    p.shape([(0.34, 0.20), (0.36, 0.08), (0.28, 0.03), (0.17, 0.075), (0.07, 0.125), (0.02, 0.205), (0.15, 0.225)], 0.62, 0.015)
    p.wash([(0.14, 0.085), (0.065, 0.125), (0.015, 0.205), (0.10, 0.205), (0.12, 0.15)], 0.0)
    p.line([(0.14, 0.085), (0.065, 0.125), (0.015, 0.205)], 0.013)
    # The boat, tied up.
    p.shape([(-0.56, 0.075), (-0.47, 0.185), (0, 0.215), (0.46, 0.185), (0.575, 0.055), (0.52, 0.29), (0.36, 0.40), (0, 0.425), (-0.35, 0.40), (-0.50, 0.29)], 0.80, 0.018)
    for i in range(2):
        p.line([(-0.505 + 0.03 * i, 0.235 + 0.065 * i), (0, 0.275 + 0.065 * i), (0.51 - 0.03 * i, 0.225 + 0.065 * i)], 0.012, 0.0, "even")
    p.line([(-0.545, 0.085), (-0.46, 0.185), (0, 0.217), (0.45, 0.185), (0.565, 0.065)], 0.020, 0.0, "even")
    p.line([(-0.545, 0.085), (-0.46, 0.195), (0, 0.229), (0.45, 0.195), (0.565, 0.065)], 0.010, 0.9, "even")
    p.line([(-0.60, 0.35), (-0.60, -0.02)], 0.040, 0.9, "even")
    p.line([(-0.60, 0.04), (-0.585, 0.09), (-0.55, 0.09)], 0.012, 0.0)
    p.shape([(0.44, 0.03), (0.435, -0.06), (0.485, -0.10), (0.53, -0.06), (0.525, 0.03)], 0.0, 0.013)
    p.line([(0.482, 0.05), (0.482, 0.12)], 0.015, 0.9, "even")
    p.dot(0.483, -0.025, 0.020, 0.45)
    water(p, 0.46, -0.45, 0.02, 3, 0.80, 0.052)


def kettle_volcano(p):
    edge_net(p)
    # Steam, which the gulls take for weather.
    for x, y, r, d in [(-0.13, -0.53, 0.095, 0.08), (0.05, -0.55, 0.125, 0.16), (0.25, -0.50, 0.145, 0.10), (0.42, -0.385, 0.115, 0.18), (0.465, -0.255, 0.070, 0.08)]:
        puff(p, x, y, r, r * 0.80, d, 9, 0.72)
    p.line([(-0.23, -0.12), (-0.24, -0.33), (-0.08, -0.40), (0.09, -0.33), (0.10, -0.13)], 0.054, 0.92, "even", wobble=0.05)
    p.line([(-0.225, -0.15), (-0.232, -0.32), (-0.08, -0.385), (0.082, -0.32), (0.092, -0.15)], 0.018, 0.40, "even")
    p.shape([(0.17, 0.10), (0.29, 0.03), (0.33, -0.09), (0.40, -0.17), (0.485, -0.165), (0.47, -0.10), (0.42, -0.04), (0.38, 0.11), (0.29, 0.22)], 0.62, 0.016)
    p.wash(ring(0.442, -0.168, 0.044, 0.017, 10, 0.05), 1.0, 0)
    hill = [(-0.56, 0.37), (-0.44, 0.24), (-0.36, 0.07), (-0.27, -0.10), (-0.18, -0.185), (-0.07, -0.205), (0.04, -0.185), (0.13, -0.10), (0.23, 0.07), (0.32, 0.23), (0.50, 0.37), (0.20, 0.43), (-0.24, 0.43)]
    p.shape(hill, 0.50, 0.018, fade=(0.3, -1, 0.7))
    p.shape([(-0.19, -0.175), (-0.17, -0.225), (-0.07, -0.252), (0.03, -0.225), (0.05, -0.175), (-0.07, -0.150)], 0.75, 0.014)
    p.shape(ring(-0.07, -0.275, 0.027, n=9), 0.75, 0.012)
    for pts in ([(-0.20, -0.09), (-0.27, 0.05), (-0.33, 0.18)], [(-0.10, -0.10), (-0.14, 0.08), (-0.18, 0.24)], [(0.00, -0.10), (0.03, 0.07), (0.05, 0.22)], [(0.09, -0.06), (0.16, 0.08), (0.22, 0.20)]):
        p.line(pts, 0.017, 0.0, "in")
    p.wash([(-0.52, 0.375), (-0.40, 0.315), (-0.20, 0.335), (0.0, 0.305), (0.22, 0.335), (0.44, 0.33), (0.50, 0.375), (0.20, 0.435), (-0.24, 0.435)], 0.86, 0.1)
    for x, y, s in [(-0.37, 0.33, 0.17), (-0.29, 0.34, 0.12), (0.34, 0.345, 0.14)]:  # Palms.
        p.line([(x, y), (x + s * 0.12, y - s * 0.5), (x + s * 0.06, y - s)], s * 0.11, 0.92, "in")
        for a in (-2.75, -2.2, -1.5, -0.85, -0.3):
            ex, ey = x + s * 0.06 + math.cos(a) * s * 0.52, y - s + math.sin(a) * s * 0.26
            p.line([(x + s * 0.06, y - s), ((x + s * 0.06 + ex) / 2, (y - s + ey) / 2 - s * 0.10), (ex, ey + s * 0.16)], s * 0.12, 0.92, "in")
    house(p, 0.02, 0.385, 0.085, 0.065, 0.9)
    house(p, 0.13, 0.392, 0.075, 0.055, 0.9)
    water(p, 0.475, -0.48, 0.46, 3, 0.62, 0.050)
    boat(p, -0.46, -0.03, 0.0001, False)
    for x, y, s in ((-0.44, -0.27, 0.060), (-0.53, -0.14, 0.042), (-0.35, -0.42, 0.042)):
        bird(p, x, y, s)


def own_crab(p):
    edge_flowers(p)
    p.wash([(-0.70, 0.33), (0, 0.30), (0.70, 0.33), (0.58, 0.44), (0.38, 0.59), (0, 0.70), (-0.38, 0.59), (-0.58, 0.44)], 0.30, 0.15)
    p.shape(ring(-0.42, -0.36, 0.085, n=14), 0.0, 0.012)
    # Legs that go down into the sea.
    for a, b, c, w, d in [((0.10, 0.20), (0.22, 0.26), (0.20, 0.50), 0.070, 0.50), ((-0.10, 0.22), (-0.03, 0.32), (-0.08, 0.53), 0.070, 0.50), ((-0.20, 0.20), (-0.20, 0.36), (-0.28, 0.54), 0.080, 0.64), ((0.20, 0.18), (0.36, 0.27), (0.36, 0.51), 0.080, 0.64)]:
        p.line([a, b, c], w + 0.022, 0.92, "in", wobble=0.05)
        p.line([a, b, c], w, 0.0, "in", wobble=0.05)
        p.line([a, b, c], w, d, "in", wobble=0.05)
    # Its shell: a turning, with ribs.
    p.shape([(-0.10, 0.22), (0.06, 0.27), (0.28, 0.25), (0.46, 0.14), (0.53, -0.02), (0.47, -0.13), (0.34, -0.17), (0.0, -0.16), (-0.18, -0.13), (-0.25, -0.02), (-0.20, 0.12)], 0.42, 0.018, fade=(0, -1, 0.5))
    p.line([(0.50, -0.05), (0.49, 0.08), (0.38, 0.16), (0.25, 0.13), (0.23, 0.02), (0.32, -0.04), (0.39, 0.02), (0.34, 0.07)], 0.018, 0.88)
    for i in range(6):
        x = -0.17 + 0.065 * i
        p.line([(x, -0.10), (x - 0.015 + 0.01 * i, 0.05), (x + 0.05 + 0.005 * i, 0.20)], 0.012, 0.75)
    # The garden on top.
    p.wash([(-0.27, -0.10), (-0.24, -0.165), (0.0, -0.195), (0.30, -0.20), (0.48, -0.155), (0.50, -0.10), (0.36, -0.125), (0.26, -0.10), (0.14, -0.135), (0.02, -0.10), (-0.10, -0.135)], 0.80, 0.1)
    p.wash([(0.05, -0.185), (0.07, -0.385), (0.29, -0.385), (0.33, -0.19)], 0.0, 0, smooth=False)
    p.wash([(0.015, -0.355), (0.10, -0.455), (0.27, -0.455), (0.345, -0.345), (0.18, -0.372)], 0.74, 0.15)
    for x in (0.10, 0.17, 0.24):
        p.line([(x + 0.01, -0.448), (x - 0.01, -0.368)], 0.013, 0.0, "even")
    p.line([(0.045, -0.36), (0.045, -0.185)], 0.014, 0.9, "even")
    p.line([(0.318, -0.35), (0.318, -0.185)], 0.014, 0.9, "even")
    # You, with a cup of something.
    p.wash([(0.115, -0.185), (0.125, -0.265), (0.165, -0.285), (0.205, -0.262), (0.215, -0.185)], 0.62, 0.2)
    p.shape(ring(0.165, -0.312, 0.030, n=10), 0.0, 0.011)
    p.wash([(0.115, -0.322), (0.165, -0.372), (0.215, -0.322), (0.165, -0.336)], 0.9, 0)
    # A tree, washing, and a lamp.
    p.line([(-0.10, -0.17), (-0.115, -0.30), (-0.09, -0.40)], 0.026, 0.9, "in")
    for x, y, r, d in ((-0.19, -0.42, 0.090, 0.40), (-0.02, -0.42, 0.090, 0.54), (-0.10, -0.51, 0.095, 0.32)):
        puff(p, x, y, r, r * 0.85, d, 8, 0.85, 0.011, False)
    p.line([(0.46, -0.16), (0.465, -0.36)], 0.014, 0.9, "even")
    p.shape(ring(0.465, -0.385, 0.028, 0.034, 10), 0.0, 0.011)
    p.dot(0.465, -0.383, 0.010, 0.5)
    # Its face. It is pleased, on the whole.
    p.shape([(-0.14, 0.02), (-0.30, -0.02), (-0.42, 0.05), (-0.45, 0.16), (-0.36, 0.24), (-0.18, 0.24)], 0.58, 0.017)
    for x0, x, y in ((-0.30, -0.335, -0.155), (-0.39, -0.475, -0.120)):
        p.line([(x0, 0.0), (x, y + 0.03)], 0.026, 0.9, "even")
        p.shape(ring(x, y, 0.046, n=12), 0.0, 0.014)
        p.dot(x - 0.012, y + 0.004, 0.020, 1.0)
    p.line([(-0.405, 0.135), (-0.355, 0.165), (-0.300, 0.145)], 0.013, 0.0)
    p.line([(-0.44, 0.04), (-0.53, -0.02), (-0.585, 0.02)], 0.009)
    # Claws, the near one folded.
    p.line([(-0.20, 0.22), (-0.30, 0.34), (-0.43, 0.33)], 0.066, 0.92, "even", wobble=0.05)
    p.line([(-0.20, 0.22), (-0.30, 0.34), (-0.43, 0.33)], 0.042, 0.55, "even", wobble=0.05)
    p.shape([(-0.38, 0.33), (-0.43, 0.24), (-0.55, 0.21), (-0.62, 0.27), (-0.525, 0.295), (-0.615, 0.345), (-0.55, 0.40), (-0.43, 0.40)], 0.64, 0.016)
    water(p, 0.49, -0.44, 0.50, 3, 0.70, 0.050)
    for x in (-0.26, -0.06, 0.20, 0.36):
        p.line(ring(x, 0.475, 0.065, 0.018, 10, a0=0.1, a1=3.0), 0.010, 0.0)


ALL = [crab_tree, whale_moon, gulls_teapot, lighthouse, wave, tortoise_town, octopus_tea, heron, lemon_branch, fox_boat, kettle_volcano, own_crab]


def colours(ink):
    ink = np.clip(ink, 0, 1.05)
    at = [k for k, _ in INKS]
    out = np.stack([np.interp(ink, at, [c[i] for _, c in INKS]) for i in range(3)], -1)
    return out * (1 + (CLOUDS[..., None] - 0.5) * 0.030)


def board():
    """The top of the mending table: three planks, and the place turned in it."""
    n = 1024
    x0, z0, wide, deep = -0.45, -0.372, 0.90, 0.832  # MendingModels.SPREAD
    yy, xx = np.mgrid[0:n, 0:n].astype("f4")
    x, z = x0 + (xx + 0.5) / n * wide, z0 + (yy + 0.5) / n * deep
    big = lambda a: np.asarray(Image.fromarray(a).resize((n, n), Image.BICUBIC), dtype="f4")
    soft, fine = big(CLOUDS), big(noise(9, 26))
    out = np.zeros((n, n, 3), dtype="f4")
    tints = [(190, 141, 93), (204, 156, 106), (182, 132, 86)]
    knots = [(-0.335, 0.255, 0.030), (0.045, -0.265, 0.022), (0.345, 0.075, 0.026)]
    for i in range(3):
        at = (x > -0.154 + (i - 1) * 0.308) & (x <= 0.154 + (i - 1) * 0.308)
        kx, kz, kr = knots[i]
        near = np.exp(-(((x - kx) / (kr * 1.7)) ** 2 + ((z - kz) / (kr * 3.2)) ** 2))
        across = x + 0.010 * np.sin(z * (6.0 + i) + i * 2.0) + 0.012 * (soft - 0.5) + np.tanh((x - kx) / (kr * 0.45)) * near * kr * 0.9
        line = np.sin((across + i * 0.31) * (190 + 22 * i) + 2.4 * np.sin(across * 31 + i))
        grain = np.clip(line - 0.45, 0, 1) / 0.55  # Dark lines with broad pale wood between.
        tone = 1.0 + 0.10 * (soft - 0.5) + 0.05 * (fine - 0.5) - 0.12 * grain - 0.045 * np.sin(across * 62 + i * 2)
        eye = np.hypot(x - kx, (z - kz) * 0.62) / kr
        tone = np.where(eye < 0.62, 0.66 + 0.10 * np.sin(eye * 21), tone)
        edge = np.minimum(np.abs(x - (-0.154 + (i - 1) * 0.308)), np.abs(x - (0.154 + (i - 1) * 0.308)))
        tone = tone * (0.80 + 0.20 * np.clip(edge / 0.007, 0, 1)) + 0.10 * np.exp(-(((edge - 0.0075) / 0.0022) ** 2))
        tone = np.where(edge < 0.0016, 0.34, tone)
        out += np.where(at, tone, 0)[..., None] * np.array(tints[i], dtype="f4")
    r = np.hypot(x, z - 0.085)
    turned = 1.0 + 0.055 * np.sin(r * 620 + 1.5 * soft) + 0.10 * (soft - 0.5) - 0.10 * np.clip((r - 0.150) / 0.036, 0, 1) ** 2
    out = np.where((r < 0.190)[..., None], turned[..., None] * np.array((128, 88, 60), dtype="f4"), out)
    Image.fromarray(np.clip(out, 0, 255).astype("u1")).save(OUT / "board.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    want = sys.argv[1:]
    if not want or "board" in want:
        board()
    for i, paint in enumerate(ALL):
        if want and paint.__name__ not in want:
            continue
        p = Plate(40 + i)
        paint(p)
        im = Image.fromarray(np.clip(colours(p.ink), 0, 255).astype("u1")).resize((SIZE, SIZE), Image.LANCZOS)
        im.save(OUT / f"{paint.__name__}.png")
        print(paint.__name__, flush=True)
    if os.environ.get("SHEET"):
        n = 420
        page = Image.new("RGB", (n * 4, n * 3), (120, 96, 74))
        disc = Image.new("L", (n * 3, n * 3), 0)
        ImageDraw.Draw(disc).ellipse((12, 12, n * 3 - 12, n * 3 - 12), fill=255)
        disc = disc.resize((n, n), Image.LANCZOS)
        for i, paint in enumerate(ALL):
            f = OUT / f"{paint.__name__}.png"
            if f.exists():
                page.paste(Image.open(f).resize((n, n), Image.LANCZOS), (i % 4 * n, i // 4 * n), disc)
        page.save(os.environ["SHEET"])


if __name__ == "__main__":
    main()
