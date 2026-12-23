"""Rounds the game's meshes and stores in them what the paint needs (pip install bpy numpy).
improve_meshes.py IN OUT, where IN comes from tests/collect.gd.
Boxes get soft edges, coarse round shapes get one smoother step, thin leaves stay as they are. Then for every point:
how open it is to the sky (square root) goes into the colour's alpha, and how hollow the place is goes beside the number
of what it is made of. Above 0 glaze gathers there, below 0 it is an edge where glaze runs thin."""
import sys, struct, time, numpy as np

_rays = np.random.default_rng(1).normal(size=(56, 3))
_rays /= np.linalg.norm(_rays, axis=1)[:, None]


def unit(a):
    return a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-20)


def same_place(p, step=2e3):
    """For each point the number of its place, so that points at one place can be found."""
    return np.unique(np.round(p * step).astype('i8'), axis=0, return_inverse=True)[1].reshape(-1)


def pieces(place, tri):
    """For each triangle the number of the separate piece it belongs to."""
    root = np.arange(place.max() + 1); f = place[tri]
    for _ in range(200):
        low = root[f].min(1); new = root.copy(); np.minimum.at(new, f.ravel(), np.repeat(low, 3)); new = new[new]
        if (new == root).all(): break
        root = new
    return root[f[:, 0]]


def flat(p, f):
    return np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])


def corner_normals(p, place, f, crease=.58):
    """A normal for each corner of each triangle: smooth, except across folds sharper than `crease` (a cosine)."""
    big = flat(p, f); n = unit(big); at = place[f].ravel(); who = np.repeat(np.arange(len(f)), 3)
    order = np.argsort(at, kind='stable'); at_, who_ = at[order], who[order]
    start = np.searchsorted(at_, at); count = np.searchsorted(at_, at, 'right') - start
    mine = np.repeat(np.arange(len(at)), count); off = np.arange(count.sum()) - np.repeat(np.cumsum(count) - count, count)
    other = who_[np.repeat(start, count) + off]
    keep = (n[who[mine]] * n[other]).sum(1) > crease
    out = np.zeros((len(at), 3)); np.add.at(out, mine[keep], big[other[keep]])
    bad = np.linalg.norm(out, axis=1) < 1e-12; out[bad] = n[who[bad]]
    return unit(out).reshape(-1, 3, 3)


def rounder(p, a, f):
    """Each triangle becomes four, with the new points pushed out onto the curve the normals describe."""
    place = same_place(p); n = corner_normals(p, place, f)
    q = p[f].astype('f8'); d = a[f].astype('f8')
    def between(i, j):
        m = (q[:, i] + q[:, j]) / 2
        push = sum(((m - q[:, k]) * n[:, k]).sum(1)[:, None] * n[:, k] for k in (i, j))
        return m - .25 * push, (d[:, i] + d[:, j]) / 2
    # The push must not depend on which triangle asks, or cracks open where a fold ends: one answer for each pair of places.
    mids = [between(0, 1), between(1, 2), between(2, 0)]
    pairs = np.concatenate([np.sort(place[f[:, [i, j]]], axis=1) for i, j in ((0, 1), (1, 2), (2, 0))])
    which = np.unique(pairs, axis=0, return_inverse=True)[1].reshape(-1)
    where = np.concatenate([m[0] for m in mids]); total = np.zeros((which.max() + 1, 3)); many = np.bincount(which)
    np.add.at(total, which, where); where = (total / many[:, None])[which].reshape(3, -1, 3)
    corners = [(q[:, 0], d[:, 0]), (q[:, 1], d[:, 1]), (q[:, 2], d[:, 2])] + [(where[i], mids[i][1]) for i in range(3)]
    tris = [(0, 3, 5), (3, 1, 4), (5, 4, 2), (3, 4, 5)]
    pp = np.concatenate([np.stack([corners[i][0] for i in t], 1) for t in tris]).reshape(-1, 3)
    aa = np.concatenate([np.stack([corners[i][1] for i in t], 1) for t in tris]).reshape(-1, a.shape[1])
    ff = np.arange(len(pp)).reshape(-1, 3)
    nn = corner_normals(pp, same_place(pp, 1e4), ff).reshape(-1, 3)
    return pp, nn, aa, ff


