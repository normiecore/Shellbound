"""Sculpts the clouds, with Blender (pip install bpy). Run from the top of the repository:
    make_clouds.py game/look/tex/clouds.png /tmp/clouds.bin
    godot --headless --path game --import
    godot --headless --path game -s res://tools/store_clouds.gd -- /tmp/clouds.bin

The camera is always in the middle of the sky and the clouds only ever go round it, so each is seen from one side for
ever. So a cloud is sculpted in full, as a heap of balls melted into one skin, and then pressed flat like a relief: the
picture keeps which way its surface faces (red, green) and how open it is to the sky (blue), and the mesh is only its outline, cut close. The light is worked out while the game runs."""
import hashlib, os, pickle, struct, subprocess, sys, tempfile
import bpy, bmesh, numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon
from scipy import ndimage
from PIL import Image

SHEET = (2048, 1024)
# name: shape, chance, points across, seen from how many degrees below
SHAPES = {
    "bank_a": ("bank", 11, 620, 9), "bank_b": ("bank", 24, 620, 9), "tower_a": ("tower", 33, 520, 9), "tower_b": ("tower", 47, 480, 9),
    "range_a": ("range", 154, 660, 4), "range_b": ("range", 163, 660, 4),
    "heap_a": ("heap", 52, 440, 5), "heap_b": ("heap", 61, 440, 5), "puff": ("puff", 80, 260, 5),
    "long_a": ("long", 93, 440, 3), "long_b": ("long", 102, 440, 3), "long_c": ("long", 117, 380, 3),
    "raft_a": ("raft", 121, 480, 78), "raft_b": ("raft", 138, 480, 78), "raft_c": ("raft", 143, 480, 78),
}
# How far off each ring stands. Clouds that come with the weather stand a little behind, so that none cuts into another.
R = {"low": 850.0, "mid": 770.0, "high": 700.0, "mid2": 805.0, "high2": 745.0, "bar": 830.0}
# How fast each ring goes round, against the lowest. A ring keeps together, so its groups and gaps stay as they are laid out here.
PACE = {"low": 1.0, "mid": 1.35, "high": 1.9, "mid2": 1.35, "high2": 1.9, "bar": 0.0}
# ring, shape (- in front: the other way round), degrees round, degrees up, degrees wide, cloudiness at which it begins to grow (0: always there), lean
CLOUDS = [
    # Low over the sea, where the player looks from the shore: long ranges far off with nearer heaps and thin ones before them,
    # in fleets, with a stretch of open sky after each.
    ("low", "range_a", 8, 1.9, 17.0, 0, 0), ("low", "heap_a", 21, 3.7, 9.5, 0, 0), ("low", "-long_b", 30, 7.6, 8.0, 0, 0),
    ("low", "-puff", 36, 1.3, 5.0, 0, 0), ("low", "-heap_b", 53, 2.9, 11.0, 0, 0), ("low", "long_c", 64, 1.3, 10.0, 0, 0),
    ("low", "-range_b", 83, 1.9, 18.0, 0, 0), ("low", "puff", 95, 6.6, 5.6, 0, 0), ("low", "long_a", 106, 2.7, 10.0, 0, 0),
    ("low", "bank_b", 126, 3.3, 13.0, 0, 0), ("low", "-puff", 138, 1.3, 5.4, 0, 0), ("low", "-range_a", 155, 1.9, 16.0, 0, 0),
    ("low", "-long_c", 163, 7.0, 7.6, 0, 0), ("low", "heap_b", 176, 3.1, 10.5, 0, 0), ("low", "long_b", 195, 2.1, 11.0, 0, 0),
    ("low", "-bank_a", 211, 3.1, 14.0, 0, 0), ("low", "puff", 223, 7.4, 5.0, 0, 0), ("low", "range_b", 234, 1.9, 16.0, 0, 0),
    ("low", "-heap_a", 252, 3.7, 10.0, 0, 0), ("low", "-long_a", 268, 1.9, 11.0, 0, 0), ("low", "puff", 277, 4.1, 6.0, 0, 0),
    ("low", "range_a", 292, 1.9, 17.0, 0, 0), ("low", "long_c", 304, 7.2, 8.0, 0, 0), ("low", "-tower_b", 318, 3.7, 10.0, 0, 0),
    ("low", "-puff", 328, 1.5, 5.0, 0, 0), ("low", "-long_b", 341, 3.3, 10.0, 0, 0), ("low", "-puff", 351, 6.8, 4.6, 0, 0),
    ("low", "long_a", 45, 9.0, 8.5, 0, 0), ("low", "-puff", 73, 8.0, 5.2, 0, 0), ("low", "-long_c", 118, 9.0, 8.0, 0, 0),
    ("low", "-puff", 187, 8.4, 5.6, 0, 0), ("low", "long_b", 243, 9.2, 8.0, 0, 0), ("low", "-long_a", 284, 9.0, 8.0, 0, 0),
    ("low", "heap_a", 1, 8.4, 7.0, 0, 0),
    # Higher and nearer: the great heaps.
    ("mid", "tower_a", 24, 15.5, 15.0, 0, 0), ("mid", "bank_a", 74, 15.0, 20.0, 0, 0), ("mid", "puff", 94, 20.0, 7.0, 0, 0),
    ("mid", "-heap_a", 146, 14.5, 16.0, 0, 0), ("mid", "-tower_b", 206, 17.0, 14.0, 0, 0), ("mid", "bank_b", 258, 15.0, 21.0, 0, 0),
    ("mid", "heap_b", 318, 17.0, 15.0, 0, 0),
    # Overhead, for whoever lies down and looks up.
    ("high", "raft_c", 40, 38.0, 32.0, 0, 9), ("high", "raft_a", 120, 56.0, 34.0, 0, -24), ("high", "-raft_c", 205, 44.0, 28.0, 0, -14),
    ("high", "raft_b", 290, 36.0, 30.0, 0, 6), ("high", "-raft_a", 335, 70.0, 30.0, 0, 40),
    # Grown from nothing when the weather turns.
    ("mid2", "-bank_b", 48, 11.0, 22.0, .15, 0), ("mid2", "tower_b", 116, 14.0, 16.0, .35, 0), ("mid2", "-bank_a", 180, 11.5, 23.0, .2, 0),
    ("mid2", "bank_a", 236, 18.0, 19.0, .4, 0), ("mid2", "-bank_a", 291, 11.5, 21.0, .25, 0), ("mid2", "-bank_b", 350, 12.0, 23.0, .3, 0),
    ("high2", "-raft_b", 80, 42.0, 34.0, .45, -5), ("high2", "raft_a", 250, 54.0, 42.0, .5, 20), ("high2", "-raft_a", 170, 44.0, 32.0, .35, 4),
    # Long thin ones across the low sun, morning and evening. They go where it goes: degrees here are counted from its middle.
    ("bar", "long_b", 1.8, -1.5, 14.0, 0, 0), ("bar", "-long_c", -4.0, 1.7, 9.0, 0, 0),
]


