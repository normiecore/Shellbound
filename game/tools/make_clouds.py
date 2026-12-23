"""Sculpts the clouds, with Blender (pip install bpy). Run from the top of the repository:
    make_clouds.py game/look/tex/clouds.png /tmp/clouds.bin
    godot --headless --path game --import
    godot --headless --path game -s res://tools/store_clouds.gd -- /tmp/clouds.bin

The camera is always in the middle of the sky and the clouds only ever go round it, so each is seen from one side for
ever. So a cloud is sculpted in full, as a heap of balls melted into one skin, and then pressed flat like a relief: the
picture keeps which way its surface faces (red, green), how open it is to the sky (blue) and how thick it stands
(alpha), and the mesh is only its outline, cut close. The light is worked out while the game runs."""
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
    "bank_a": ("bank", 11, 660, 12), "bank_b": ("bank", 24, 660, 12), "tower_a": ("tower", 33, 520, 13), "tower_b": ("tower", 47, 480, 13),
    "heap_a": ("heap", 52, 440, 5), "heap_b": ("heap", 61, 440, 5), "heap_c": ("heap", 78, 400, 7), "puff": ("puff", 80, 240, 6),
    "long_a": ("long", 93, 440, 3), "long_b": ("long", 102, 440, 3), "long_c": ("long", 117, 380, 3),
    "raft_a": ("raft", 121, 560, 78), "raft_b": ("raft", 138, 520, 78), "pebbles": ("pebbles", 143, 620, 78),
}
R = {"low": 850.0, "mid": 770.0, "high": 700.0, "bar": 830.0}
# How fast each ring goes round, against the lowest. A ring keeps together, so its groups and gaps stay as they are laid out here.
PACE = {"low": 1.0, "mid": 1.35, "high": 1.9, "bar": 0.0}
# ring, shape (- in front: the other way round), degrees round, degrees up, degrees wide, cloudiness at which it begins to grow (0: always there), lean
CLOUDS = [
    # Low over the sea: small, long and flat, in threes and pairs with open sky between.
    ("low", "long_a", 4, 3.2, 9.5, 0, 0), ("low", "puff", 13.5, 5.2, 3.6, 0, 0), ("low", "heap_a", 33, 3.4, 7.4, 0, 0),
    ("low", "-long_b", 41, 6.0, 5.4, 0, 0), ("low", "long_c", 63, 3.6, 9.0, 0, 0), ("low", "-heap_b", 86, 3.8, 7.0, 0, 0),
    ("low", "-puff", 93.5, 2.8, 3.8, 0, 0), ("low", "-long_a", 115, 5.0, 8.0, 0, 0), ("low", "heap_c", 138, 3.6, 8.0, 0, 0),
    ("low", "long_b", 147, 6.6, 6.0, 0, 0), ("low", "puff", 167, 3.6, 4.4, 0, 0), ("low", "-long_c", 187, 2.6, 9.0, 0, 0),
    ("low", "-heap_a", 197, 5.2, 5.4, 0, 0), ("low", "long_a", 220, 4.0, 7.6, 0, 0), ("low", "heap_b", 243, 3.6, 7.8, 0, 0),
    ("low", "-puff", 251.5, 5.6, 3.4, 0, 0), ("low", "-long_b", 272, 3.2, 8.6, 0, 0), ("low", "-heap_c", 297, 3.4, 7.0, 0, 0),
    ("low", "long_c", 306, 6.2, 5.8, 0, 0), ("low", "-long_a", 331, 3.0, 8.4, 0, 0),
    # Higher and nearer: the great heaps.
    ("mid", "tower_a", 20, 13.5, 14.0, 0, 0), ("mid", "bank_a", 78, 14.0, 20.0, 0, 0), ("mid", "puff", 96, 18.5, 5.5, 0, 0),
    ("mid", "-heap_c", 152, 12.0, 15.0, 0, 0), ("mid", "-tower_b", 208, 15.0, 13.0, 0, 0), ("mid", "bank_b", 262, 13.0, 21.0, 0, 0),
    ("mid", "heap_a", 318, 15.0, 13.0, 0, 0),
    # Overhead, for whoever lies down and looks up.
    ("high", "pebbles", 40, 38.0, 30.0, 0, 9), ("high", "raft_a", 120, 56.0, 30.0, 0, -24), ("high", "-pebbles", 205, 46.0, 26.0, 0, -14),
    ("high", "raft_b", 290, 36.0, 26.0, 0, 6), ("high", "-raft_a", 335, 70.0, 26.0, 0, 40),
    # Grown from nothing when the weather turns.
    ("mid", "-bank_b", 48, 11.0, 22.0, .15, 0), ("mid", "tower_b", 116, 14.0, 16.0, .35, 0), ("mid", "-bank_a", 180, 11.5, 23.0, .2, 0),
    ("mid", "bank_a", 236, 18.0, 19.0, .4, 0), ("mid", "-bank_a", 291, 11.5, 21.0, .25, 0), ("mid", "-bank_b", 350, 12.0, 23.0, .3, 0),
    ("high", "-raft_b", 80, 27.0, 34.0, .45, -5), ("high", "raft_a", 250, 54.0, 42.0, .5, 20), ("high", "-raft_a", 170, 30.0, 32.0, .35, 4),
    # Long thin ones across the low sun, morning and evening. They go where it goes: degrees here are counted from its middle.
    ("bar", "long_b", 1.8, -1.5, 14.0, 0, 0), ("bar", "-long_c", -4.0, 1.7, 9.0, 0, 0),
]


