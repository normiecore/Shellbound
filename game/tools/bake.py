"""Makes the improved copy of every mesh that has none yet, with its simpler copies for when it is small on the screen.
  bake.py COLLECTED OUT STORE [all]
COLLECTED comes from tests/collect.gd, OUT goes to tests/store.gd, STORE is game/look/better. Files there that belong to
no collected mesh are removed. "all" bakes everything again. What is done to a mesh is in improve_meshes.py.
Needs `pip install bpy numpy meshoptimizer`."""
import hashlib, os, re, sys, time
from ctypes import POINTER, c_float, c_size_t, c_ubyte, c_uint
import numpy as np
import meshoptimizer.simplifier as simplifier, meshoptimizer.optimizer as optimizer
import mesh_file

COPIES = 1  # Raise this when a change in this file should rebuild every model.
STEPS = [.003, .005, .009, .015, .026, .045, .075, .13]  # Metres a simpler copy may be off. The same list is in look/join.gd.
ABSOLUTE, PRUNE = 4, 8

# The package forgets to say what this one takes.
simplifier.lib.meshopt_simplifyWithAttributes.restype = c_size_t
simplifier.lib.meshopt_simplifyWithAttributes.argtypes = [POINTER(c_uint), POINTER(c_uint), c_size_t, POINTER(c_float), c_size_t, c_size_t, POINTER(c_float), c_size_t, POINTER(c_float), c_size_t, POINTER(c_ubyte), c_size_t, c_float, c_uint, POINTER(c_float)]


def simpler(m, off, ease=1.0, least=0, hold=None):
    """The corners of a lighter copy that is nowhere more than `off` metres out. A clear change of colour, or of the way a
    surface faces, counts as being out of place too, so stripes, faces and the shine on the glaze stay. `ease` below 1 makes less of those."""
    P = m['vertex'].astype('f4')
    size = max(float(np.ptp(P, axis=0).max()), 1e-3)
    look = np.c_[m['normal'], m['color'], np.clip(m['uv2'], -3, 1)].astype('f4')
    weight = np.array([max(.03, off*4)]*3 + [max(.12, off*10)]*3 + [max(.05, off*5)] + [.3, max(.1, off*5)]) / size
    if 'custom0' in m:                              # What it is made of, so that borders stay, and how hollow the place is.
        look = np.c_[look, m['custom0'].astype('f4')]; weight = np.r_[weight, [1/size, .08/size]]
    weight = weight * ease
    if 'custom1' in m:
        look = np.c_[look, m['custom1'].astype('f4')]; weight = np.r_[weight, [1/size]*2]
    I = m['index'].astype('u4').ravel(); back = None
    if ease < 1:    # Seams in how the picture is laid would hold points in place. For these they give way.
        made = m['custom0'][:, :1] if 'custom0' in m else np.zeros((len(P), 1))
        _, first, back = np.unique(np.c_[np.round(P*2e3), made*64].astype('i8'), axis=0, return_index=True, return_inverse=True); back = back.reshape(-1)
        P_, I = P[first], back[I].astype('u4'); look_ = np.zeros((len(first), look.shape[1])); np.add.at(look_, back, look); look_ /= np.bincount(back)[:, None]
        T = I.reshape(-1, 3); I = np.ascontiguousarray(T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])].ravel())
    else: P_, look_ = P, look
    lock = None if hold is None else np.ascontiguousarray(np.asarray(hold(P_, (m['custom0'][:, 0] if ease == 1 else m['custom0'][first, 0]) if 'custom0' in m else np.zeros(len(P_))), 'u1'))
    out = np.zeros(len(I), 'u4')
    n = simplifier.simplify_with_attributes(out, I, P_, look_.astype('f4'), weight.astype('f4'), vertex_lock=lock, target_index_count=int(least)*3, target_error=float(off), options=ABSOLUTE | PRUNE)
    return ordered(out[:n] if back is None else unwelded(out[:n], back, m), len(P))