def heap(r, w, tall, humps, lean):
    """A few great swellings on a broad foot, as if thrown on a wheel, with some smaller ones leaning on their shoulders."""
    out = []
    for x in np.linspace(-.74, .74, 5):                     # the foot, thinner at its ends
        x += r.uniform(-.06, .06); a = w * r.uniform(.13, .165) * (1.15 - .62 * x * x)
        out.append((x * w * .5, 0, r.uniform(-.02, .05) * w, a * 1.35, min(a * 1.05, tall * w * .62), a))
    for c, s, a_ in humps:                                   # each hump one great ball, and on the taller ones a second for its head
        a = s * w * .5 * r.uniform(.78, .86); x = c * w * .5; top = a_ * tall * w
        if top < a * 1.5: out.append((x, top * .25, 0, a, top * .75, a * .9)); continue
        out.append((x, top * .32, 0, a, min(top * .46, a), a * .9)); b = a * r.uniform(.72, .84)
        out.append((x + (lean + r.uniform(-.2, .2)) * a * .5, top - b * .92, r.uniform(0, .02) * w, b, b * .92, b * .9))
    for x, y, z, a, b, c in out[5:]:                         # shoulders, sunk deep, so that they swell out of it and do not sit on it
        head = y > .2 * w
        for u in ((r.uniform(.9, 2.2),) if head else (r.uniform(.2, .7), np.pi - r.uniform(.2, .7), r.uniform(1.0, 2.1))):
            f = r.uniform(.60, .74); front = r.uniform(.25, .5) if abs(u - 1.55) > .7 else r.uniform(.6, .8); k = np.sqrt(1 - front * front)
            out.append((x + np.cos(u) * a * .62 * k, y + np.sin(u) * b * .52 * k, z + front * c * .50, a * f, b * f, c * f))
    return out


def long(r, w):
    out = [(0, 0, 0, w * .47, w * .034, w * .08)]
    for x in (-.52, -.12, .30, .62):
        x += r.uniform(-.09, .09); a = w * r.uniform(.12, .19) * (1.1 - .8 * x * x)
        out.append((x * w * .5, 0, r.uniform(-.02, .04) * w, a, a * r.uniform(.34, .50), a * .6))
    return out