def soft_box(p, a, f):
    """A box with its edges taken off. Flat sides keep flat normals next to the edge, so only the edge looks round.
    The last number of `a` becomes -1 along the taken-off edges."""
    place = same_place(p); mid = p.mean(0)
    n = unit(flat(p, f)); n *= np.sign((n * (p[f].mean(1) - mid)).sum(1))[:, None]
    # Put the twelve triangles back together as six sides.
    sides = []; left = list(range(12))
    while left:
        i = left.pop(0); best = max(left, key=lambda j: n[i] @ n[j] + (len(set(place[f[i]]) & set(place[f[j]])) == 2)); left.remove(best)
        own = {}
        for k in list(f[i]) + list(f[best]): own.setdefault(place[k], k)
        if len(own) != 4: return None
        c = p[list(own.values())].mean(0); u = unit(p[next(iter(own.values()))] - c); m = unit(n[i] + n[best]); w = np.cross(m, u)
        ring = sorted(own, key=lambda k: np.arctan2((p[own[k]] - c) @ w, (p[own[k]] - c) @ u))
        sides.append((ring, own, m))
    at = {k: p[np.argmax(place == k)].astype('f8') for k in range(8)}
    short = min(np.linalg.norm(at[r[i]] - at[r[i - 1]]) for r, _, _ in sides for i in range(4)); w = min(short * .22, .05)
    P, N, A, F = [], [], [], []; inner = {}; spread = {}
    def put(q, m, d):
        P.append(q); N.append(m); A.append(d); return len(P) - 1
    for s, (ring, own, m) in enumerate(sides):
        uvs = np.array([a[own[k]] for k in ring], 'f8'); q = np.array([at[k] for k in ring]); ids = []
        for i in range(4):
            to, fro = q[(i + 1) % 4] - q[i], q[i - 1] - q[i]; tu, fu = uvs[(i + 1) % 4] - uvs[i], uvs[i - 1] - uvs[i]
            x, y = w / np.linalg.norm(to), w / np.linalg.norm(fro)
            inner[s, ring[i]] = (q[i] + to * x + fro * y, uvs[i] + tu * x + fu * y)
            spread[s, ring[i], ring[(i + 1) % 4]] = -fu * y * 1.3    # over that edge, the picture goes on as it was
            spread[s, ring[i], ring[i - 1]] = -tu * x * 1.3
            ids.append(put(inner[s, ring[i]][0], m, inner[s, ring[i]][1]))
        F += [(ids[0], ids[1], ids[2]), (ids[0], ids[2], ids[3])]
    thin = np.zeros(a.shape[1]); thin[-1] = -1
    for s, (ring, own, m) in enumerate(sides):
        for i in range(4):
            k, l = ring[i], ring[(i + 1) % 4]
            for t, (ring2, own2, m2) in enumerate(sides):
                if t > s and k in own2 and l in own2:
                    ids = [put(inner[s, k][0], m, inner[s, k][1] + thin), put(inner[s, l][0], m, inner[s, l][1] + thin),
                        put(inner[t, l][0], m2, inner[s, l][1] + spread[s, l, k] + thin), put(inner[t, k][0], m2, inner[s, k][1] + spread[s, k, l] + thin)]
                    F += [(ids[0], ids[1], ids[2]), (ids[0], ids[2], ids[3])]
    for k in range(8):
        own = [s for s in range(6) if (s, k) in inner]
        if len(own) != 3: return None
        F.append([put(inner[s, k][0], sides[s][2], inner[own[0], k][1] + thin) for s in own])
    P, N, A, F = np.array(P), np.array(N), np.array(A), np.array(F)
    turn = (flat(P, F) * (P[F].mean(1) - mid)).sum(1) < 0; F[turn] = F[turn][:, ::-1]
    # Straight at the side, tilted along the taken-off edge.
    thin_ = A[:, -1] <= -.99
    N[thin_] = unit(N[thin_] + .35 * unit(P[thin_] - mid))
    return P, N, A, F


