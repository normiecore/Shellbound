"""Sound workshop for Teacup Tide: making, mixing and measuring sound with numpy.

Sounds are float arrays between -1 and 1: mono is (n,), stereo is (n, 2). Everything runs at SR.
Nothing here can hear. Whatever is made must be measured: see measure() and picture().
"""
import hashlib, os, subprocess, tempfile
import numpy as np
from scipy import signal
import soundfile as sf

SR = 44100


# ---------- small helpers ----------

def db(x):
    """Decibels to a gain."""
    return 10.0 ** (np.asarray(x, float) / 20.0)


def to_db(x, floor=-120.0):
    return float(max(floor, 20.0 * np.log10(max(1e-12, float(x)))))


def hz(m):
    """MIDI note number to hertz. 60 is middle C, 69 is A at 440."""
    return 440.0 * 2.0 ** ((np.asarray(m, float) - 69.0) / 12.0)


NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def note(name):
    """'C4' is 60, 'F#3' is 54, 'Bb5' is 82."""
    n = NAMES[name[0]]
    i = 1
    while name[i] in "#b":
        n += 1 if name[i] == "#" else -1
        i += 1
    return n + 12 * (int(name[i:]) + 1)


def secs(t):
    return int(round(t * SR))


def stereo(x):
    x = np.asarray(x, float)
    return np.stack([x, x], 1) if x.ndim == 1 else x


def mono(x):
    x = np.asarray(x, float)
    return x if x.ndim == 1 else x.mean(1)


def pan(x, p):
    """Equal power. p runs from -1 (left) to 1 (right). A stereo sound is balanced, not folded."""
    a = (np.clip(p, -1, 1) + 1) * np.pi / 4
    x = stereo(x)
    return x * np.array([np.cos(a), np.sin(a)]) * np.sqrt(2.0)


def put(buf, x, at, gain=1.0):
    """Mix x into buf (same number of channels) starting at `at` seconds. Anything past the end is dropped."""
    i = secs(at)
    if i < 0:
        x, i = x[-i:], 0
    n = min(len(x), len(buf) - i)
    if n > 0:
        buf[i:i + n] += x[:n] * gain
    return buf


def pad(x, n, before=0.0):
    """x made exactly n samples long (0 for as long as it needs), after `before` seconds of silence."""
    x = np.asarray(x, float); i = secs(before)
    n = n or len(x) + i
    y = np.zeros((n,) + x.shape[1:]); m = min(len(x), n - i)
    y[i:i + m] = x[:m]
    return y


def fade(x, a=0.003, b=0.01):
    """Raised cosine at each end, in seconds, so that nothing clicks."""
    x = np.array(x, float)
    na, nb = min(len(x) // 2, secs(a)), min(len(x) // 2, secs(b))
    if na:
        w = 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, na))
        x[:na] *= w if x.ndim == 1 else w[:, None]
    if nb:
        w = 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, nb))
        x[-nb:] *= w if x.ndim == 1 else w[:, None]
    return x


def curve(points, n):
    """Straight lines between (seconds, value) points, n samples long."""
    t = np.arange(n) / SR
    p = np.asarray(points, float)
    return np.interp(t, p[:, 0], p[:, 1])


# ---------- reading and writing ----------

