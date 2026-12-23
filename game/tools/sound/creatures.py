"""The animals' own voices, close by: audio/creatures.json and audio/small/creature_NAME_1.wav and so on.

python3 creatures.py            everything
python3 creatures.py swan owl   only those
The names are those of the animals' cards, and each voice follows what its card says. All are drawn with the voice in
nature_life.py; no recordings. Clear whistles keep to C D E G A. Animals whose cards say silent are not here.
"""
import json, os, sys, zlib
import numpy as np
import kit
from kit import SR, secs, db, hz, note, filt, put, noise
from nature_life import Air, sing, syllable, mouth, puff, bubble, finish

HERE = os.path.dirname(os.path.abspath(__file__))
AUDIO = os.path.normpath(os.path.join(HERE, "..", "..", "audio"))
ALL = {}


def N(name):
    return float(hz(note(name)))


def voice(takes, loud=-27, room="open", wet=-15, gap=0.5, metres=12):
    def keep(f):
        ALL[f.__name__.rstrip("_")] = dict(make=f, takes=takes, loud=loud, room=room, wet=wet, gap=gap, metres=metres)
        return f
    return keep


def pure(r, names, d, loud=1.0, breath=0.05, parts=(1, 0.10, 0.03)):
    """A whistled note, or a slide through several."""
    f = [N(n) for n in names.split(">")]
    pts = [(d * i / max(1, len(f) - 1), x) for i, x in enumerate(f)] if len(f) > 1 else [(0, f[0]), (d, f[0])]
    return sing(r, pts, [(0, 0), (min(0.03, d * .3), loud), (d * .7, loud * .8), (d, 0)], parts, breath=breath, jitter=4)


def tick(r, f, d, loud=1.0):
    """A dry knock of beak, bone or tongue."""
    n = secs(d); t = np.arange(n) / SR
    return loud * (0.7 * np.sin(2 * np.pi * f * t) + 0.5 * filt(noise(n, int(r.integers(1e6))), "band", (f * .7, f * 2.2))) * np.exp(-t / (d / 6)) * (1 - np.exp(-t / .0008))


def croak(r, f, d, loud=1.0, hz_=45, colour=((520, 0, 260), (1150, -6, 420)), rough=0.6, breath=.2):
    return syllable(r, f * .92, f, f * .82, d, loud, parts=mouth(*colour, floor=.05), rough=rough, rough_hz=hz_, breath=breath, jitter=18, tilt=.5)


# Each returns [(seconds, sound)], and all of it is set in the open air afterwards.

@voice(2, -31)
def albatross(r, k):
    return [(0, croak(r, 210, .5, hz_=38))]


@voice(3, -33)
def bat(r, k):
    return [(i * r.uniform(.10, .14), syllable(r, 2100, f, 1900, .055, .7, breath=.04)) for i, f in enumerate(r.uniform(2300, 2800, [4, 6, 3][k]))]


@voice(3, -28)
def bee_eater(r, k):
    return [(i * .36, syllable(r, 1500, 1760, 1480, .2, .9, rough=.75, rough_hz=30, breath=.05)) for i in range([3, 2, 4][k])]


@voice(4, -26, "bush", -12, 1.0, 40)
def black_cockatoo(r, k):
    out = []
    for i in range([2, 1, 2, 1][k]):
        f = r.uniform(.96, 1.04)
        out.append((i * 1.6, sing(r, [(0, 720 * f), (.28, 1080 * f), (.45, 1050 * f), (.85, 640 * f)], [(0, 0), (.2, .9), (.5, 1), (.85, 0)],
                                  mouth((1100, 0, 420), (2100, -8, 500), floor=.05), rough=.3, rough_hz=70, breath=.1, jitter=18, tilt=.6)))
    return out


@voice(3, -32)
def blue_bee(r, k):
    d = [.5, .9, .6][k]; f = [196, 220, 196][k]
    return [(0, sing(r, [(0, f * .94), (d * .3, f), (d, f * .97)], [(0, 0), (d * .3, .8), (d * .7, 1), (d, 0)], mouth((420, 0, 260), (900, -5, 420), floor=.1), breath=.08, jitter=14, tilt=.5))]


@voice(2, -34)
def bluetongue(r, k):
    return [(0, puff(r, .55, [(0, 0), (.12, 1), (.35, .7), (.55, 0)], 700, 3000))]


