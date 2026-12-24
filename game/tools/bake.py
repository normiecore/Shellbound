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

COPIES = 2  # Raise this when a change in this file should rebuild every model.
STEPS = [.003, .005, .009, .015, .026, .045, .075, .13]  # Metres a simpler copy may be off. The same list is in look/join.gd.
ABSOLUTE, PRUNE = 4, 8
WIDE = 12   # Metres. What dresses a whole beach is this wide. Its simpler copies are only drawn from another place, so they may differ more.

# The package forgets to say what this one takes.
simplifier.lib.meshopt_simplifyWithAttributes.restype = c_size_t
simplifier.lib.meshopt_simplifyWithAttributes.argtypes = [POINTER(c_uint), POINTER(c_uint), c_size_t, POINTER(c_float), c_size_t, c_size_t, POINTER(c_float), c_size_t, POINTER(c_float), c_size_t, POINTER(c_ubyte), c_size_t, c_float, c_uint, POINTER(c_float)]


def simpler(m, off, ease=1.0, least=0, hold=None, paint=None):
    """The corners of a lighter copy that is nowhere more than `off` metres out. A clear change of colour, or of the way a
    surface faces, counts as being out of place too, so stripes, faces and the shine on the glaze stay. `ease` below 1 makes less of those,
    and `paint` says how much to make of colour alone."""
    P = m['vertex'].astype('f4')
    size = max(float(np.ptp(P, axis=0).max()), 1e-3)
    look = np.c_[m['normal'], m['color'], np.clip(m['uv2'], -3, 1)].astype('f4')
    weight = np.array([max(.03, off*4)]*3 + [max(.12, off*10)]*3 + [max(.05, off*5)] + [.3, max(.1, off*5)]) / size
    if 'custom0' in m:                              # What it is made of, so that borders stay, and how hollow the place is.
        look = np.c_[look, m['custom0'].astype('f4')]; weight = np.r_[weight, [1/size, .08/size]]
    weight = weight * ease
    if paint: weight[3:6] *= paint/ease
    if 'custom1' in m:
        look = np.c_[look, m['custom1'].astype('f4')]; weight = np.r_[weight, [1/size]*2]
    I = m['index'].astype('u4').ravel(); back = None
    if ease < 1:    # Seams in how the picture is laid would hold points in place. For these they give way.
        made = m['custom0'][:, :1] if 'custom0' in m else np.zeros((len(P), 1))
        _, first, back = np.unique(np.c_[np.round(P*2e3), made*64, np.round(m['color'][:, :3]*12) if paint else made].astype('i8'), axis=0, return_index=True, return_inverse=True); back = back.reshape(-1)
        P_, I = P[first], back[I].astype('u4'); look_ = np.zeros((len(first), look.shape[1])); np.add.at(look_, back, look); look_ /= np.bincount(back)[:, None]
        T = I.reshape(-1, 3); I = np.ascontiguousarray(T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])].ravel())
    else: P_, look_ = P, look
    lock = None if hold is None else np.ascontiguousarray(np.asarray(hold(P_, (m['custom0'][:, 0] if ease == 1 else m['custom0'][first, 0]) if 'custom0' in m else np.zeros(len(P_))), 'u1'))
    out = np.zeros(len(I), 'u4')
    n = simplifier.simplify_with_attributes(out, I, P_, look_.astype('f4'), weight.astype('f4'), vertex_lock=lock, target_index_count=int(least)*3, target_error=float(off), options=ABSOLUTE | PRUNE)
    return ordered(out[:n] if back is None else unwelded(out[:n], back, m), len(P))


SHADE, SHADE_OFF = 2000, .045  # Models with more triangles than this get one more copy, so far off or 1.5% of their size, to throw their shadow with.
LEAFY_OFF = .13             # The same for trees that sink out of the way.


