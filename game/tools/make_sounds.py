"""Makes every sound in the game from noise and sine waves. Run: python3 tools/make_sounds.py (needs numpy)."""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "files")
rng = np.random.default_rng(4)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds, low, high, tilt=0.0):
    """Noise between two frequencies, which joins up with itself end to end."""
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    size = np.where(f > 0, 1.0 / np.maximum(f, 20.0) ** tilt, 0.0)
    size *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    x = np.fft.irfft(size * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / np.abs(x).max()


def fade(x, a=0.004, b=0.02):
    k = np.ones(len(x))
    i, o = int(a * RATE), int(b * RATE)
    k[:i] = np.linspace(0, 1, i)
    k[-o:] = np.linspace(1, 0, o)
    return x * k


def gone(seconds, half):
    return 0.5 ** (t(seconds) / half)


def bend(seconds, f0, f1, curve=1.0):
    k = (t(seconds) / seconds) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** k) / RATE)


def cyc(seconds, times, phase=0.0):
    return 0.5 - 0.5 * np.cos(2 * np.pi * (t(seconds) / seconds * times + phase))


def mix(*parts, seconds):
    out = np.zeros(int(seconds * RATE))
    for at, x in parts:
        i = int(at * RATE)
        x = x[: len(out) - i]
        out[i : i + len(x)] += x
    return out


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


os.makedirs(OUT, exist_ok=True)

# --- Loops ---
S = 16.0
save("sea", noise(S, 60, 380, 0.6) * (0.35 + 0.65 * cyc(S, 2) ** 1.5) + 0.40 * noise(S, 500, 2600, 0.5) * cyc(S, 2, 0.88) ** 3 + 0.25 * noise(S, 300, 1500, 0.4) * cyc(S, 3, 0.3) ** 4, 0.55)
S = 12.0
river = noise(S, 250, 1400, 0.5) * (0.7 + 0.3 * cyc(S, 5))
for _ in range(90):
    f = rng.uniform(420, 1300)
    drop = bend(0.07, f, f * 1.5) * gone(0.07, 0.018)
    at = rng.uniform(0, S - 0.1)
    river += mix((at, fade(drop) * rng.uniform(0.1, 0.35)), seconds=S)
save("river", river, 0.42)
night = np.zeros(int(S * RATE))
for f, pulses, chirps, loud in [(3900, 26, 10, 0.5), (4350, 31, 7, 0.35), (3350, 22, 12, 0.3)]:
    x = np.sin(2 * np.pi * f * t(S)) * cyc(S, pulses * 12) ** 2
    night += loud * x * np.clip(cyc(S, chirps, rng.random()) * 2.2 - 0.9, 0, 1)
save("night", night + 0.12 * noise(S, 100, 500, 0.5), 0.16)
S = 9.0
steps = noise(S, 60, 260, 0.6) * 0.25 * cyc(S, 3)
for i in range(9):
    thud = bend(0.5, 78, 38) * gone(0.5, 0.09) + 0.35 * noise(0.5, 200, 1500, 0.6) * gone(0.5, 0.07)
    steps += mix((i * 1.0 + 0.04 * (i % 3), fade(thud, 0.01) * (0.6 + 0.25 * (i % 2))), seconds=S)
save("walking", steps, 0.5)

# --- One-offs ---
def tone(f, seconds=1.0, half=0.16, parts=((1, 1.0), (2, 0.22), (3, 0.08), (4.02, 0.04))):
    return fade(sum(v * np.sin(2 * np.pi * f * n * t(seconds)) * gone(seconds, half / n**0.6) for n, v in parts), 0.006, 0.05)


save("tap", tone(620, 0.12, 0.018) + 0.2 * noise(0.12, 900, 3000) * gone(0.12, 0.008), 0.22)
save("step", noise(0.14, 300, 1700, 0.4) * gone(0.14, 0.022), 0.12)
save("page", fade(noise(0.7, 700, 4200, 0.4) * np.sin(np.pi * t(0.7) / 0.7) ** 2 * (0.6 + 0.4 * cyc(0.7, 3)), 0.02, 0.1), 0.22)
drops = np.zeros(int(1.3 * RATE))
for _ in range(34):
    f = rng.uniform(700, 1900)
    drops += mix((rng.uniform(0, 1.1), fade(bend(0.09, f, f * 1.45) * gone(0.09, 0.02)) * rng.uniform(0.2, 1)), seconds=1.3)
