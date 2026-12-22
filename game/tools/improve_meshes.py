"""Rounds the game's meshes and stores soft light in them, with Blender (pip install bpy).
improve_meshes.py IN OUT, where IN comes from tests/collect.gd. Boxes get soft edges, coarse round shapes get one
smoother step, thin leaves stay as they are. Colour alpha becomes how open each point is to the sky (square root)."""
import sys, struct, time, bpy, bmesh, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
raw = open(sys.argv[1], 'rb').read(); at = 0
def take(n, t):
    global at
    a = np.frombuffer(raw, t, n, at); at += a.nbytes; return a
count = take(1, 'u4')[0]; out = open(sys.argv[2], 'wb'); out.write(struct.pack('I', count))
rng = np.random.default_rng(1); d = rng.normal(size=(56, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; RAYS = [Vector(x) for x in d]
was = now = 0; T = time.time()
for m in range(count):
    nv, ni, nu, distant = take(4, 'u4')
    P = take(nv*3, 'f4').reshape(-1, 3); N = take(nv*3, 'f4').reshape(-1, 3); C = take(nv*4, 'f4').reshape(-1, 4); X = take(nv*2, 'f4').reshape(-1, 2); U = take(nu*2, 'f4').reshape(-1, 2) if nu else np.zeros((nv, 2), 'f4'); I = take(ni, 'i4').reshape(-1, 3)
    if nu != nv: nu, U = 0, np.zeros((nv, 2), 'f4')
    D = np.c_[C[:, :3], X, U]                       # carried along: colour, sway and glow, place it belongs to
    # parts: triangles joined through points at the same place
    key = np.unique(np.round(P*2e3).astype('i8'), axis=0, return_inverse=True)[1].reshape(-1)
    root = np.arange(key.max()+1)
    F = key[I]
    for _ in range(200):
        low = root[F].min(1); new = root.copy(); np.minimum.at(new, F.ravel(), np.repeat(low, 3)); new = new[new]
        if (new == root).all(): break
        root = new
    part = root[F[:, 0]]; V, NN, DD, FF = [], [], [], []; base = 0
    size_all = np.ptp(P, axis=0).max()
    ground = size_all > 60
    for r in np.unique(part):
        f = I[part == r]; used, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); p, n, a = P[used], N[used], D[used]
        k = key[used]; welded = len(np.unique(k)); span = np.ptp(p, axis=0); thin = len(f) <= 6 or ground
        area = np.linalg.norm(np.cross(p[f[:, 1]]-p[f[:, 0]], p[f[:, 2]]-p[f[:, 0]]), axis=1).sum()/2
        box = welded == 8 and len(f) == 12
        mid = p.mean(0); vol = abs(np.einsum('ij,ij->i', np.cross(p[f[:, 1]]-mid, p[f[:, 2]]-mid), p[f[:, 0]]-mid).sum())/6
        thin = thin or 2*vol/max(area, 1e-9) < .035                  # string, twigs and posts are fine as they are
        round_ = 2.5*vol/max(area, 1e-9); sag = area/max(len(f), 1)*2.3/8/max(round_, .02)   # how far a flat side misses the true curve
        coarse = (not box) and (not thin) and 20 < len(f) < 420 and sag > .008*max(1, size_all/3)
        if (box or coarse) and not distant:
            b = bmesh.new(); _, first, at_ = np.unique(k, return_index=True, return_inverse=True); at_ = at_.reshape(-1); q = p[first]
            layers = [b.verts.layers.float.new('a%d' % i) for i in range(7)]; vs = []
            for i in range(len(q)):
                v = b.verts.new(q[i]); vs.append(v)
                for j, l in enumerate(layers): v[l] = float(a[first[i], j])
            for t in at_[f]:
                if len(set(t)) == 3:
                    try: b.faces.new([vs[i] for i in t]).smooth = True
                    except ValueError: pass
            if box:
                bmesh.ops.dissolve_limit(b, angle_limit=.06, verts=b.verts, edges=b.edges)
                w = min(np.linalg.norm(e.verts[0].co-e.verts[1].co) for e in b.edges)*.22
                bmesh.ops.bevel(b, geom=list(b.edges), offset=min(w, .05), segments=1, profile=.5, affect='EDGES', clamp_overlap=True)
            else:
                b.normal_update(); sharp = [e for e in b.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .95]
                if sharp: bmesh.ops.split_edges(b, edges=sharp)      # ends of tubes stay ends
                b.normal_update(); bmesh.ops.subdivide_edges(b, edges=b.edges, cuts=1, use_grid_fill=True, smooth=1.0)
            for x in b.faces: x.smooth = True
            bmesh.ops.triangulate(b, faces=b.faces); 
            b.verts.index_update(); b.normal_update()
            if box:                                      # keep the flat sides flat, so only the edges look round
                nn = np.zeros((len(b.verts), 3))
                for x in b.faces:
                    for v in x.verts: nn[v.index] += np.array(x.normal)*x.calc_area()**2
                nn /= np.linalg.norm(nn, axis=1)[:, None]+1e-12
            else: nn = np.array([v.normal for v in b.verts])
            pp = np.array([v.co for v in b.verts]); aa = np.array([[v[l] for l in layers] for v in b.verts]); ff = np.array([[v.index for v in x.verts] for x in b.faces]); b.free()
            if len(ff):
                # same outward side as the original
                c0 = np.einsum('ij,ij->i', np.cross(p[f[:, 1]]-p[f[:, 0]], p[f[:, 2]]-p[f[:, 0]]), n[f].mean(1)).sum()
                c1 = np.einsum('ij,ij->i', np.cross(pp[ff[:, 1]]-pp[ff[:, 0]], pp[ff[:, 2]]-pp[ff[:, 0]]), nn[ff].mean(1)).sum()
                if np.dot(nn.sum(0)*0+1, np.ones(3)) and np.einsum('ij,ij->i', nn, pp-pp.mean(0)).sum()*np.einsum('ij,ij->i', n, p-p.mean(0)).sum() < 0: nn = -nn; c1 = -c1
                if c0*c1 < 0: ff = ff[:, ::-1]
                p, n, a, f = pp, nn, aa, ff
        V.append(p); NN.append(n); DD.append(a); FF.append(f+base); base += len(p)
    V, NN, DD, FF = map(np.concatenate, (V, NN, DD, FF)); was += len(I); now += len(FF)
    open_ = np.ones(len(V))
    if not ground and len(FF) > 8:
        tree = BVHTree.FromPolygons(V.tolist(), FF.tolist()); reach = max(size_all*.35, .5); lift = .004*max(size_all, .5)**.5
        for i in range(len(V)):
            n = Vector(NN[i]); o = Vector(V[i])+n*lift; total = hit = 0.0
            for r in RAYS:
                c = r.dot(n)
                if c <= 0.05: r = -r; c = -c
                if c <= 0.05: continue
                total += c; h = tree.ray_cast(o, r, reach)
                if h[0] is not None: hit += c*(1-.5*h[3]/reach)
            open_[i] = np.sqrt(max(0, 1-hit/max(total, 1e-6)))
        e = np.concatenate([FF[:, [0, 1]], FF[:, [1, 2]], FF[:, [2, 0]]]); s = open_.copy(); c = np.ones(len(V))   # soften between neighbours
        np.add.at(s, e[:, 0], open_[e[:, 1]]); np.add.at(c, e[:, 0], 1); open_ = np.clip(s/c, .18, 1)
    out.write(struct.pack('III', len(V), len(FF)*3, nu)); out.write(struct.pack('II', nv, ni))
    out.write(np.r_[P.mean(0), C[:, :3].mean(0), P.min(0), P.max(0)].astype('f4').tobytes())
    out.write(V.astype('f4').tobytes()); out.write(NN.astype('f4').tobytes()); out.write(np.c_[DD[:, :3], open_].astype('f4').tobytes()); out.write(DD[:, 3:5].astype('f4').tobytes())
    if nu: out.write(DD[:, 5:7].astype('f4').tobytes())
    out.write(FF.astype('i4').tobytes())
print(count, 'meshes', was, '->', now, 'triangles', round(time.time()-T), 's')