def openness(V, N, F, size):
    """How open each point is to the sky all round, and how closed in right beside it."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons(V.tolist(), F.tolist()); reach = max(size * .35, .5); lift = .004 * max(size, .5) ** .5; near = min(max(size * .09, .04), .4)
    key = np.unique(np.round(np.c_[V * 1e3, N * 40]).astype('i8'), axis=0, return_index=True, return_inverse=True)
    first, back = key[1], key[2].reshape(-1); facing = N[first] @ _rays.T; out = np.ones(len(first)); shut = np.zeros(len(first))
    rays = [[Vector(r), Vector(-r)] for r in _rays]; cast = tree.ray_cast
    for i, k in enumerate(first):
        o = Vector(V[k] + N[k] * lift); total = hit = close = 0.0
        for c, r in zip(facing[i].tolist(), rays):
            if -.05 < c < .05: continue
            if c < 0: r = r[1]; c = -c
            else: r = r[0]
            total += c; far = cast(o, r, reach)[3]
            if far is not None:
                hit += c * (1 - .5 * far / reach)
                if far < near: close += c * (1 - far / near)
        out[i] = max(0, 1 - hit / max(total, 1e-6)) ** .5; shut[i] = close / max(total, 1e-6)
    return out[back], shut[back]


def bulge(V, N, F, size):
    """How much the surface bends out (above 0) or in (below 0) at each point, whatever the size of the thing."""
    place = same_place(V); e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); d = V[e[:, 1]] - V[e[:, 0]]
    k = ((N[e[:, 1]] - N[e[:, 0]]) * d).sum(1) / np.maximum((d * d).sum(1), 1e-10)
    total = np.zeros(place.max() + 1); many = total.copy() + 1e-9
    for i in (0, 1): np.add.at(total, place[e[:, i]], k); np.add.at(many, place[e[:, i]], 1)
    return (total / many)[place] * min(max(size * .05, .012), .12)


def improve(P, N, C, X, U, S, A, I, distant=False):
    """One mesh: points, normals, colours, sway and glow, picture coordinates, stuffs, anchors (or none) and triangles.
    Returns the same with colour's alpha and a (stuff, hollow) pair filled in."""
    I = I.reshape(-1, 3); anchored = A is not None and len(A) == len(P)
    D = np.c_[C[:, :3], X, A if anchored else np.zeros((len(P), 2)), U, S, np.zeros(len(P))].astype('f8')
    place = same_place(P); part = pieces(place, I); size = np.ptp(P, axis=0).max(); ground = size > 60
    V, NN, DD, FF = [], [], [], []; base = 0
    for r in np.unique(part):
        f = I[part == r]; used, f = np.unique(f, return_inverse=True); f = f.reshape(-1, 3); p, n, a = P[used].astype('f8'), N[used], D[used]
        area = np.linalg.norm(flat(p, f), axis=1).sum() / 2; mid = p.mean(0)
        vol = abs(np.einsum('ij,ij->i', np.cross(p[f[:, 1]] - mid, p[f[:, 2]] - mid), p[f[:, 0]] - mid).sum()) / 6
        thin = len(f) <= 6 or ground or 2 * vol / max(area, 1e-9) < .035    # string, twigs and posts are fine as they are
        box = len(np.unique(place[used])) == 8 and len(f) == 12
        curve = 2.5 * vol / max(area, 1e-9); sag = area / max(len(f), 1) * 2.3 / 8 / max(curve, .02)    # how far a flat side misses the true curve
        coarse = not box and not thin and 20 < len(f) < 420 and sag > .008 * max(1, size / 3)
        new = None
        if not distant and box: new = soft_box(p, a, f)
        if not distant and coarse:
            new = rounder(p, a, f); q, m, d, g = new
            if (flat(p, f) * n[f].mean(1)).sum() * (flat(q, g) * m[g].mean(1)).sum() < 0: m = -m
            if (m * (q - q.mean(0))).sum() * (n * (p - mid)).sum() < 0: m = -m; g = g[:, ::-1]
            new = q, m, d, g
        if new: p, n, a, f = new
        V.append(p); NN.append(n); DD.append(a); FF.append(f + base); base += len(p)
    V, NN, DD, FF = map(np.concatenate, (V, NN, DD, FF))
    # Corners that are alike in everything share one point again.
    key = np.round(np.c_[V * 1e4, NN * 60, DD * 500]).astype('i8'); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    V, NN, DD, FF = V[first], unit(NN[first]), DD[first], back.reshape(-1)[FF]
    FF = FF[(FF[:, 0] != FF[:, 1]) & (FF[:, 1] != FF[:, 2]) & (FF[:, 2] != FF[:, 0])]
    sky = np.ones(len(V)); hollow = np.zeros(len(V))
    if not ground and len(FF) > 8:
        sky, shut = openness(V, NN, FF, size); bend = bulge(V, NN, FF, size)
        e = np.concatenate([FF[:, [0, 1]], FF[:, [1, 2]], FF[:, [2, 0]]])
        def soften(x):
            total = x.copy(); many = np.ones(len(V)); np.add.at(total, e[:, 0], x[e[:, 1]]); np.add.at(many, e[:, 0], 1); return total / many
        sky = np.clip(soften(sky), .18, 1); shut = soften(shut)
        edge = np.where(DD[:, -1] < -.5, 1, np.clip((bend - .22) / .8, 0, 1))
        hollow = np.clip(shut * .9 + np.clip(-bend, 0, .6) * .5, 0, .45) - edge * .3 * (1 - np.clip(shut * 2, 0, 1))
    out = {'points': V, 'normals': NN, 'colors': np.c_[DD[:, :3], sky], 'extras': DD[:, 3:5], 'uvs': DD[:, 7:9], 'made': np.c_[np.round(DD[:, 9]), hollow], 'triangles': FF}
    if anchored: out['anchors'] = DD[:, 5:7]
    return out


