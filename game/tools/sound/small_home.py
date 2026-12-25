"""Things at home with a sound of their own: the marimba, wind harp, drum, music box, rake, potter's wheel, bees and leaves.

Run: python3 game/tools/sound/small_home.py [names...]   All of it is made here; no recordings.
The tuned ones are C at pitch 1.0, so 2^(semitones/12) plays any other note.
"""
import json, os, sys
import numpy as np
import kit
from kit import SR, secs, noise, filt, fade, put, db

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "audio", "small")
TABLE = os.path.join(HERE, "..", "..", "audio", "small_home.json")
C3, C4, C5 = 130.81, 261.63, 523.25


def tap(n, seed, f, fall):
    """The soft touch of a mallet or a finger."""
    return filt(noise(n, seed), "band", f) * np.exp(-np.arange(n) / SR / fall)


def wood(k):
    """A rosewood bar over a tube. Marimba bars are carved so that the second tone is two octaves up."""
    n = secs(1.3); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * C4 * t) * np.exp(-t / 0.24)
    x += 0.22 * np.sin(2 * np.pi * C4 * 2 * t) * np.exp(-t / 0.16)  # Bends the truth, so that a phone's small speaker has something to play.
    x += 0.42 * np.sin(2 * np.pi * C4 * 3.99 * t) * np.exp(-t / (0.10 + 0.01 * k))
    x += 0.05 * np.sin(2 * np.pi * C4 * 9.6 * t) * np.exp(-t / 0.022)
    return x * (1 - np.exp(-t / 0.0012)) + 0.05 * tap(n, 40 + k, (500, 2600), 0.007)


def pluck(k):
    """A nylon string, pulled a fifth of the way along."""
    n = secs(2.2); t = np.arange(n) / SR; x = np.zeros(n)
    at = 0.21 + 0.03 * k
    for h in range(1, 15):
        x += np.sin(np.pi * h * at) / h ** 1.55 * np.sin(2 * np.pi * C4 * h * np.sqrt(1 + 0.00009 * h * h) * t) * np.exp(-t * (1.7 + 0.55 * h))
    return x * (1 - np.exp(-t / 0.0018)) + 0.02 * tap(n, 50 + k, (400, 2200), 0.006)


def drum(k):
    """A skin on a clay pot, played with the fingers. The note settles as the skin does."""
    n = secs(1.0); t = np.arange(n) / SR
    turn = 2 * np.pi * np.cumsum(C3 * (1 + 0.07 * np.exp(-t / 0.03))) / SR
    x = np.sin(turn) * np.exp(-t / 0.17) + 0.7 * np.sin(2 * turn) * np.exp(-t / 0.13)
    x += sum(g * np.sin(h * turn) * np.exp(-t / f) for h, g, f in ((3, 0.5, 0.09), (4, 0.42, 0.08), (5, 0.3, 0.06), (6, 0.2, 0.045)))
    return x * (1 - np.exp(-t / 0.0015)) + 0.3 * tap(n, 60 + k, (450, 1800), 0.014)


def music_box(k):
    """A small steel comb in a wooden box."""
    n = secs(2.4); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * C5 * t) * np.exp(-t / 0.62) + 0.30 * np.sin(2 * np.pi * C5 * 2.003 * t) * np.exp(-t / 0.3)
    x += 0.09 * np.sin(2 * np.pi * C5 * 5.4 * t) * np.exp(-t / 0.07)
    return x * (1 - np.exp(-t / 0.0012)) + 0.03 * tap(n, 70 + k, (900, 3500), 0.004)


def splash(k):
    """A hand or a foot in the shallows: a soft slap, then drops that rise as they close."""
    n = secs(1.0); t = np.arange(n) / SR; r = np.random.default_rng(80 + k)
    x = 0.8 * filt(noise(n, 80 + k), "band", (380, 2400)) * (1 - np.exp(-t / 0.006)) * np.exp(-t / (0.09 + 0.015 * k))
    for i in range(12):
        m = secs(0.07); u = np.arange(m) / SR; f = r.uniform(450, 1500)
        drop = np.sin(2 * np.pi * f * (u + 2.2 * u * u)) * np.exp(-u / r.uniform(0.012, 0.022)) * (1 - np.exp(-u / 0.001))
        put(x, drop, 0.05 + 0.6 * r.beta(1.3, 2.6), 0.5 * r.uniform(0.3, 1.0))
    return x


def rake(k):
    """Four wooden teeth drawn through dry sand."""
    n = secs(0.85); t = np.arange(n) / SR
    swell = np.sin(np.pi * np.clip(t / 0.82, 0, 1) ** 0.75) ** 1.4
    grain = 0.75 + 0.25 * filt(noise(n, 95 + k), "low", 28) / 0.05
    x = sum(filt(noise(n, 100 + 10 * k + i), "band", (650 + 330 * i, 1300 + 620 * i)) * g for i, g in enumerate((1, .8, .5, .3)))
    return x * swell * np.clip(grain, 0.3, 1.5)