def load(path, mono_=False):
    try:
        x, sr = sf.read(path, dtype="float64", always_2d=True)
    except Exception:
        with tempfile.NamedTemporaryFile(suffix=".wav") as t:
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "pcm_f32le", t.name], check=True)
            x, sr = sf.read(t.name, dtype="float64", always_2d=True)
    if sr != SR:
        g = np.gcd(sr, SR)
        x = signal.resample_poly(x, SR // g, sr // g, axis=0)
    if mono_ or x.shape[1] == 1:
        return x.mean(1)
    return x[:, :2]


def save(path, x, sr=SR, quality=0.4):
    """.wav is 16 bit with dither; .ogg is Vorbis (quality 0 to 1); .mp3 goes through lame at 160 kbit/s."""
    x = np.asarray(x, float)
    if sr != SR:
        g = np.gcd(sr, SR)
        x = signal.resample_poly(x, sr // g, SR // g, axis=0)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    if np.max(np.abs(x)) > 1.0:
        raise ValueError("clips: %s peaks at %.2f dB" % (path, to_db(np.max(np.abs(x)))))
    if path.endswith(".wav"):
        r = np.random.default_rng(1)
        d = (r.random(x.shape) - r.random(x.shape)) / 32768.0
        sf.write(path, np.clip(x + d * (np.abs(x) > 0), -1, 1 - 1 / 32768), sr, subtype="PCM_16")
        return path
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        sf.write(t.name, x, sr, subtype="FLOAT")
        if path.endswith(".ogg"):
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-c:a", "libvorbis", "-q:a", str(quality * 10), "-map_metadata", "-1", path], check=True)
        else:
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-c:a", "libmp3lame", "-b:a", "160k", "-map_metadata", "-1", path], check=True)
    return path


# ---------- raw material ----------

def noise(n, seed=1, colour="white"):
    r = np.random.default_rng(seed)
    x = r.standard_normal(n)
    if colour == "white":
        return x / 4.0
    f = np.fft.rfft(x)
    k = np.fft.rfftfreq(n, 1 / SR)
    k[0] = k[1] if n > 1 else 1.0
    f *= (np.maximum(k, 15.0) / 1000.0) ** (-0.5 if colour == "pink" else -1.0)
    y = np.fft.irfft(f, n)
    return y / (4.0 * np.std(y) + 1e-12)


def filt(x, kind, f, order=2):
    """kind: low, high, band. f in hertz (a pair for band). Butterworth, no phase games."""
    f = np.clip(np.asarray(f, float), 5, SR * 0.49)
    s = signal.butter(order, f, {"low": "lowpass", "high": "highpass", "band": "bandpass"}[kind], fs=SR, output="sos")
    return signal.sosfilt(s, x, axis=0)


def shelf(x, f, gain_db, high=True):
    """A gentle high or low shelf (RBJ)."""
    A = 10 ** (gain_db / 40); w = 2 * np.pi * f / SR; c, s = np.cos(w), np.sin(w); al = s / 2 * np.sqrt(2.0)
    k = 1 if high else -1
    b = [A * ((A + 1) + k * (A - 1) * c + 2 * np.sqrt(A) * al), -k * 2 * A * ((A - 1) + k * (A + 1) * c), A * ((A + 1) + k * (A - 1) * c - 2 * np.sqrt(A) * al)]
    a = [(A + 1) - k * (A - 1) * c + 2 * np.sqrt(A) * al, k * 2 * ((A - 1) - k * (A + 1) * c), (A + 1) - k * (A - 1) * c - 2 * np.sqrt(A) * al]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)


def bell(x, f, gain_db, q=1.0):
    """A peak or dip at f."""
    A = 10 ** (gain_db / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    a0 = 1 + al / A
    return signal.lfilter(np.array([1 + al * A, -2 * c, 1 - al * A]) / a0, np.array([a0, -2 * c, 1 - al / A]) / a0, x, axis=0)


def sweep_low(x, cut):
    """A two pole low pass whose corner follows `cut` (hertz, one per sample). Slow but honest."""
    import numba
    global _svf
    try:
        _svf
    except NameError:
        @numba.njit(cache=False)
        def _svf(x, g):
            y = np.empty_like(x); a = 0.0; b = 0.0; k = 1.2
            for i in range(len(x)):
                gi = g[i]; h = 1.0 / (1.0 + gi * (gi + k))
                v1 = h * (a + gi * (x[i] - b)); v2 = b + gi * v1
                a = 2 * v1 - a; b = 2 * v2 - b
                y[i] = v2
            return y
    g = np.tan(np.pi * np.clip(cut, 10, SR * 0.45) / SR)
    if x.ndim == 1:
        return _svf(x, g)
    return np.stack([_svf(x[:, i].copy(), g) for i in range(x.shape[1])], 1)


def ring(partials, seconds, seed=1, contact=0.0, contact_hz=3000.0, contact_ms=4.0):
    """Struck things. partials: list of (hertz, loudness, seconds to fall 60 dB). contact adds the tap of the striker."""
    n = secs(seconds)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    y = np.zeros(n)
    for f, a, d in partials:
        if f < SR * 0.45:
            y += a * np.sin(2 * np.pi * f * t + r.uniform(0, 0.6)) * np.exp(-6.9078 * t / max(1e-3, d))
    y *= 1 - np.exp(-t / 0.0006)
    if contact:
        m = secs(contact_ms / 1000 * 6)
        c = filt(r.standard_normal(m), "band", (contact_hz * 0.5, min(contact_hz * 1.8, SR * 0.45))) * np.exp(-np.arange(m) / secs(contact_ms / 1000))
        y[:m] += contact * c
    return fade(y, 0.0005, min(0.05, seconds / 4))


# ---------- space ----------

_irs = {}


def space(seconds=2.4, low=1.15, high=0.45, pre=0.018, width=1.0, bright=6500.0, seed=7, early=0.35):
    """The sound of a place, as an impulse response: late decay differs by pitch, so it stays soft and never fizzes."""
    key = (seconds, low, high, pre, width, bright, seed, early)
    if key in _irs:
        return _irs[key]
    n = secs(seconds * 1.35)
    t = np.arange(n) / SR
    r = np.random.default_rng(seed)
    out = np.zeros((n, 2))
    edges = [40, 160, 400, 1000, 2500, 5500, 12000]
    m = r.standard_normal(n)
    for ch in range(2):
        w = width * r.standard_normal(n) + (1 - width) * m
        for i in range(len(edges) - 1):
            k = i / (len(edges) - 2)
            d = seconds * (low + (high - low) * k)
            band = filt(w, "band", (edges[i], edges[i + 1]), 2)
            out[:, ch] += band * np.exp(-6.9078 * t / d)
        for _ in range(9):
            at = secs(r.uniform(0.004, 0.06))
            out[at, ch] += early * r.choice([-1, 1]) * r.uniform(0.3, 1.0) * 8
    out *= (1 - np.exp(-t / 0.012))[:, None]
    out = filt(filt(out, "low", bright, 1), "high", 120, 1)
    out = np.concatenate([np.zeros((secs(pre), 2)), out])
    out /= np.sqrt((out ** 2).sum(0).mean())
    _irs[key] = out
    return out


def reverb(x, ir):
    """Only the wet part, with its whole tail: longer than x."""
    x = stereo(x)
    return np.stack([signal.fftconvolve(x[:, i], ir[:, i]) for i in range(2)], 1)


# ---------- loudness, peaks and safety ----------

def lufs(x):
    """Integrated loudness. Sounds shorter than 0.4 s are measured as if they lasted 0.4 s."""
    import pyloudnorm, warnings
    x = stereo(x)
    if len(x) < secs(0.45):
        x = np.concatenate([x, np.zeros((secs(0.45) - len(x), 2))])
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        v = pyloudnorm.Meter(SR).integrated_loudness(x)
    return float(v) if np.isfinite(v) else -99.0


def loudest(x, window=0.4):
    """Loudest moment, in LUFS over `window` seconds. Best number for small sounds."""
    x = stereo(x)
    s = signal.sosfilt(_k(), x, axis=0) ** 2
    n = secs(window)
    if len(s) < n:
        s = np.concatenate([s, np.zeros((n - len(s), 2))])
    c = np.cumsum(np.concatenate([np.zeros((1, 2)), s]), 0)
    e = ((c[n:] - c[:-n]) / n).sum(1).max()
    return float(-0.691 + 10 * np.log10(max(1e-12, e)))


def _k():
    """K weighting at 44.1 kHz, as second order sections."""
    import pyloudnorm
    f = pyloudnorm.Meter(SR)._filters
    return np.array([np.concatenate([g.b / g.a[0], g.a / g.a[0]]) for g in f.values()])


def true_peak(x):
    x = stereo(x)
    return to_db(np.max(np.abs(signal.resample_poly(x, 4, 1, axis=0)))) if len(x) else -120.0


def limit(x, ceiling=-3.0, look=0.004, release=0.12):
    """Holds true peaks under the ceiling, gently. It should hardly ever work: if it does, turn something down."""
    x = stereo(x)
    up = np.abs(signal.resample_poly(x, 4, 1, axis=0)).max(1)
    pk = up[:len(up) // 4 * 4].reshape(-1, 4).max(1)[:len(x)]
    pk = np.pad(pk, (0, len(x) - len(pk)))
    need = np.minimum(1.0, db(ceiling) / np.maximum(pk, 1e-9))
    n = secs(look)
    from scipy.ndimage import minimum_filter1d, uniform_filter1d
    g = minimum_filter1d(need, 2 * n + 1)
    a = np.exp(-1 / (release * SR))
    import numba
    global _rel
    try:
        _rel
    except NameError:
        @numba.njit(cache=False)
        def _rel(g, a):
            y = np.empty_like(g); v = 1.0
            for i in range(len(g)):
                v = g[i] if g[i] < v else a * v + (1 - a) * g[i]
                y[i] = v
            return y
    g = uniform_filter1d(_rel(g, a), n)
    return x * np.minimum(g, 1.0)[:, None]


def level(x, target, how=lufs, ceiling=-3.0):
    """Bring x to `target` LUFS and make sure that peaks stay under the ceiling."""
    y = np.asarray(x, float) * db(target - how(x))
    if true_peak(y) > ceiling:
        y = limit(y, ceiling)
        y = y if np.ndim(x) == 2 else mono(y)
    return y


def loop(x, seconds, cross=2.0):
    """A seamless loop from a steady sound at least seconds + cross long: the end is melted into the start (equal power)."""
    n, c = secs(seconds), secs(cross)
    if len(x) < n + c:
        raise ValueError("needs %.1f s, has %.1f s" % (seconds + cross, len(x) / SR))
    y = np.array(x[:n], float)
    w = np.linspace(0, np.pi / 2, c)
    a, b = np.sin(w), np.cos(w)
    if y.ndim == 2:
        a, b = a[:, None], b[:, None]
    y[:c] = x[:c] * a + x[n:n + c] * b
    return y


# ---------- measuring ----------

BANDS = [(20, 80), (80, 200), (200, 500), (500, 1200), (1200, 3000), (3000, 6000), (6000, 12000), (12000, 20000)]


def measure(x, looped=False):
    """Numbers that stand in for ears."""
    if isinstance(x, str):
        x = load(x)
    s = stereo(x)
    m = s.mean(1)
    n = len(m)
    out = {"seconds": round(n / SR, 2), "channels": 1 if np.ndim(x) == 1 else 2, "lufs": round(lufs(s), 1), "loudest": round(loudest(s), 1),
           "peak": round(true_peak(s), 1), "dc": round(float(abs(m.mean())), 5), "clipped": int((np.abs(s) >= 0.999).sum())}
    f, p = signal.welch(m, SR, nperseg=min(8192, max(256, n)))
    tot = p[(f > 20)].sum() + 1e-20
    out["bands"] = {"%d-%d" % b: round(10 * np.log10((p[(f >= b[0]) & (f < b[1])].sum() + 1e-20) / tot), 1) for b in BANDS}
    out["centre_hz"] = int((f * p).sum() / (p.sum() + 1e-20))
    out["phone"] = round(10 * np.log10((p[(f > 300)].sum() + 1e-20) / tot), 1)  # how much is left on a small speaker
    if np.ndim(x) == 2 and s[:, 0].std() > 1e-6 and s[:, 1].std() > 1e-6:
        out["mono_ok"] = round(float(np.corrcoef(s[:, 0], s[:, 1])[0, 1]), 2)
        out["mono_loss_db"] = round(lufs(s) - lufs(stereo(m)), 1)
    d = np.abs(np.diff(m, 2))
    ref = np.sqrt(np.convolve(d ** 2, np.ones(441) / 441, "same")) + 1e-6
    out["click_score"] = round(float((d / ref).max()), 1)  # over about 14 deserves a look
    out["starts_at"] = round(float(np.argmax(np.abs(m) > 0.02 * np.abs(m).max()) / SR), 4)
    out["ends"] = to_db(np.abs(s[-64:]).max())
    if looped:
        j = np.concatenate([m[-secs(0.2):], m[:secs(0.2)]])
        dj = np.abs(np.diff(j, 2)); c = len(dj) // 2
        out["join_click"] = round(float(dj[c - 3:c + 3].max() / (np.sqrt((dj ** 2).mean()) + 1e-9)), 1)  # under about 4 is smooth
        e = lambda a: 10 * np.log10((a ** 2).mean() + 1e-12)
        out["join_step_db"] = round(e(m[:secs(0.4)]) - e(m[-secs(0.4):]), 1)
    return out


def picture(items, path, top=12000):
    """Spectrograms and level traces, one row each: [(name, sound)]. Look at it for clicks, hum, harsh bands and holes."""
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig, ax = plt.subplots(len(items), 1, figsize=(15, 2.6 * len(items)), squeeze=False)
    for a, (name, x) in zip(ax[:, 0], items):
        m = mono(load(x) if isinstance(x, str) else x)
        nf = 2048 if len(m) > 20000 else 512
        f, t, z = signal.stft(m, SR, nperseg=nf, noverlap=nf * 3 // 4)
        d = 20 * np.log10(np.abs(z) + 1e-7)
        a.pcolormesh(t, f, d, vmin=-100, vmax=-20, cmap="magma", shading="auto")
        a.set_yscale("symlog", linthresh=500); a.set_ylim(40, top); a.set_yticks([100, 300, 1000, 3000, 10000]); a.set_yticklabels(["100", "300", "1k", "3k", "10k"])
        b = a.twinx(); h = secs(0.05)
        e = [20 * np.log10(np.sqrt((m[i:i + h] ** 2).mean()) + 1e-6) for i in range(0, max(1, len(m) - h), h)]
        b.plot(np.arange(len(e)) * 0.05, e, color="cyan", lw=0.8); b.set_ylim(-80, 0)
        a.set_title(name, loc="left", fontsize=9)
    fig.tight_layout(); fig.savefig(path, dpi=70); plt.close(fig)
    return path