def raft(r, w):
    """Seen from underneath: one broad body along a gentle bend, with wide shallow swellings all over its underside."""
    out = []; bend = r.choice([-1, 1]) * r.uniform(.05, .08) * w; spine = lambda t: bend * np.cos(t * 2.3) + .025 * w * np.sin(t * 5)
    for t in np.linspace(-1, 1, 6):
        t += r.uniform(-.08, .08); a = w * r.uniform(.14, .19) * (1.15 - .68 * t * t); out.append((t * w * .37, 0, spine(t), a * 1.3, a * .5, a))
    for x, y, z, a, b, c in list(out):
        for side in (-1, 1):
            f = r.uniform(.60, .80); out.append((x + r.uniform(-.5, .5) * a, -b * .28, z + side * c * r.uniform(.40, .70), a * f, b * f * 1.1, c * f))
    return out


def balls(kind, r, w):
    side = r.choice([-1, 1])
    if kind == "tower": return heap(r, w, .56, [(.08 * side, .60, 1.0), (-.46 * side, .44, .56), (.56 * side, .36, .40)], .3 * side)
    if kind == "bank": return heap(r, w, .36, [(-.30 * side, .46, 1.0), (.24 * side, .42, .78), (.66 * side, .28, .46), (-.70 * side, .28, .50)], .2 * side)
    if kind == "range": return heap(r, w, .21, [(-.52 * side, .34, .72), (-.10 * side, .40, 1.0), (.34 * side, .32, .66), (.70 * side, .24, .42)], .2 * side)
    if kind == "heap": return heap(r, w, .42, [(.16 * side, .58, 1.0), (-.42 * side, .46, .62), (.64 * side, .30, .42)], -.2 * side)
    if kind == "puff": return heap(r, w, .44, [(.14 * side, .66, 1.0), (-.46 * side, .42, .56)], 0)
    return {"long": long, "raft": raft}[kind](r, w)


def sculpt(kind, seed, under):
    """The balls melted together, as points, which way each faces, and triangles. x right, y up, z towards the viewer."""
    r = np.random.default_rng(seed); floating = kind == "raft"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b = bmesh.new()
    for x, y, z, rx, ry, rz in balls(kind, r, 1.0):
        for v in bmesh.ops.create_icosphere(b, subdivisions=4 if rx < .05 else 5, radius=1.0)["verts"]:
            p = v.co; q = [p.x * rx + x, p.y * ry + y, p.z * rz + z]
            if not floating and q[1] < 0: q[1] *= .14
            v.co = q
    mesh = bpy.data.meshes.new("cloud"); b.to_mesh(mesh); b.free()
    node = bpy.data.objects.new("cloud", mesh); bpy.context.collection.objects.link(node)
    m = node.modifiers.new("melt", "REMESH"); m.mode = "VOXEL"; m.voxel_size = 1 / 260; m.use_smooth_shade = True
    s = node.modifiers.new("smooth", "SMOOTH"); s.factor = .5; s.iterations = 60
    got = node.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); got.calc_loop_triangles()
    P = np.empty(len(got.vertices) * 3); got.vertices.foreach_get("co", P)
    N = np.empty(len(got.vertices) * 3); got.vertices.foreach_get("normal", N)
    F = np.empty(len(got.loop_triangles) * 3, "i4"); got.loop_triangles.foreach_get("vertices", F)
    a = np.radians(under); tip = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])  # its underside comes round to face us
    return P.reshape(-1, 3) @ tip, N.reshape(-1, 3) @ tip, F.reshape(-1, 3)


RAYS = np.random.default_rng(1).normal(size=(56, 3)); RAYS /= np.linalg.norm(RAYS, axis=1)[:, None]