@voice(4, -28, "bush", -13, 1.0)
def bowerbird(r, k):
    if k % 2 == 0:
        return [(0, sing(r, [(0, N("A6")), (.35, N("G6")), (1.0, N("D6"))], [(0, 0), (.12, .9), (.6, .8), (1.0, 0)], (1, .08, .02), breath=.05, jitter=6))]
    return [(0, .8 * puff(r, .8, [(0, 0), (.1, 1), (.6, .8), (.8, 0)], 1500, 2900) * (.6 + .4 * np.sign(np.sin(2 * np.pi * 34 * np.arange(secs(.8)) / SR)))),
            (.9, syllable(r, 1300, 1500, 1200, .16, .5, rough=.5, rough_hz=60))]


@voice(2, -29, gap=2)
def cassowary(r, k):  # The real one is felt, not heard. A phone needs its upper tones.
    d = 1.8
    return [(0, sing(r, [(0, 58), (.6, 66), (d, 52)], [(0, 0), (.5, 1), (1.2, .8), (d, 0)], mouth((180, 0, 120), (420, -4, 220), floor=.05), rough=.4, rough_hz=17, breath=.15, jitter=12, tilt=.2)),
            (d + .1, croak(r, 95, .22, .8, 30))]


@voice(2, -31)
def cormorant(r, k):
    return [(i * .5, croak(r, 260, .34, 1 - .2 * i, 34)) for i in range(1 + k)]


@voice(2, -36)
def dragonfly(r, k):
    n = secs(.8)
    return [(0, puff(r, .8, [(0, 0), (.15, 1), (.45, .5), (.8, 0)], 1400, 3600) * (.6 + .4 * np.sin(2 * np.pi * 31 * np.arange(n) / SR)))]


@voice(3, -29, "bowl", -10)
def dugong(r, k):
    out = [(i * .34, syllable(r, 1050, f, 1000, .18, .8, breath=.03)) for i, f in enumerate([(1320, 1175, 1568), (1175, 1320), (1568, 1320, 1175)][k])]
    if k == 1:
        out.append((.8, syllable(r, 1175, 1320, 1050, .5, .7, rough=.7, rough_hz=22)))
    return out


@voice(3, -35)
def echidna(r, k):
    return [(i * .2 + r.uniform(0, .04), puff(r, .1, [(0, 0), (.03, 1), (.1, 0)], 500, 2400)) for i in range([3, 2, 3][k])]


@voice(2, -30)
def egret(r, k):
    return [(0, croak(r, 300, .4, 1, 42))]


@voice(4, -30, "bush", -16, .8)
def fairy_wren(r, k):
    if k == 3:
        return [(0, syllable(r, 2300, 2500, 2200, .22, .7, rough=.8, rough_hz=38))]
    out, t, i, end = [], 0, 0, [1.9, 2.4, 1.6][k]
    while t < end:
        f = [2350, 2637, 2093, 2794][i % 4] * r.uniform(.98, 1.02)
        out.append((t, syllable(r, f * .85, f * 1.05, f * .8, .06, .5 + .5 * min(1, t), breath=.02))); t += max(.072, .22 - i * .028); i += 1
    return out


@voice(2, -27, "night", -13, 3)
def frogmouth(r, k):
    f = [N("G4"), N("A4")][k]
    return [(i * .6, sing(r, [(0, f * .96), (.08, f), (.32, f * .99)], [(0, 0), (.09, .6 + .4 * min(1, i / 3)), (.2, .7), (.32, 0)], (1, .30, .12, .04), breath=.07, jitter=5)) for i in range(8)]


@voice(4, -28)
def galah(r, k):
    col = mouth((1500, 0, 500), (2600, -7, 600), floor=.05)
    if k == 3:
        return [(0, syllable(r, 780, 1050, 800, .5, .9, parts=col, rough=.6, rough_hz=75, breath=.15, jitter=25, tilt=.4))]
    return [(i * r.uniform(.17, .2), syllable(r, 820, 1020 * (1 - .08 * i), 760, .09, 1 - .15 * i, parts=col, rough=.25, breath=.1, tilt=.5)) for i in range([2, 2, 4][k])]


@voice(2, -31)
def gannet(r, k):
    return [(i * .5, croak(r, 390, .4, 1 - .2 * i, 50)) for i in range(2)]


@voice(3, -32)
def gecko(r, k):
    return [(i * r.uniform(.2, .24), syllable(r, 1900, 2250, 1700, .07, .8, rough=.4, rough_hz=90, breath=.1)) for i in range([5, 4, 6][k])]


@voice(3, -30, "night", -14, 1)
def glider(r, k):
    if k == 2:
        return [(0, sing(r, [(0, 190), (.9, 180)], [(0, 0), (.2, 1), (.7, .8), (.9, 0)], mouth((420, 0, 220), (900, -8, 300)), rough=.85, rough_hz=24, breath=.2, tilt=.4))]
    return [(i * .95, syllable(r, 900, 1500, 800, .12, 1, parts=(1, .3, .1), breath=.08)) for i in range([5, 6][k])]