def _one(m):
    return improve(*m)


def main(source, goal):
    raw = open(source, 'rb').read(); at = 0
    def take(n, t):
        nonlocal at
        a = np.frombuffer(raw, t, n, at); at += a.nbytes; return a
    count = take(1, 'u4')[0]; begun = time.time(); all_ = []
    for _ in range(count):
        nv, ni, nu, distant = take(4, 'u4')
        all_.append([take(nv * 3, 'f4').reshape(-1, 3), take(nv * 3, 'f4').reshape(-1, 3), take(nv * 4, 'f4').reshape(-1, 4), take(nv * 2, 'f4').reshape(-1, 2),
            take(nv * 2, 'f4').reshape(-1, 2), take(nv, 'f4'), take(nu * 2, 'f4').reshape(-1, 2) if nu else None, take(ni, 'i4'), bool(distant)])
    import multiprocessing as mp
    order = sorted(range(count), key=lambda i: -len(all_[i][0]))
    with mp.Pool() as pool: done = dict(zip(order, pool.imap(_one, [all_[i] for i in order], 4)))
    was = now = many = 0
    with open(goal, 'wb') as out:
        out.write(struct.pack('I', count))
        for i, (P, _, C, _, _, _, A, I, _) in enumerate(all_):
            m = done[i]; was += len(I) // 3; now += len(m['triangles']); many += len(m['points'])
            out.write(struct.pack('IIIII', len(m['points']), m['triangles'].size, 1 if 'anchors' in m else 0, len(P), len(I)))
            out.write(np.r_[P.mean(0), C[:, :3].mean(0), P.min(0), P.max(0)].astype('f4').tobytes())
            for k in ('points', 'normals', 'colors', 'extras', 'uvs', 'made') + (('anchors',) if 'anchors' in m else ()): out.write(np.ascontiguousarray(m[k]).astype('f4').tobytes())
            out.write(m['triangles'].astype('i4').tobytes())
    print(count, 'meshes', was, '->', now, 'triangles,', many, 'points', round(time.time() - begun), 's')


if __name__ == '__main__':
    main(*sys.argv[1:3])
