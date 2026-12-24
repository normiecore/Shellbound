"""Makes the spare copies: much simpler ones that do lose small things, such as a railing. They are never drawn at an
ordinary distance, only when there is more in one view than a phone can draw, the furthest first (look/budget.gd).
  spares.py MODELS OUT
MODELS comes from tests/spares.gd, and OUT goes back to it. Needs what bake.py needs."""
import multiprocessing, os, sys
import numpy as np
import bake, mesh_file

# How far off a copy says it is, which decides when it is drawn, and how far off it is: metres, and part of its size. Then
# how much shine counts, and colour. The first numbers are in STEPS in look/join.gd too.
SPARES = [(.1, .03, .04, .4, 1), (.25, .06, .07, .25, .6)]
FADED = .06     # How many of some hundreds of glances may meet another colour. What has lost its stripes is no use, so then colour counts for more.
WORTH = 40      # Triangles saved, below which there is none.


def faded(looks, I, dot):
    """How much of it is another colour than the model, and not only near the place where two meet."""
    one, other = looks.meet(looks.whole, looks.aims, dot), looks.meet(looks.tree(I), looks.aims, dot)
    both = (one[:, 0, 0] > -50) & (other[:, 0, 0] > -50)
    gap = np.abs(other[:, :, :3] - one[:, :1, :3]).max(2).min(1)
    return (gap[both] > 1).mean() if both.any() else 1


def spares(m):
    import bpy      # Here, or the helpers do not find it. Without it there is no mathutils, which bake.Looks needs.
    size = float(np.ptp(m['vertex'], axis=0).max())
    copies = {float(k.split()[1]): len(v)//3 for k, v in m.items() if k.startswith('simpler ')}
    out = {}
    looks = None
    for says, off, part, ease, paint in SPARES:
        before = min([len(m['index'])//3] + [n for k, n in copies.items() if k <= says] + [len(v)//3 for v in out.values()])
        for less, more in ((1, 1), (.5, 1), (1, 3), (.5, 3), (.5, 8)):
            I = bake.simpler(m, min(off, size*part)*less, ease, paint=paint*more)
            if len(I) < 24: continue    # Something small can vanish altogether.
            if before - len(I)//3 < max(WORTH, before*.16): continue
            looks = looks or bake.Looks(m)
            if faded(looks, I, min(off, size*part)) < FADED: out['%g' % says] = I; break
    return out | {'file': m['file'], 'size': m['size']}


if __name__ == '__main__':
    models = mesh_file.read(sys.argv[1])
    models.sort(key=lambda m: -len(m['index']))
    if len(models) > 12:
        with multiprocessing.get_context('spawn').Pool(min(os.cpu_count(), 8)) as pool: done = pool.map(spares, models, chunksize=1)
    else: done = [spares(m) for m in models]
    mesh_file.write(sys.argv[2], done)
    tris = [sum(len(v)//3 for k, v in d.items() if isinstance(v, np.ndarray)) for d in done]
    print('%d models, %d of them with spare copies' % (len(done), sum(t > 0 for t in tris)))
