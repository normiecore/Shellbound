"""Makes the picture that moves over the sea and the pools. Run from the top of the repository.
Red and green: slope of a small, choppy sea, whose crests run across the picture.
Blue: crest strokes, each one highest along its middle, so a higher threshold makes it shorter and thinner and it stays crisp.
Alpha: a net of light, bright on the lines between its cells."""
import numpy as np
from PIL import Image
n = 512; r = np.random.default_rng(8)
y, x = np.mgrid[0:n, 0:n].astype(float)

# The sea: waves of every length that fit the picture, most of them running down it.
f = np.fft.fftfreq(n) * n; kx, ky = np.meshgrid(f, f); k = np.hypot(kx, ky); k[0, 0] = 1
slant = np.abs(ky) / k
want = np.exp(-(np.log(k / 11) / 0.75) ** 2) * (0.12 + slant ** 3) * (k < 90) / k ** .35
h = np.real(np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * want)); h /= h.std()
h = np.exp(h * .45); h /= h.std()  # Round hollows and sharp crests.
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)); s = 1 / (3.4 * gy.std())

# Strokes, as if trailed by hand: thick in the middle, tapering to both ends, bent like a swell coming round a point.
b = np.zeros((n, n))
def stroke(cx, cy, half, wide, bend, phase, turn, high):
    global b
    dx = (x - cx + n / 2) % n - n / 2; dy = (y - cy + n / 2) % n - n / 2
    u = (dx * np.cos(turn) + dy * np.sin(turn)) / half; v = -dx * np.sin(turn) + dy * np.cos(turn)
    v = v - bend * np.sin(u * 2.6 + phase) - bend * .3 * np.sin(u * 6.1 + phase * 3)
    w = wide * np.clip(1 - np.abs(u + .15) ** 1.8 / 1.32, 0, 1) * (1 + .25 * np.sin(u * 5 + phase * 5))
    b = np.maximum(b, high * np.clip(1 - np.abs(v) / np.maximum(w, 1e-3), 0, 1) * (np.abs(u) < 1.2))
# They lie in loose groups: a long one, and one to three shorter ones trailing off to either side, with much the same bend.
for cx, cy, count in [(90, 60, 3), (345, 105, 2), (200, 200, 4), (455, 250, 2), (70, 330, 2), (320, 385, 3), (170, 460, 2), (470, 470, 1)]:
    phase = r.uniform(0, 6); turn = r.normal(0, .10); long = r.uniform(58, 92); at = [0, 0]
    for i in range(count):
        near = [1, .62, .5, .3][i]; side = 1 if i % 2 else -1; gap = r.uniform(9, 22)
        out = 0 if i == 0 else side * (gap + 10 * (i > 2)); along = 0 if i == 0 else -side * long * r.uniform(.5, 1.0)
        stroke(cx + along, cy + out, long * near, 2.2 + 1.4 * near, r.uniform(8, 14) * near ** .5, phase + r.normal(0, .35), turn + r.normal(0, .04), r.uniform(.75, 1) * near ** .5)

# The net: how nearly a point is as far from two of its neighbours, with the straight lines bent.
m = 21; c = n / m; P = (np.stack(np.meshgrid(np.arange(m), np.arange(m), indexing='ij'), -1) + .12 + .76 * r.random((m, m, 2))) * c
t = 2 * np.pi / n
def bend(p): return 5 * np.sin(p * t * 5 + 1) + 3 * np.sin(p * t * 11 + 2)
yy = (y + bend(x)) % n; xx = (x + bend(y)) % n; cy, cx = (yy / c).astype(int), (xx / c).astype(int); d = []
for dy in range(-2, 3):
    for dx in range(-2, 3):
        q = P[(cy + dy) % m, (cx + dx) % m]; d.append(np.hypot((yy - q[..., 0] + n / 2) % n - n / 2, (xx - q[..., 1] + n / 2) % n - n / 2))
d = np.sort(np.stack(d), 0); a = 1 - np.clip((d[1] - d[0]) / (c * .75), 0, 1)
a = a ** 1.6

e = lambda q: np.clip(q * 127 + 128, 0, 255)
Image.fromarray(np.stack([e(gx * s), e(gy * s), b * 255, a * 255], -1).astype('u1')).save('game/look/tex/waves.png')
