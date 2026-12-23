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

# Strokes, as if trailed by hand: thick in the middle, tapering to both ends, a little bent.
b = np.zeros((n, n)); put = []
def stroke(cx, cy, half, wide, bend, turn, high):
    global b
    dx = (x - cx + n / 2) % n - n / 2; dy = (y - cy + n / 2) % n - n / 2
    u = (dx * np.cos(turn) + dy * np.sin(turn)) / half; v = -dx * np.sin(turn) + dy * np.cos(turn)
    v = v - bend * half / 30 * (u * u - .4) - bend * half / 90 * np.sin(u * 4 + cx)
    w = wide * np.clip(1 - np.abs(u + .12) ** 2.2 / 1.25, 0, 1) ** .9
    b = np.maximum(b, high * np.clip(1 - np.abs(v) / np.maximum(w, 1e-3), 0, 1) * (np.abs(u) < 1.2))
tries = 0
while len(put) < 62 and tries < 6000:
    tries += 1
    cx, cy = r.random(2) * n; half = r.uniform(13, 44) * r.choice([1, 1, .6])
    if any(np.hypot(((cx - a + n / 2) % n - n / 2) / 1.7, (cy - c + n / 2) % n - n / 2) < 17 + .3 * half for a, c in put): continue
    put.append((cx, cy)); turn = r.normal(0, .13); high = r.uniform(.45, 1)
    stroke(cx, cy, half, 3.6 + half * .075, r.uniform(-5, 8), turn, high)
    if r.random() < .4:  # A short second one behind it.
        side = r.choice([-1, 1]); stroke(cx + side * half * .55, cy + r.uniform(9, 13), half * .45, 3.6, r.uniform(-1, 4), turn, high * .8); put.append((cx + side * half * .5, cy + 11))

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
