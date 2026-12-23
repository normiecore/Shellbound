"""The band: tuned porcelain cups, a thumb piano, a clay pot, glasses rubbed on the rim and a clay whistle. All of it is worked out here, nothing is recorded.

Each instrument gives one note at a time: note(midi, how hard 0 to 1) -> stereo array that begins exactly at its attack. The whistle plays whole lines.
"""
import numpy as np
import kit as k


class Cup:
    """A porcelain cup touched with a wooden spoon. The rim rings in two close pitches because of the handle."""
    def __init__(self, fall=1.0, wood=0.09):
        self.fall, self.wood = fall, wood

    def note(self, m, v):
        f = float(k.hz(m)); d = self.fall * (1.9 * (523 / f) ** 0.55 + 0.25); b = 0.35 + 0.65 * v
        parts = [(f, 1.0, d), (f * 1.0034, 0.42, d * 0.85), (f * 2.0, 0.05, d * 0.5), (f * 2.71, 0.15 * b, d * 0.34), (f * 2.728, 0.08 * b, d * 0.3), (f * 5.12, 0.045 * b * b, d * 0.14)]
        return k.stereo(k.ring(parts, min(4.0, d * 1.2 + 0.1), seed=int(m) + 3, contact=self.wood * (0.3 + 0.7 * v), contact_hz=1500, contact_ms=2.2))


class Tine:
    """A thumb piano: a steel tongue on a wooden box, played softly."""
    def __init__(self, fall=1.0):
        self.fall = fall

    def note(self, m, v):
        f = float(k.hz(m)); d = self.fall * (2.3 * (262 / f) ** 0.5)
        parts = [(f, 1.0, d), (f * 2.0, 0.12, d * 0.7), (f * 3.0, 0.05, d * 0.5), (f * 5.4, 0.15 * v, 0.16), (f * 6.3, 0.09 * v, 0.10)]
        x = k.ring(parts, min(3.6, d * 1.1 + 0.1), seed=int(m), contact=0.15 * (0.4 + 0.6 * v), contact_hz=900, contact_ms=5)
        body = k.ring([(118, 0.16, 0.13), (236, 0.10, 0.10), (410, 0.05, 0.07)], 0.3, seed=2)
        x[:len(body)] += body[:len(x)] * (0.4 + 0.6 * v)
        return k.stereo(x)


class Pot:
    """A clay pot played with the palm: a low, round, slightly falling note with enough above 300 Hz for a phone."""
    def note(self, m, v):
        f = float(k.hz(m)); n = k.secs(1.6); t = np.arange(n) / k.SR
        ph = 2 * np.pi * np.cumsum(f * (1 + 0.035 * np.exp(-t / 0.05))) / k.SR
        y = np.sin(ph) * np.exp(-t / 0.36) + 0.38 * np.sin(2 * ph + 0.3) * np.exp(-t / 0.24) + 0.20 * np.sin(3 * ph) * np.exp(-t / 0.15) + 0.09 * np.sin(4.02 * ph) * np.exp(-t / 0.09)
        y *= 1 - np.exp(-t / 0.005)
        h = k.filt(np.random.default_rng(int(m)).standard_normal(n), "band", (250, 1400)) * np.exp(-t / 0.018)
        return k.stereo(k.fade(y + 0.08 * h, 0.001, 0.1))