def unwelded(I, back, m):
    """Corners of a mesh whose points at one place were taken as one, given back as points of the real mesh: of those at each
    place the three that lie closest together in the picture."""
    at = [[] for _ in range(back.max() + 1)]
    for i, b in enumerate(back): at[b].append(i)
    U = m['uv'] if 'uv' in m else m['uv2']; N = m['normal']; out = []
    for a, b, c in I.reshape(-1, 3).tolist():
        best = min(((i, j, k) for i in at[a] for j in at[b] for k in at[c]), key=lambda t: sum(abs(U[t[i]] - U[t[i-1]]).sum() + .1 * abs(N[t[i]] - N[t[i-1]]).sum() for i in range(3)))
        out += best
    return np.array(out, 'u4')


class Looks:
    """What colour a model shows from just outside, at some hundreds of places. A hat's band or a pupil lies so close over
    another surface that a copy only slightly off can swallow it."""

    def __init__(self, m):
        rng = np.random.default_rng(1)
        T = m['index'].reshape(-1, 3); P = m['vertex']
        area = np.linalg.norm(np.cross(P[T[:, 1]]-P[T[:, 0]], P[T[:, 2]]-P[T[:, 0]]), axis=1)
        self.m, reach = m, .02 + .1*np.ptp(P, axis=0).max()
        # Half spread by size and half by triangle, because what matters is often small.
        pick = np.r_[rng.choice(len(T), 300, p=area/area.sum()), rng.choice(len(T), 300)]
        w = rng.dirichlet((1, 1, 1), len(pick))[:, :, None]
        N = (m['normal'][T[pick]]*w).sum(1); N /= np.linalg.norm(N, axis=1)[:, None] + 1e-9
        self.start, self.way, self.reach = (P[T[pick]]*w).sum(1) + N*reach, -N, reach*1.3
        self.was = self.seen(m['index'])

    def seen(self, I):
        from mathutils.bvhtree import BVHTree
        T = I.reshape(-1, 3); P, C = self.m['vertex'], self.m['color'][:, :3]
        tree = BVHTree.FromPolygons(P.tolist(), T.tolist(), all_triangles=True)
        out = np.full((len(self.start), 3), np.nan)
        for i, (a, d) in enumerate(zip(self.start.tolist(), self.way.tolist())):
            at, _, t, _ = tree.ray_cast(a, d, self.reach)
            if at is not None:
                a, b, c = P[T[t]]; q = np.array(at)
                n = np.cross(b-a, c-a); w = np.array([np.cross(c-b, q-b) @ n, np.cross(a-c, q-c) @ n, np.cross(b-a, q-a) @ n]) / max(n @ n, 1e-18)
                out[i] = np.clip(w, 0, 1) @ C[T[t]]
        return out

    def same(self, I, most=.015):
        off = np.abs(self.seen(I)-self.was).max(1); off = off[~np.isnan(off)]
        return len(off) == 0 or (off > .2).mean() < most


def ordered(I, many):
    """The same triangles in the order a graphics chip likes best."""
    if len(I) == 0:
        return I
    out = np.zeros(len(I), 'u4')
    optimizer.optimize_vertex_cache(out, np.ascontiguousarray(I), len(I), many)
    return out


def tidied(m):
    """Points that are the same become one, unused ones go, and the rest are put in the order they are used."""
    names = [n for n in m if n != 'index']
    rows = np.concatenate([np.round(m[n] * {'vertex': 1e4, 'normal': 100, 'color': 400}.get(n, 2e3)) for n in names], axis=1).astype('i8')
    first, back = np.unique(rows, axis=0, return_index=True, return_inverse=True)[1:]
    I = back.reshape(-1)[m['index'].ravel()]
    T = I.reshape(-1, 3); T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])]
    I = ordered(T.ravel().astype('u4'), len(first))
    used, at = np.unique(I, return_index=True)
    used = used[np.argsort(at)]
    new = np.zeros(len(first), 'u4'); new[used] = np.arange(len(used))
    out = {n: m[n][first][used] for n in names}
    out['index'] = new[I]
    return out