def press(kind, seed, across, under):
    """The relief, as a picture of `across` points, and the outline as loops of points in it."""
    P, N, F = sculpt(kind, seed, under); edge = 10
    low, high = P[:, :2].min(0), P[:, :2].max(0); size = (high[0] - low[0]) / (across - 2 * edge)
    W, H = across, int(np.ceil((high[1] - low[1]) / size)) + 2 * edge
    # every triangle that faces us, painted nearest last
    A = P[F]; px = (A[:, :, 0] - low[0]) / size + edge; py = (high[1] - A[:, :, 1]) / size + edge
    front = np.nonzero(np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0])[:, 2] > 0)[0]
    Z = np.full((H, W), -9.0); hit = np.full((H, W), -1); bary = np.zeros((H, W, 3))
    x, y, z = px[front], py[front], A[front, :, 2]
    x0, y0 = np.ceil(x.min(1) - .5).astype(int), np.ceil(y.min(1) - .5).astype(int); reach = int(max(np.ptp(x, axis=1).max(), np.ptp(y, axis=1).max())) + 1
    d = (y[:, 1] - y[:, 2]) * (x[:, 0] - x[:, 2]) + (x[:, 2] - x[:, 1]) * (y[:, 0] - y[:, 2])
    for dj in range(reach):                                 # one point of every triangle at a time
        for di in range(reach):
            i, j = x0 + di, y0 + dj; a, b = i + .5 - x[:, 2], j + .5 - y[:, 2]
            u = ((y[:, 1] - y[:, 2]) * a + (x[:, 2] - x[:, 1]) * b) / d; v = ((y[:, 2] - y[:, 0]) * a + (x[:, 0] - x[:, 2]) * b) / d
            q = np.nonzero((u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6))[0]; deep = u[q] * z[q, 0] + v[q] * z[q, 1] + (1 - u[q] - v[q]) * z[q, 2]
            order = np.argsort(deep); q, deep = q[order], deep[order]
            near = np.full((H, W), -1); near[j[q], i[q]] = np.arange(len(q)); at = np.nonzero(near >= 0); q, deep = q[near[at]], deep[near[at]]
            won = deep > Z[at]; at = (at[0][won], at[1][won]); q = q[won]
            Z[at] = deep[won]; hit[at] = front[q]; bary[at] = np.c_[u[q], v[q], 1 - u[q] - v[q]]
    inside = hit >= 0; tris = F[hit[inside]]; k = bary[inside][:, :, None]
    n = (N[tris] * k).sum(1); n /= np.linalg.norm(n, axis=1)[:, None]
    # how open each point is: rays out of the full skin, near ones counting most
    tree = BVHTree.FromPolygons(P.tolist(), F.tolist()); open_ = np.ones(len(P))
    for j in np.unique(tris):
        o = Vector(P[j]) + Vector(N[j]) * .006; free = all_ = 0.0
        for v, c in zip(RAYS, RAYS @ N[j]):
            if c <= .05: continue
            all_ += c; got = tree.ray_cast(o, Vector(v), .22); free += c if got[0] is None else c * (got[3] / .22) ** 1.3
        open_[j] = free / all_
    img = np.zeros((H, W, 3)); img[inside] = np.c_[n[:, 0] * .5 + .5, n[:, 1] * .5 + .5, (open_[tris] * k[:, :, 0]).sum(1)]
    # the colours carried on past the edge, so nothing outside shows at it
    at = ndimage.distance_transform_edt(~inside, return_distances=False, return_indices=True); img = img[at[0], at[1]]
    solid = ndimage.binary_fill_holes(inside)
    return img, outline(ndimage.gaussian_filter(solid.astype(float), .8)), (W - 2 * edge)


def outline(mask):
    """Loops round everything above a half, thinned out to the points that matter."""
    M = np.pad(mask, 1); links = {}
    for j, i in zip(*np.nonzero((M[:-1, :-1] > .5).astype(int) + (M[1:, :-1] > .5) + (M[:-1, 1:] > .5) + (M[1:, 1:] > .5))):
        c = [((j, i), M[j, i]), ((j, i + 1), M[j, i + 1]), ((j + 1, i + 1), M[j + 1, i + 1]), ((j + 1, i), M[j + 1, i])]; cuts = []
        for q in range(4):
            (pa, va), (pb, vb) = c[q], c[(q + 1) % 4]
            if (va > .5) != (vb > .5): t = (.5 - va) / (vb - va); cuts.append(((min(pa, pb), max(pa, pb)), (pa[1] + (pb[1] - pa[1]) * t - .5, pa[0] + (pb[0] - pa[0]) * t - .5), va > .5))
        for q in range(0, len(cuts), 2):
            a, b = cuts[q], cuts[(q + 1) % len(cuts)]
            if not a[2]: a, b = b, a
            links[a[0]] = (b[0], a[1])
    loops = []
    while links:
        key = next(iter(links)); loop = []
        while key in links: key, at = links.pop(key); loop.append(at)
        loop = np.array(loop); x, y = loop.T; area = abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1))) / 2
        if area > 90: loops.append(thin(loop, .55))
    return loops


