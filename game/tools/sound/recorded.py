"""Recorded instruments, one note at a time: note(midi, velocity 0..1) -> stereo array that starts at its attack.

Where they come from, all free for commercial use and all named on the credits page (ui/credits.gd):
  the nylon guitar                quartertone on Freesound, CC-BY 4.0, by way of tonejs-instruments
  the harp                        VSCO 2 Community Edition, by way of tonejs-instruments, CC-BY 3.0
  the piano                       Salamander Grand Piano by Alexander Holm, CC-BY 3.0
  the rest                        MuseScore General soundfont, MIT
"""
import glob, os, re
import numpy as np
from scipy import signal
import kit as k

D = os.environ.get("SOUND_SOURCES", "sound_sources")
GM = "/usr/share/sounds/sf2/MuseScore_General_Full.sf2"
_fs = None


def cut(x, held, release):
    """Let go of a sampled note after `held` seconds."""
    n = k.secs(held); r = k.secs(release)
    if len(x) <= n:
        return x
    y = x[:n + r].copy(); m = len(y) - n
    y[n:] *= (np.exp(-5.0 * np.arange(m) / r) * (1 - np.arange(m) / m))[:, None]
    return y


class Font:
    """An instrument from the MuseScore General soundfont (MIT licence), dry."""
    def __init__(self, program, bank=0, tail=2.0, gain=1.0, tune=0.0):
        self.key = (bank, program); self.tail = tail; self.gain = gain; self.tune = tune

    def note(self, m, v, held):
        import fluidsynth
        vel = int(np.clip(round(v * 127 / 6) * 6, 6, 127)); held = round(max(0.05, held), 2)

        def make():
            global _fs
            if _fs is None:
                _fs = fluidsynth.Synth(samplerate=float(k.SR), gain=0.8)
                _fs.setting("synth.dynamic-sample-loading", 1); _fs.setting("synth.reverb.active", 0); _fs.setting("synth.chorus.active", 0)
                _fs.sfid = _fs.sfload(GM)
            _fs.program_select(0, _fs.sfid, *self.key)
            _fs.noteon(0, int(m), vel)
            a = _fs.get_samples(k.secs(held)).astype(float).reshape(-1, 2)
            _fs.noteoff(0, int(m))
            b = _fs.get_samples(k.secs(self.tail)).astype(float).reshape(-1, 2)
            _fs.all_sounds_off(0) if hasattr(_fs, "all_sounds_off") else None
            _fs.get_samples(2048)
            return k.fade(np.concatenate([a, b]) / 32768.0, 0.0, 0.05)
        return make() * self.gain


class Shots:
    """Recorded notes, one file per pitch, retuned and stretched to the notes between."""
    def __init__(self, folder, release=0.25, gain=1.0, soft=2600.0, bright=9000.0, trim=-45.0, fix=None, near=None):
        self.release, self.gain, self.soft, self.bright = release, gain, soft, bright
        self.files = {}
        for p in glob.glob(folder):
            g = re.search(r"([A-G])(s|b|#)?(-?\d)(?:v\d+)?\.(wav|mp3|ogg|flac)$", os.path.basename(p))
            if g:
                m = k.note(g[1] + {"s": "#", "#": "#", "b": "b", None: ""}[g[2]] + g[3])
                self.files[m + (fix or {}).get(m, 0)] = p
        self.trim = trim

    def _raw(self, m0):
        p = self.files[m0]

        def make():
            x = k.stereo(k.load(p)); e = np.abs(x).max(1); pk = e.max()
            i = int(np.argmax(e > pk * k.db(self.trim + 20))); x = x[max(0, i - k.secs(0.004)):]
            x = x / pk
            # How far off pitch is it? Look for the strongest peak near where the note should be.
            seg = k.mono(x)[k.secs(0.08):k.secs(0.08) + k.secs(1.2)]
            n = 1 << 18; z = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), n)); f = np.fft.rfftfreq(n, 1 / k.SR)
            best = 0.0; top = 0.0
            for h in (1, 2, 3):
                w = (f > k.hz(m0) * h * 0.965) & (f < k.hz(m0) * h * 1.035)
                if w.any() and z[w].max() > top * 1.5:
                    top = z[w].max(); best = 1200 * np.log2(f[w][z[w].argmax()] / (k.hz(m0) * h))
            return signal.resample_poly(x, *_ratio(2 ** (best / 1200)), axis=0) if abs(best) > 1.5 else x
        return make()

    def note(self, m, v, held):
        m0 = min(self.files, key=lambda q: (abs(q - m), q))

        def make():
            x = self._raw(m0)
            r = 2 ** ((m - m0) / 12)
            x = signal.resample_poly(x, *_ratio(1 / r)[::1], axis=0) if m != m0 else x
            return x * k.db(-14.0 - k.loudest(x[:k.secs(1.5)]))  # Recorded notes differ a lot in strength.
        x = make()
        x = cut(x, held, self.release)
        corner = self.soft * (self.bright / self.soft) ** v
        return k.fade(k.filt(x, "low", corner, 1), 0.001, 0.03) * self.gain * (0.12 + 0.88 * v ** 1.5)


def _ratio(r, top=2000):
    """up, down so that playing back changes length by r (longer is lower)."""
    from fractions import Fraction
    f = Fraction(r).limit_denominator(top)
    return f.numerator, f.denominator


class Held:
    """One of the above, always held for the same time. A slow one swells in and dies away, for the air behind a tune."""
    def __init__(self, by, held, rise=0.0, fallaway=0.0):
        self.by, self.held, self.rise, self.fallaway = by, held, rise, fallaway

    def note(self, m, v):
        x = self.by.note(m, v, self.held)
        if self.rise:
            t = np.arange(len(x)) / k.SR
            x = x * (np.minimum(1, t / self.rise) ** 1.4 * np.clip((self.held + self.fallaway - t) / self.fallaway, 0, 1) ** 1.6)[:, None]
        return x


def flute(notes):
    """A whole line on a flute: [(start, seconds, midi, velocity)] -> (array, when the array starts)."""
    f = Font(73, tail=0.5); t0 = notes[0][0]
    y = np.zeros((k.secs(max(a + d for a, d, _, _ in notes) - t0 + 0.8), 2))
    for a, d, m, v in notes:
        k.put(y, f.note(m, 0.35 + 0.35 * v, d * 1.02), a - t0)
    return y, t0


HARP = lambda **a: Shots(os.path.join(D, "harp/x/package/*.wav"), release=1.2, **a)
NYLON = lambda **a: Shots(os.path.join(D, "nylon/x/package/*.wav"), release=0.4, fix={74: 1}, **a)
PIANO = lambda layer, **a: Shots(os.path.join(D, "sal%d/x/package/**/*.ogg" % layer), release=0.6, **a)