def shade(m, copies):
    """The corners of a copy that only has the right outline, for a large model's shadow. None if a simpler copy does as well."""
    P = m['vertex'].astype('f4'); I = np.ascontiguousarray(m['index']).astype('u4').ravel()
    if len(I) <= SHADE*3: return None
    first, back = np.unique(np.round(P*2e3).astype('i8'), axis=0, return_index=True, return_inverse=True)[1:]; back = back.reshape(-1)
    T = back[I].reshape(-1, 3); T = np.ascontiguousarray(T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 0] != T[:, 2])].ravel().astype('u4'))
    # What sinks together moves together, so a corner may only be traded for one with the same foot.
    look = m['custom1'][first].astype('f4') if 'custom1' in m else np.zeros((len(first), 1), 'f4')
    off = LEAFY_OFF if 'custom1' in m else SHADE_OFF    # Under a tree there is nothing but dapples.
    out = np.zeros(len(T), 'u4')
    n = simplifier.simplify_with_attributes(out, T, P[first], look, np.full(look.shape[1], 10., 'f4'), vertex_lock=None, target_index_count=0, target_error=min(off, .015*float(np.ptp(P, axis=0).max())), options=ABSOLUTE | PRUNE)
    I = ordered(first[out[:n]].astype('u4'), len(P))
    best = min([len(c) for k, c in copies.items() if float(k.split()[1]) <= SHADE_OFF] + [len(m['index'].ravel())])
    return I if 0 < len(I) < best*.75 else None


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
    """Whether a copy looks like the model itself from the distance where it takes over. Some hundreds of glances are aimed at
    places on both, from all round. What a glance meets in one (nothing, or a colour and a slope) must be met in the other
    within one dot of the same place. So a torn roof, a swallowed hat band or a sliver between two legs is caught."""

    def __init__(self, m):
        self.m = m
        self.whole = self.tree(m['index'])
        self.aims = self.aim(m['index'], 400)

    def tree(self, I):
        from mathutils.bvhtree import BVHTree
        T = I.reshape(-1, 3).astype('i8')
        return BVHTree.FromPolygons(self.m['vertex'].tolist(), T.tolist(), all_triangles=True), T

    def aim(self, I, many):
        """Where glances start and which way they go. Half are spread by size and half by triangle: what matters is often small."""
        rng = np.random.default_rng(1)
        T = I.reshape(-1, 3); P = self.m['vertex']
        area = np.linalg.norm(np.cross(P[T[:, 1]]-P[T[:, 0]], P[T[:, 2]]-P[T[:, 0]]), axis=1) + 1e-12
        pick = np.r_[rng.choice(len(T), many//2, p=area/area.sum()), rng.choice(len(T), many//2)]
        w = rng.dirichlet((1, 1, 1), many)[:, :, None]
        way = rng.normal(size=(many, 3)); way[:, 1] = np.abs(way[:, 1])*.8; way /= np.linalg.norm(way, axis=1)[:, None]  # Seldom from below.
        far = 2*np.linalg.norm(np.ptp(P, axis=0)) + .1
        return (P[T[pick]]*w).sum(1) + way*far, -way, far*2

    def meet(self, tree, aims, dot):
        """For each glance and four beside it: colour and slope of what it meets, or zeros."""
        start, way, far = aims
        side = np.cross(way, (.36, .48, .8)); side /= np.linalg.norm(side, axis=1)[:, None]; up = np.cross(way, side)
        starts = np.stack([start] + [start + d*dot for d in (side, -side, up, -up)], 1).reshape(-1, 3)
        ways = np.repeat(way, 5, 0)
        bvh, T = tree
        at = np.zeros((len(starts), 3)); tri = np.full(len(starts), -1)
        for i, (a, d) in enumerate(zip(starts.tolist(), ways.tolist())):
            hit = bvh.ray_cast(a, d, far)
            if hit[0] is not None: at[i] = hit[0]; tri[i] = hit[2]
        P, V = self.m['vertex'], T[tri]
        a, b, c = P[V[:, 0]], P[V[:, 1]], P[V[:, 2]]
        n = np.cross(b-a, c-a); size = np.maximum((n*n).sum(1), 1e-18)
        w = np.stack([(np.cross(c-b, at-b)*n).sum(1), (np.cross(a-c, at-c)*n).sum(1), (np.cross(b-a, at-a)*n).sum(1)], 1)/size[:, None]
        w = np.clip(w, 0, 1)[:, :, None]
        seen = np.c_[(self.m['color'][V][:, :, :3]*w).sum(1)/.2, (self.m['normal'][V]*w).sum(1)/.8]
        seen[tri < 0] = -100
        return seen.reshape(-1, 5, 6)

    def same(self, I, dot, most=.012):
        copy = self.tree(I)
        for aims, one, other in ((self.aims, self.whole, copy), (self.aim(I, 200), copy, self.whole)):
            a, b = self.meet(one, aims, dot), self.meet(other, aims, dot)
            gap = np.abs(b-a[:, :1])
            alike = (np.maximum(gap[:, :, :3].max(2), np.linalg.norm(gap[:, :, 3:], axis=2)) < 1).any(1)
            if (~alike).mean() > most: return False
        return True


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


def finish(m, ease=1.0, most=.012, least=0, hold=None, lighten=True, budget=0):
    """Arrays for the game from what improve() gave: a hair lighter, rounded so that they pack small, and with simpler copies.
    For trees and other great leafy things `ease` and `most` (how much of it may look different) let those get much lighter, but not below `least` triangles.
    `hold` is given points and what they are made of, and says true for those that stay put in every copy.
    `lighten` false keeps every triangle, for models that were already brought down to a budget.
    `budget` is how many triangles the finest copy may have: it gives up its smallest roundings until it fits."""
    m = {n: np.asarray(a, 'u4' if n == 'index' else 'f8') for n, a in m.items()}
    m = {n: a for n, a in m.items() if n in ('vertex', 'normal', 'color', 'uv2', 'index') or np.any(a)}
    m['index'] = m['index'].ravel()
    m = tidied(m)
    size = float(np.ptp(m['vertex'], axis=0).max())
    lighter = simpler(m, min(.0015, .002*size)) if lighten else m['index']
    if len(lighter) < len(m['index'])*.95:
        m['index'] = lighter
        m = tidied(m)
    off = min(.0015, .002*size)
    while budget and len(m['index']) > budget*3 and off < size*.03:
        off *= 1.3
        I = simpler(m, off, 1.0, budget*.9)
        if len(I) < len(m['index']): m['index'] = I; m = tidied(m)
    before = len(m['index'])
    copies = {}
    looks = Looks(m)
    for off in STEPS:
        if off > size*.4: break
        for less in (1, .5, .25):
            I = simpler(m, off*less, ease, least, hold)
            floor = before > least*3 + 9 and len(I) <= least*3 + 9    # Down to the least, however small the step.
            if not (0 < len(I) < before*.84 or least and floor): break
            if looks.same(I, off, most):
                copies['simpler %g' % off] = I; before = len(I)
                break
    rough = shade(m, copies)
    if rough is not None: copies['shade'] = rough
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
    wide = WIDE < float(np.ptp(m['points'], axis=0).max()) < 100
    return finish(improve(m), **(dict(ease=.5, most=.1) if wide else {}), budget=m.get('most', 0)) | {'file': file, 'sign': signature(m)}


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