def heap(r, w, tall, humps, lean):
    """A row of balls along the foot with smaller ones stacked and leaning on them, and knuckles over it all."""
    top = lambda x: max([a * max(0, 1 - ((x - c) / s) ** 2) ** .5 for c, s, a in humps] + [0])
    out = []
    for x in np.linspace(-.82, .82, 7):                     # the foot, thinner at its ends
        x += r.uniform(-.05, .05); a = w * r.uniform(.12, .165) * (1.12 - .5 * x * x)
        out.append((x * w * .5, a * .5, r.uniform(-.04, .06) * w, a * 1.15, a * .9, a))
    for c, s, a_ in humps:                                   # each hump a few big balls, largest below
        y = .04 * w; a = s * w * .5 * r.uniform(.72, .8); x = c * w * .5
        while y + a < a_ * tall * w * 1.04 and a > .05 * w:
            out.append((x, y + a * .5, r.uniform(-.02, .03) * w, a, a, a * .9)); y += a * r.uniform(.62, .72)
            a *= r.uniform(.82, .92); x += (lean + r.uniform(-.25, .25)) * a * .4
        out.append((x, a_ * tall * w - a * .8, 0, a * .85, a * .85, a * .8))
    big = list(out)
    for size, many in ((.52, 3), (.30, 1)):
        for x, y, z, a, b, c in list(out if size < .4 else big):
            for _ in range(many):
                u = r.uniform(-.25, np.pi + .25); f = size * r.uniform(.8, 1.2); front = r.uniform(.05, .9)
                k = np.sqrt(1 - front * front * .8)
                out.append((x + np.cos(u) * a * .84 * k, y + np.sin(u) * b * .84 * k, z + front * c * .84, a * f, b * f, c * f))
    return out


def long(r, w):
    out = [(0, 0, 0, w * .44, w * .036, w * .08)]
    for x in np.linspace(-.80, .82, 9):
        a = w * r.uniform(.07, .125) * (1.12 - .75 * x * x)
        out.append((x * w * .5, a * .12, r.uniform(-.02, .04) * w, a * 1.7, a * r.uniform(.55, .8), a))
        for _ in range(2): out.append((x * w * .5 + r.uniform(-1.2, 1.2) * a, a * r.uniform(.3, .5), r.uniform(.3, .8) * a, a * .62, a * .36, a * .5))
    return out