def thin(p, slack):
    far = np.argmax(np.linalg.norm(p - p[0], axis=1))
    def part(a):
        if len(a) < 3: return [a[0]]
        d = a[-1] - a[0]; off = abs((a[:, 0] - a[0, 0]) * d[1] - (a[:, 1] - a[0, 1]) * d[0]) / (np.linalg.norm(d) + 1e-9); k = np.argmax(off)
        return [a[0]] if off[k] < slack else part(a[:k + 1]) + part(a[k:])
    return np.array(part(p[:far + 1]) + part(np.r_[p[far:], p[:1]]))


if sys.argv[1] == "one":
    pickle.dump(press(*SHAPES[sys.argv[2]]), open(sys.argv[3], "wb")); sys.exit()

# Every shape once, laid on shelves in one picture.
sheet = np.zeros((SHEET[1], SHEET[0], 3)); sheet[:] = (.5, .5, 1); done = {}; shelves = []
made = {}; CODE = open(__file__).read(); CODE = CODE[CODE.index("def heap"):CODE.index("# Every shape once")]
for name, how in SHAPES.items():                            # each by itself, or Blender keeps hold of them all
    kept = os.path.join(tempfile.gettempdir(), "cloud_%s.pkl" % hashlib.md5((repr(how) + CODE).encode()).hexdigest()[:12])
    if not os.path.exists(kept): subprocess.run([sys.executable, __file__, "one", name, kept], check=True, stdout=subprocess.DEVNULL)
    made[name] = pickle.load(open(kept, "rb"))
for name in sorted(made, key=lambda n: -made[n][0].shape[0]):
    img, loops, wide = made[name]; h, w = img.shape[:2]
    room = [q for q in shelves if q[0] + w <= SHEET[0]]     # the first shelf with room, or a new one under the others
    if not room: room = [[0, sum(q[2] for q in shelves), h]]; shelves += room
    x, y, _ = room[0]; room[0][0] += w; assert y + h <= SHEET[1], "the picture is full"
    sheet[y:y + h, x:x + w] = img; at = []; corners = []; n = 0
    for loop in loops:
        got = np.array(tessellate_polygon([[Vector((a, b, 0)) for a, b in loop]])); corners.append(got + n); at.append(loop); n += len(loop)
    at = np.concatenate(at); done[name] = ((at - (w / 2, h / 2)) / wide * (1, -1), (at + (x, y)) / SHEET, np.concatenate(corners))
    print("%-8s %4d x %3d, outline %3d points, %3d triangles" % (name, w, h, len(at), len(done[name][2])), flush=True)
Image.fromarray((np.clip(sheet, 0, 1) * 255 + .5).astype("u1")).save(sys.argv[1], optimize=True)

parts = [[] for _ in range(4)]; faces = []; first = 0
for ring, name, az, up, wide, waits, lean in CLOUDS:
    flip = -1.0 if name[0] == "-" else 1.0; p, uv, f = done[name.lstrip("-")]
    a, e, t = np.radians(az), np.radians(up), np.radians(lean); size = 2 * np.tan(np.radians(wide) / 2) * R[ring]
    ahead = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)]); right = np.cross(ahead, [0, 1, 0]); right /= np.linalg.norm(right); above = np.cross(right, ahead)
    q = p * (flip, 1) * size; q = np.c_[q[:, 0] * np.cos(t) - q[:, 1] * np.sin(t), q[:, 0] * np.sin(t) + q[:, 1] * np.cos(t)]
    if ring == "bar": ahead, right, above = np.array([0, 0, 1.0]), np.array([1.0, 0, 0]), np.array([0, 1.0, 0]); q += R[ring] * np.radians([az, up])   # laid flat; the game turns it to the sun
    P = ahead * R[ring] + right * q[:, :1] + above * q[:, 1:]; mid = P.mean(0) if ring == "bar" else ahead * R[ring]
    parts[0].append(P); parts[1].append(uv); parts[2].append(np.tile([PACE[ring], waits, flip, t], (len(P), 1))); parts[3].append(np.tile([*mid, float(ring == "bar")], (len(P), 1)))
    turned = np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]]) @ ahead < 0
    faces.append(np.where(turned[:, None], f[:, ::-1], f) + first); first += len(P)
F = np.concatenate(faces)
with open(sys.argv[2], "wb") as file:
    file.write(struct.pack("II", first, len(F) * 3))
    for part in parts: file.write(np.concatenate(part).astype("f4").tobytes())
    file.write(F.astype("i4").tobytes())
print(len(CLOUDS), "clouds,", first, "points,", len(F), "triangles")