@voice(2, -34)
def goanna(r, k):
    return [(0, puff(r, 1.1, [(0, 0), (.3, 1), (.7, .7), (1.1, 0)], 450, 2200))]


@voice(4, -28)
def honeyeater(r, k):
    if k == 3:
        return [(0, sing(r, [(0, 2700), (.35, 1900)], [(0, 0), (.05, .8), (.35, 0)], breath=.04))]
    out, t = [], 0
    for i in range([3, 5, 7][k]):
        out.append((t, syllable(r, 1500, 2300, 1400, .06, r.uniform(.7, 1), breath=.08))); t += r.uniform(.12, .30) if k < 2 else r.uniform(.08, .13)
    return out


@voice(2, -33)
def kangaroo(r, k):
    return [(0, croak(r, 170, .2, 1, 32, rough=.4))]


@voice(4, -28)
def kingfisher(r, k):
    if k < 2:
        return [(i * .42, pure(r, "A6>G6", .24, .8)) for i in range(2 + k)]
    return [(i * .24, syllable(r, 1700, 1980, 1700, .11, 1, parts=(1, .3, .12), breath=.08, rough=.15)) for i in range(4)]


@voice(3, -26, "bush", -12, 4, 30)
def kookaburra(r, k):
    out, t, n = [], 0, [13, 15, 11][k]
    for i in range(n):
        u = i / (n - 1)
        if i < 3:
            f, d, g, w = 390 + 25 * i, .13, .35 + .12 * i, .26
        else:
            f, d = (520 + 230 * np.sin(np.pi * min(1, u * 1.05)) ** 1.1) * (1.1 if i % 2 else .92), .12
            g, w = .55 + .45 * np.sin(np.pi * min(1, u * 1.08)), .23 + .09 * max(0, u - .6)
        out.append((t, syllable(r, f * .84, f * 1.12, f * .82, d, g, parts=mouth((860, 0, 260), (1500, -6, 420), floor=.05), rough=.2, rough_hz=55, breath=.1, jitter=22, rise=.4, tilt=.5)))
        t += w + r.uniform(0, .025)
    return out


@voice(4, -29)
def lorikeet(r, k):
    out, t = [], 0
    for i in range([3, 5, 4, 8][k]):
        quiet = k == 3
        f = r.uniform(1800, 2200)
        out.append((t, syllable(r, f * .85, f, f * .8, .08 if quiet else .16, .7 if quiet else .95, parts=(1, .3, .1), rough=.55, rough_hz=85, breath=.12, jitter=20))); t += r.uniform(.10, .16) if quiet else r.uniform(.21, .26)
    return out


@voice(4, -28, "bush", -12, 3)
def lyrebird(r, k):
    """Borrowed calls, each given two or three times: a whipbird, a butcherbird, a laugh, a wren, and the cup and wood of home."""
    def whip():
        return [(0, pure(r, "A5", .55, .5)), (.56, sing(r, [(0, 1000), (.07, 2900)], [(0, 0), (.035, 1), (.07, 0)], breath=.2))], 1.0
    def flute():
        return [(0, pure(r, "G5", .25, .8, parts=(1, .3, .1))), (.32, pure(r, "E6>D6", .45, .9, parts=(1, .3, .1)))], 1.1
    def laugh():
        return [(i * .19, syllable(r, 500, 720 + 60 * (i % 2), 480, .11, .8, parts=mouth((900, 0, 300), (1500, -7, 400)), rough=.2, breath=.1, tilt=.5)) for i in range(5)], 1.2
    def reel():
        return [(i * .075, syllable(r, 2000, [2350, 2637, 2093][i % 3], 1900, .06, .5)) for i in range(11)], 1.1
    def cup():
        return [(i * .16, kit.ring([(N(n), 1, .5), (N(n) * 2.7, .2, .15)], .5, seed=3) * .5) for i, n in enumerate(["C6", "E6", "G6"])], .9
    def knock():
        return [(i * .17, tick(r, 520, .09, .8)) for i in range(4)], .9
    out, t = [], 0
    for part, times in [[(whip, 2), (reel, 2)], [(flute, 2), (laugh, 2)], [(cup, 2), (whip, 1), (knock, 2)], [(laugh, 1), (flute, 2), (reel, 1)]][k]:
        for _ in range(times):
            notes, long = part()
            out += [(t + a, x) for a, x in notes]; t += long
        t += .25
    return out