def pebbles(r, w):
    out = []
    for i in range(13):
        t = i / 12 * 2 - 1; a = w * r.uniform(.036, .062) * (1.2 - .7 * t * t); c = (.10 * np.sin(t * 2.4 + 1)) * w
        for row, s in ((0, 1.0), (-1, .72), (1, .6)):
            if row and r.uniform() < .30 + .4 * t * t: continue
            q = a * s; x = t * w * .47 + row * a * .5; z = c + row * a * 2.1
            out += [(x, 0, z, q * 1.05, q * .8, q), (x + q * .6, -.1 * q, z + r.uniform(-.4, .4) * q, q * .66, q * .6, q * .6)]
    return out


def raft(r, w):
    out = []
    for i in range(15):
        t = r.uniform(-1, 1); a = w * r.uniform(.065, .115) * (1.15 - .6 * t * t)
        x, z = t * w * .40, r.normal() * .085 * w * (1.1 - .6 * abs(t)); out.append((x, r.uniform(-.02, .01) * w, z, a * 1.2, a * .8, a))
        for size, many in ((.55, 3), (.32, 3)):
            for _ in range(many):
                u, f, d = r.uniform(0, 2 * np.pi), size * r.uniform(.8, 1.2), r.uniform(.3, .95)
                out.append((x + np.cos(u) * a * d * 1.1, -a * .86 * np.sqrt(1 - d * d * .9), z + np.sin(u) * a * d, a * f, a * f, a * f))
    return out


def balls(kind, r, w):
    side = r.choice([-1, 1])
    if kind == "tower": return heap(r, w, .62, [(.10 * side, .52, 1.0), (-.36 * side, .44, .60), (.54 * side, .34, .42)], .3 * side)
    if kind == "bank": return heap(r, w, .38, [(-.32 * side, .42, 1.0), (.26 * side, .36, .74), (-.02, .36, .62), (.66 * side, .26, .46), (-.70 * side, .24, .44)], .2 * side)
    if kind == "heap": return heap(r, w, .42, [(.14 * side, .50, 1.0), (-.36 * side, .42, .66), (.58 * side, .34, .50)], -.2 * side)
    if kind == "puff": return heap(r, w, .50, [(.10 * side, .56, 1.0), (-.44 * side, .36, .62)], 0)
    return {"long": long, "pebbles": pebbles, "raft": raft}[kind](r, w)


def sculpt(kind, seed, under):
    """The balls melted together, as points, which way each faces, and triangles. x right, y up, z towards the viewer."""
    r = np.random.default_rng(seed); floating = kind in ("raft", "pebbles")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    b = bmesh.new()
    for x, y, z, rx, ry, rz in balls(kind, r, 1.0):
        for v in bmesh.ops.create_icosphere(b, subdivisions=3 if rx < .05 else 4, radius=1.0)["verts"]:
            p = v.co; q = [p.x * rx + x, p.y * ry + y, p.z * rz + z]
            if not floating and q[1] < 0: q[1] *= .14
            v.co = q
    mesh = bpy.data.meshes.new("cloud"); b.to_mesh(mesh); b.free()
    node = bpy.data.objects.new("cloud", mesh); bpy.context.collection.objects.link(node)
    m = node.modifiers.new("melt", "REMESH"); m.mode = "VOXEL"; m.voxel_size = 1 / 260; m.use_smooth_shade = True
    s = node.modifiers.new("smooth", "SMOOTH"); s.factor = .5; s.iterations = 9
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
    img = np.zeros((H, W, 4)); img[inside] = np.c_[n[:, 0] * .5 + .5, n[:, 1] * .5 + .5, (open_[tris] * k[:, :, 0]).sum(1), Z[inside]]
    img[inside, 3] = np.clip((img[inside, 3] - Z[inside].min()) / np.ptp(Z[inside]), 0, 1)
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
sheet = np.zeros((SHEET[1], SHEET[0], 4)); sheet[..., :3] = (.5, .5, 1); done = {}; shelves = []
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