save("water", drops + 0.5 * noise(1.3, 1200, 4200, 0.3) * np.sin(np.pi * t(1.3) / 1.3), 0.26)
save("grow", mix((0, tone(523.3)), (0.09, tone(659.3)), (0.18, tone(784)), (0.30, 0.8 * tone(1046.5, 1.2, 0.25)), seconds=1.6), 0.26)
save("pick", mix((0, tone(784, 0.5, 0.09)), (0.07, tone(1046.5, 0.6, 0.12)), seconds=0.7), 0.24)
save("plant", noise(0.35, 120, 900, 0.7) * gone(0.35, 0.05) + mix((0.05, 0.35 * tone(392, 0.3, 0.07)), seconds=0.35), 0.34)
wood = (np.sin(2 * np.pi * 210 * t(0.3)) + 0.6 * np.sin(2 * np.pi * 523 * t(0.3)) + 0.3 * noise(0.3, 300, 2500)) * gone(0.3, 0.03)
save("place", fade(wood, 0.002), 0.4)
save("make", mix((0, fade(wood, 0.002)), (0.16, 0.8 * fade(wood, 0.002)), (0.34, 0.5 * tone(587.3, 0.7)), (0.42, 0.5 * tone(880, 0.8)), seconds=1.2), 0.32)
purr = bend(0.9, 96, 74) * (0.45 + 0.55 * cyc(0.9, 21)) + 0.4 * bend(0.9, 192, 150) * cyc(0.9, 21, 0.2)
save("crab", fade(purr * np.sin(np.pi * t(0.9) / 0.9) ** 0.7 + 0.12 * noise(0.9, 400, 1600) * cyc(0.9, 21), 0.05, 0.1), 0.42)
save("rumble", fade(noise(2.6, 28, 120, 0.5) * np.sin(np.pi * t(2.6) / 2.6) ** 1.2 + 0.4 * bend(2.6, 44, 34) * np.sin(np.pi * t(2.6) / 2.6), 0.1, 0.3), 0.6)
save("chirp", mix((0, bend(0.09, 2300, 3100) * gone(0.09, 0.04)), (0.13, bend(0.07, 2600, 3300) * gone(0.07, 0.03)), (0.24, 0.8 * bend(0.12, 2900, 2300) * gone(0.12, 0.05)), seconds=0.42), 0.14)
save("dig", mix(*[(i * 0.42, noise(0.3, 250, 2200, 0.6) * np.sin(np.pi * t(0.3) / 0.3) ** 1.5) for i in range(4)], seconds=1.7), 0.3)
save("arrive", mix((0, tone(392, 1.6, 0.4)), (0.18, tone(587.3, 1.6, 0.4)), (0.36, tone(784, 1.8, 0.5)), seconds=2.3), 0.28)
W = 7.0
call = np.zeros(int(W * RATE))
for f0, f1, at, n in [(150, 232, 0.0, 3.0), (232, 120, 2.6, 2.6), (300, 196, 4.4, 2.2)]:
    env = np.sin(np.pi * t(n) / n) ** 1.4
    voice = sum(v * np.sin(2 * np.pi * np.cumsum(k * f0 * (f1 / f0) ** (t(n) / n) * (1 + 0.006 * np.sin(2 * np.pi * 4.6 * t(n)))) / RATE) for k, v in [(1, 1), (2, 0.35), (3, 0.12)])
    call += mix((at, voice * env), seconds=W)
for d, v in [(0.31, 0.45), (0.67, 0.3), (1.13, 0.2)]:
    k = int(d * RATE)
    call[k:] += v * call[:-k]
save("whale", fade(call, 0.05, 0.8), 0.5)

# --- One note each, played at other pitches by the game ---
# A soft plucked string: a burst of noise going round a short delay.
f = 261.63
n = int(2.8 * RATE)
delay = int(round(RATE / f))
line = noise(delay / RATE, 100, 2600, 0.7)
string = np.empty(n)
for i in range(n):
    string[i] = line[i % delay]
    line[i % delay] = 0.996 * (0.5 * line[i % delay] + 0.5 * line[(i + 1) % delay])
save("note", fade(string * 0.7 + 0.5 * tone(f, 2.8, 0.5)[:n] * np.abs(string).max(), 0.004, 0.4), 0.4)
P = 6.0
env = np.minimum(t(P) / 1.6, 1) * np.minimum((P - t(P)) / 2.8, 1)
save("pad", env**1.5 * sum(v * np.sin(2 * np.pi * f * k * t(P) + 1.2 * np.sin(2 * np.pi * r * t(P))) for k, v, r in [(0.5, 0.6, 0.13), (1, 1, 0.21), (1.003, 0.7, 0.17), (2, 0.16, 0.3), (3, 0.05, 0.4)]), 0.22)

# --- Hands at work ---
rng = np.random.default_rng(21)  # So that adding here changes none of the sounds above.
save("knock", fade(0.8 * bend(0.16, 520, 350) * gone(0.16, 0.022) + 0.5 * bend(0.16, 1240, 1100) * gone(0.16, 0.010) + 0.35 * noise(0.16, 700, 4200, 0.4) * gone(0.16, 0.006), 0.001, 0.03), 0.5)
save("clay", fade(noise(0.2, 90, 900, 0.7) * gone(0.2, 0.035) + 0.5 * bend(0.2, 190, 110) * gone(0.2, 0.03), 0.004, 0.04), 0.42)
save("scoop", fade(noise(0.26, 300, 2600, 0.5) * np.sin(np.pi * t(0.26) / 0.26) ** 1.3 * (0.6 + 0.4 * noise(0.26, 20, 90)), 0.01, 0.05), 0.34)
save("rope", fade(noise(0.5, 500, 3000, 0.3) * (0.25 + 0.75 * cyc(0.5, 7) ** 3) * np.sin(np.pi * t(0.5) / 0.5) ** 0.7, 0.02, 0.1), 0.22)
save("cloth", mix((0, noise(0.42, 250, 2400, 0.5) * np.sin(np.pi * t(0.42) / 0.42) ** 2), (0.30, 0.8 * noise(0.14, 400, 3600, 0.4) * gone(0.14, 0.025)), seconds=0.5), 0.34)