class Glass:
    """Wet fingers on the rims of three glasses: slow to start, slow to go."""
    def __init__(self, rise=1.3, hold=2.6, fallaway=3.0, bright=0.08):
        self.rise, self.hold, self.fallaway, self.bright = rise, hold, fallaway, bright

    def note(self, m, v):
        f = float(k.hz(m)); held = self.rise + self.hold; n = k.secs(held + self.fallaway); t = np.arange(n) / k.SR; r = np.random.default_rng(int(m) * 7 + 1)
        e = np.minimum(1, t / self.rise); e = e * e * (3 - 2 * e) * np.where(t > held, np.exp(-3.4 * (t - held) / self.fallaway), 1)
        out = np.zeros((n, 2))
        for i, c in enumerate([-2.6, 0.3, 2.4]):
            w = 1 + 0.0006 * np.sin(2 * np.pi * r.uniform(0.2, 0.5) * t + r.uniform(0, 6))
            ph = 2 * np.pi * np.cumsum(f * 2 ** (c / 1200) * w) / k.SR + r.uniform(0, 6)
            a = 1 + 0.18 * np.sin(2 * np.pi * r.uniform(0.15, 0.6) * t + r.uniform(0, 6))
            out += k.pan((np.sin(ph) + self.bright * np.sin(2 * ph + 1) + self.bright * 0.35 * np.sin(3 * ph)) * a, [-0.6, 0.0, 0.6][i])
        h = k.filt(r.standard_normal(n), "band", (f * 0.97, f * 1.03), 1)
        return k.fade((out + k.stereo(h / (h.std() + 1e-9) * 0.02)) * e[:, None] / 3, 0.02, 0.3)


class Whistle:
    """A clay whistle such as an ocarina, played as a line: notes slide into each other and breath runs through."""
    def __init__(self, air=0.045, harm=(1.0, 0.085, 0.035, 0.010), vib=(5.1, 9.0), attack=0.05, slide=0.045):
        self.air, self.harm, self.vib, self.attack, self.slide = air, harm, vib, attack, slide

    def line(self, notes, seed=5):
        """notes: [(start s, seconds, midi, how hard)] in order. Returns (array, start of the array in seconds)."""
        t0 = notes[0][0] - 0.05; end = max(a + d for a, d, _, _ in notes) + 0.5
        n = k.secs(end - t0); t = np.arange(n) / k.SR + t0; r = np.random.default_rng(seed)
        pitch = np.full(n, float(notes[0][2])); amp = np.zeros(n); vibr = np.zeros(n); chiff = np.zeros(n); prev = None
        for (a, d, m, v) in notes:
            i, j = k.secs(a - t0), min(n, k.secs(a + d - t0)); joined = prev is not None and a - prev < 0.03
            s = self.slide if joined else 0.03; frm = pitch[i - 1] if joined else m - 0.3
            u = np.clip((t[i:] - a) / s, 0, 1); pitch[i:] = frm + (m - frm) * u * u * (3 - 2 * u)
            x = np.linspace(0, 1, max(2, j - i)); shape = v * (0.84 + 0.16 * np.sin(np.pi * np.minimum(1, x * 1.15) ** 0.8))
            up = np.clip((np.arange(j - i) / k.SR) / (0.02 if joined else self.attack), 0, 1); up = up * up * (3 - 2 * up)
            base = amp[i - 1] if joined else 0.0
            amp[i:j] = base + (shape - base) * up
            amp[j:] = amp[j - 1] * np.exp(-np.arange(n - j) / (0.055 * k.SR))
            vibr[i:] = np.clip((np.arange(n - i) / k.SR - 0.28) / 0.5, 0, 1) * (d > 0.45)
            c = k.secs(0.05); chiff[i:i + c] += (0.4 if joined else 1.0) * v * np.exp(-np.arange(len(chiff[i:i + c])) / (0.014 * k.SR))
            prev = a + d
        soft = lambda x: x / (x.std() + 1e-9)
        drift = soft(k.filt(r.standard_normal(n), "low", 2.0, 1)); ph_v = 2 * np.pi * np.cumsum(self.vib[0] * (1 + 0.05 * drift)) / k.SR
        ph = 2 * np.pi * np.cumsum(k.hz(pitch + vibr * np.sin(ph_v) * self.vib[1] / 100 + 0.02 * drift)) / k.SR
        y = sum(h * np.sin((i + 1) * ph + 0.4 * i) * amp ** (1 + 0.35 * i) for i, h in enumerate(self.harm)) * (1 + 0.06 * vibr * np.sin(ph_v + 0.7) + 0.03 * drift)
        hiss = soft(k.filt(r.standard_normal(n), "band", (900, 4600), 1)); near = np.sin(ph) * soft(k.filt(r.standard_normal(n), "low", 60, 1))
        return k.stereo(k.fade(y + self.air * (0.5 * hiss * amp + 0.8 * near * amp) + 0.08 * hiss * chiff, 0.01, 0.1)), t0