@voice(3, -26, "night", -12, 2)
def owl(r, k):
    out = []
    for i in range([1, 2, 1][k]):
        for at, a, b, g in ((0, "A4", "A4", 1), (.38, "G4", "E4", .85)):
            f, e = N(a), N(b)
            out.append((i * 2.2 + at, sing(r, [(0, f * .94), (.07, f), (.30, e)], [(0, 0), (.07, g), (.2, g * .8), (.30, 0)], (1, .28, .10, .04), breath=.08, jitter=5)))
    return out


@voice(4, -28, "shore", -14)
def oystercatcher(r, k):
    out, t = [], 0
    for n, d in [[("G6>A6", .12), ("A6", .09), ("A6>G6", .14)], [("A6>G6", .16), ("A6>G6", .16)], [("E6>A6", .13), ("G6", .08), ("A6>E6", .16)], [("A6", .10), ("A6>G6", .18)]][k]:
        out.append((t, pure(r, n, d, .9))); t += d + .06
    return out


@voice(3, -30)
def pelican(r, k):
    if k == 0:
        return [(0, croak(r, 150, .5, 1, 28))]
    return [(i * r.uniform(.12, .15), tick(r, 640, .07, 1 - .2 * i)) for i in range(1 + k)]


@voice(3, -30, "bowl", -14)
def platypus(r, k):
    return [(0, bubble(r, [420, 500, 370][k], .13, .6)), (.09, .4 * bubble(r, 760, .06, .5))]


@voice(4, -30, "shore", -15)
def plover(r, k):
    return [(i * .19, pure(r, ["G6>A6", "A6", "E6>G6", "G6"][k], .09, .8)) for i in range([2, 3, 2, 3][k])]


@voice(3, -30, "bowl", -14)
def pool_turtle(r, k):
    return [(0, bubble(r, [300, 350, 270][k], .16, .5)), (.12, .35 * bubble(r, 620, .07, .5)), (.21, .2 * bubble(r, 820, .05, .5))]


@voice(4, -31, "night", -16)
def possum(r, k):
    if k == 3:
        return [(0, sing(r, [(0, 200), (.4, 230), (1.0, 180)], [(0, 0), (.25, 1), (.7, .8), (1, 0)], mouth((560, 0, 260), (1200, -7, 400)), rough=.9, rough_hz=21, breath=.3, tilt=.4))]
    return [(i * r.uniform(.2, .27), tick(r, 900, .05, .9)) for i in range([2, 3, 2][k])]


@voice(2, -33)
def quokka(r, k):
    return [(i * .075, syllable(r, 1300, 1550, 1250, .045, .8, rough=.3, breath=.15)) for i in range(4 + k)]


@voice(3, -27, "wide", -14, 2, 60)
def sea_eagle(r, k):
    n = [6, 8, 7][k]
    return [(i * .29, syllable(r, 600, 760 * (1 - .012 * i), 560, .17, .7 + .3 * np.sin(np.pi * i / n), parts=mouth((800, 0, 300), (1600, -7, 450)), rough=.3, rough_hz=60, breath=.12, tilt=.5)) for i in range(n)]


@voice(4, -27, "shore", -14, 1)
def sea_lion(r, k):
    if k == 3:
        return [(0, syllable(r, 520, 640, 500, .7, .9, parts=mouth((900, 0, 320), (1700, -8, 450)), rough=.45, rough_hz=15, breath=.12, tilt=.5))]
    return [(i * .46, croak(r, 270 * r.uniform(.96, 1.04), .3, .8 + .2 * (i == 1), 55, ((620, 0, 260), (1300, -5, 420)), .5, .25)) for i in range([3, 4, 5][k])]


@voice(2, -33)
def sea_turtle(r, k):
    return [(0, puff(r, 1.1, [(0, 0), (.2, 1), (.5, .6), (1.1, 0)], 280, 1700))]


@voice(3, -32)
def spoonbill(r, k):
    if k == 0:
        return [(0, croak(r, 230, .16, 1, 40))]
    return [(i * r.uniform(.1, .13), tick(r, 850, .055, 1 - .15 * i)) for i in range(1 + k)]


@voice(4, -30)
def swallow(r, k):
    if k == 3:
        return [(0, pure(r, "G6>A6", .16, .9))]
    out, t = [], 0
    while t < [1.2, 1.7, 1.4][k]:
        d = r.uniform(.05, .11); f = N(str(r.choice(["C6", "D6", "E6", "G6", "A6"])))
        out.append((t, sing(r, [(0, f * r.uniform(.85, 1.1)), (d * .5, f), (d, f * r.uniform(.85, 1.1))], [(0, 0), (d * .4, r.uniform(.5, 1)), (d, 0)], breath=.03))); t += d + r.uniform(.02, .07)
    return out