def finish(m, ease=1.0, most=.015, least=0, hold=None, lighten=True):
    """Arrays for the game from what improve() gave: a hair lighter, rounded so that they pack small, and with simpler copies.
    For trees and other great leafy things `ease` and `most` (how much of it may change colour) let those get much lighter, but not below `least` triangles.
    `hold` is given points and what they are made of, and says true for those that stay put in every copy.
    `lighten` false keeps every triangle, for models that were already brought down to a budget."""
    m = {n: np.asarray(a, 'u4' if n == 'index' else 'f8') for n, a in m.items()}
    m = {n: a for n, a in m.items() if n in ('vertex', 'normal', 'color', 'uv2', 'index') or np.any(a)}
    m['index'] = m['index'].ravel()
    m = tidied(m)
    size = float(np.ptp(m['vertex'], axis=0).max())
    lighter = simpler(m, min(.0015, .002*size)) if lighten else m['index']
    if len(lighter) < len(m['index'])*.95:
        m['index'] = lighter
        m = tidied(m)
    before = len(m['index'])
    copies = {}
    looks = Looks(m)
    for off in STEPS:
        if off > size*.4: break
        for less in (1, .5, .25):
            I = simpler(m, off*less, ease, least, hold)
            floor = before > least*3 + 9 and len(I) <= least*3 + 9    # Down to the least, however small the step.
            if not (0 < len(I) < before*.84 or least and floor): break
            if looks.same(I, most):
                copies['simpler %g' % off] = I; before = len(I)
                break
    m['vertex'] = np.round(m['vertex']*4096)/4096
    m['normal'] = np.round(m['normal']*512)/512
    m['color'] = np.round(m['color']*255)/255
    for n in ('uv', 'uv2', 'custom0', 'custom1'):
        if n in m: m[n] = np.round(m[n]*4096)/4096
    return m | copies


def signature(m):
    P, C = m['points'], m['colors'][:, :3]
    return np.r_[P.mean(0, dtype='f8'), C.mean(0, dtype='f8'), P.min(0), P.max(0)].astype('f4')


def file_of(m, recipe):
    """Points, corners, a few numbers in short (tag_of in look/better.gd reads them) and a mark of exactly what it was made from."""
    s = signature(m)
    tag = ''.join('%02x' % (int(np.floor(s[i]*(50 if i < 3 else 200)+.5)) & 255) for i in range(6))
    mark = hashlib.sha1(('%d %d ' % (recipe, COPIES)).encode())
    for n in sorted(m):
        a = m[n]
        mark.update(n.encode() + (np.round(a.astype('f8')*500).astype('i8').tobytes() if isinstance(a, np.ndarray) and a.dtype.kind == 'f' else a.tobytes() if isinstance(a, np.ndarray) else str(a).encode()))
    return '%d_%d_%s_%s' % (len(m['points']), len(m['indices']), tag, mark.hexdigest()[:10])


def work(job):
    from improve_meshes import improve
    file, m = job
    return finish(improve(m)) | {'file': file, 'sign': signature(m)}


if __name__ == '__main__':
    collected, out, store = sys.argv[1:4]
    recipe = int(re.search(r'^RECIPE = (\d+)', open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'improve_meshes.py')).read(), re.M)[1])
    began = time.time()
    wanted = {file_of(m, recipe): m for m in mesh_file.read(collected)}
    have = {f[:-4] for f in os.listdir(store) if f.endswith('.res')}
    made_in_code = {f for f in have if re.fullmatch(r'\d+_\d+_[0-9a-f]{12}_[0-9a-f]{10}', f)}
    for f in made_in_code - set(wanted): os.remove(os.path.join(store, f + '.res'))
    jobs = [(f, m) for f, m in wanted.items() if f not in have or 'all' in sys.argv[4:]]
    jobs.sort(key=lambda j: -len(j[1]['points']))
    if len(jobs) > 12:
        import multiprocessing
        with multiprocessing.get_context('spawn').Pool(min(os.cpu_count(), 8)) as pool:
            done = pool.map(work, jobs, chunksize=1)
    else:
        done = [work(j) for j in jobs]
    mesh_file.write(out, done)
    tris = lambda ms, n: sum(len(m[n]) for m in ms)//3
    print('%d models wanted, %d baked, %d old ones removed, in %d s. Triangles %d -> %d' % (len(wanted), len(done), len(made_in_code - set(wanted)), time.time()-began, tris([m for _, m in jobs], 'indices'), tris(done, 'index')))