def wheel(_k):
    """A potter's wheel: a low wooden turning and the wet hush of clay under a palm, once round every 0.8 s."""
    seconds, turn = 8.0, 0.8
    n = secs(seconds + 2.0); t = np.arange(n) / SR
    round_ = np.sin(2 * np.pi * t / turn)
    x = filt(noise(n, 120), "band", (180, 420)) * (0.8 + 0.2 * round_)
    x += 0.35 * filt(noise(n, 121), "band", (600, 1700)) * (0.7 + 0.3 * np.sin(2 * np.pi * t / turn + 1.1))
    return kit.loop(x, seconds, 1.6)  # 1.6 s is two turns, so the turning goes on evenly where the end meets the start.


def hum(k):
    """The hive notices: two or three bees say so, and settle."""
    n = secs(1.5); t = np.arange(n) / SR; r = np.random.default_rng(130 + k); x = np.zeros(n)
    for i in range(3):
        bend = np.interp(t, np.linspace(0, 1.5, 9), 1 + r.normal(0, 0.02, 9) + np.array([0, .05, .08, .06, .04, .02, 0, -.02, -.04]))
        turn = 2 * np.pi * np.cumsum(r.uniform(180, 235) * bend) / SR + r.uniform(0, 6)
        tone = sum(a * np.sin(h * turn) for h, a in ((1, 0.6), (2, 1.0), (3, 0.6), (4, 0.35), (5, 0.16)))
        u = np.clip((t - 0.09 * i) / (1.15 + 0.1 * i), 0, 1)
        x += r.uniform(0.6, 1.0) * tone * np.sin(np.pi * u ** 0.6) ** 1.5
    return filt(x, "low", 1500)


def rustle(k):
    """A hand put into leaves and taken out again."""
    n = secs(0.8); t = np.arange(n) / SR; r = np.random.default_rng(140 + k)
    x = 0.35 * filt(noise(n, 140 + k), "band", (700, 2600)) * np.exp(-((t - 0.16) / 0.10) ** 2)
    for i in range(46):
        at = 0.02 + 0.6 * r.beta(1.5, 2.8); m = secs(0.045); u = np.arange(m) / SR; f = r.uniform(800, 2400)
        put(x, filt(noise(m, 900 + 50 * k + i), "band", (f * 0.7, f * 1.5)) * (1 - np.exp(-u / 0.002)) * np.exp(-u / r.uniform(0.006, 0.016)), at, r.uniform(0.3, 1.0))
    return filt(x, "low", 3400)


ALL = {  # name: (maker, takes, loudest 0.4 s in LUFS, line in the table)
    "wood": (wood, 3, -22, {"note": "C4 (261.63 Hz) at pitch 1"}),
    "pluck": (pluck, 3, -22, {"note": "C4 (261.63 Hz) at pitch 1"}),
    "drum": (drum, 3, -22, {"note": "C3 (130.81 Hz) at pitch 1"}),
    "music_box": (music_box, 2, -23, {"note": "C5 (523.25 Hz) at pitch 1"}),
    "splash": (splash, 4, -26, {"gap": 0.1, "spread": 0.04}),
    "rake": (rake, 4, -30, {"gap": 0.15, "spread": 0.04}),
    "hum": (hum, 3, -33, {"gap": 0.6, "spread": 0.02}),
    "rustle": (rustle, 5, -32, {"gap": 0.1, "spread": 0.04}),
    "wheel": (wheel, 0, -34, {"loop": True}),
}


def main(names):
    table = json.load(open(TABLE)) if os.path.exists(TABLE) else {}
    for name in names or ALL:
        make, takes, loud, more = ALL[name]
        for k in range(max(1, takes)):
            x = make(k)
            if takes:
                x = fade(x, 0.0005, 0.08)
            x = x * db(loud - kit.loudest(x))
            x = x * min(1.0, db(-6.3 - kit.true_peak(x)))
            kit.save(os.path.join(OUT, name + (".ogg" if not takes else "_%d.wav" % (k + 1))), x, quality=0.5)
            print("%-10s %d  loudest %.1f  peak %.1f" % (name, k + 1, kit.loudest(x), kit.true_peak(x)), kit.measure(x) if k == 0 else "")
        table[name] = {"files": takes, "db": 0, "gap": 0.0, "spread": 0.0, "loop": False, "at": {}, "as": "", "pitch": 1.0, "from": [], **more}
    with open(TABLE, "w") as f:
        f.write("{\n" + ",\n".join('"%s": %s' % (n, json.dumps(table[n])) for n in ALL if n in table) + "\n}\n")


if __name__ == "__main__":
    main(sys.argv[1:])