@voice(4, -29)
def swamphen(r, k):
    if k > 1:
        return [(i * r.uniform(.3, .4), croak(r, 330, .1, .8, 40, rough=.2)) for i in range(k)]
    return [(i * .75, syllable(r, 750, 1250, 1050, .55, .9, parts=mouth((1400, 0, 450), (2400, -7, 500)), rough=.6, rough_hz=48, breath=.15, tilt=.4)) for i in range(1 + k)]


@voice(4, -27, "shore", -12, 1)
def swan(r, k):
    a, b = [("A4", "C5"), ("G4", "A4"), ("A4", "D5"), ("C5", "D5")][k]
    col = (1, .55, .38, .2, .1, .05)
    return [(0, pure(r, a, .26, .75, .08, col)), (.30, pure(r, a + ">" + b, .10, .6, .08, col)), (.38, pure(r, b, .42, 1, .08, col))]


@voice(3, -30, "shore", -14)
def tern(r, k):
    out, t = [], 0
    for i in range([1, 2, 1][k]):
        for d, g, q in ((.085, .7, 1), (.17, 1, .94)):
            f = 1600 * q
            out.append((t, syllable(r, f * .86, f, f * .8, d, g, parts=(1, .35, .14), rough=.55, rough_hz=95, breath=.14))); t += d + .035
        t += .5
    return out


@voice(2, -34)
def tree_roo(r, k):
    return [(0, puff(r, .4, [(0, 0), (.08, 1), (.4, 0)], 350, 1900))]


@voice(5, -28, "bush", -15)
def wagtail(r, k):
    if k == 4:
        return [(i * .065 + (.22 if i > 4 else 0), tick(r, 1500, .04, .7)) for i in range(10)]
    out, t = [], 0
    for n in ["G5 C6 E6 D6>C6", "C6 D6 G6 E6 C6", "E6 G6 E6 D6 G5>A5", "A5 C6 D6 E6 G6 E6"][k].split():
        d = r.uniform(.11, .16) * (1.5 if ">" in n else 1)
        out.append((t, pure(r, n, d, .9))); t += d + .05
    return out


@voice(3, -34)
def water_rat(r, k):
    return [(r.uniform(0, .06) + i * .32, puff(r, .09, [(0, 0), (.01, 1), (.09, 0)], 600, 2800) + pad_to(tick(r, 1100, .05, .4), .09)) for i in range(2 + k)]


@voice(2, -31)
def wombat(r, k):
    return [(i * .42, croak(r, 125, .26, 1 - .15 * i, 24, ((430, 0, 220), (950, -6, 380)), .5, .35)) for i in range(2)]


def pad_to(x, seconds):
    return kit.pad(x, secs(seconds))


def main(names):
    path = os.path.join(AUDIO, "creatures.json")
    table = json.load(open(path)) if os.path.exists(path) else {}
    for name in names or ALL:
        v = ALL[name]
        for k in range(v["takes"]):
            r = np.random.default_rng(zlib.crc32(("%s %d" % (name, k)).encode()))
            parts = v["make"](r, k)
            a = Air(max(t + len(x) / SR for t, x in parts) + 1.8, v["room"], v["wet"])
            for t, x in parts:
                a.add(np.asarray(x, float), t + .01, 0.0, v["metres"])
            y = kit.mono(finish(a.out(), v["loud"]))
            y = y * db(min(v["loud"] - kit.loudest(y), -6.3 - kit.true_peak(y)))
            kit.save(os.path.join(AUDIO, "small", "creature_%s_%d.wav" % (name, k + 1)), y)
            m = kit.measure(y)
            print("%-15s %d %5.2fs loud %6.1f peak %6.1f centre %5d phone %5.1f harsh %6.1f click %4.1f" % (name, k + 1, len(y) / SR, m["loudest"], m["peak"], m["centre_hz"], m["phone"], m["bands"]["3000-6000"], m["click_score"]))
        tuned = name in ("owl", "frogmouth", "swan", "wagtail", "oystercatcher", "plover", "lyrebird", "bowerbird")
        table["creature_" + name] = {"files": v["takes"], "db": 0, "gap": v["gap"], "spread": 0.0 if tuned else 0.03, "loop": False, "at": {}, "as": "", "pitch": 1.0, "from": []}
    with open(path, "w") as f:
        f.write("{\n" + ",\n".join('"%s": %s' % (n, json.dumps(table[n])) for n in sorted(table)) + "\n}\n")


if __name__ == "__main__":
    main(sys.argv[1:])
