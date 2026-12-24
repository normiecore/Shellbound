class_name PoolModels
extends RefCounted
## What grows in the deep wet green around the Green Pool: mossy rock in steps, old trees with roots like walls, vines,
## orchids, toadstools and lily pads big enough to sleep on.

const ROCK := Color("8b9b92")
const DEEP := Color("5f706a")
const MOSS := Color("4f9a3f")
const BRIGHT := Color("a5cf52")
const BARK := Color("7a6551")
const ORCHID := Color("d8358f")
const LEAF := Color("2f7d4a")


## Rock worn into ledges, with moss on every ledge hanging over its edge. `p` is the middle of its foot, `half` its half
## width, whole height and half depth.
static func crag(m: MeshKit, p: Vector3, half: Vector3, ledges: int, around := 14) -> void:
	var o := m.rng.randf() * TAU
	var moss := m.vary(MOSS, 0.03)
	var rock := m.vary(ROCK, 0.03)
	var rows := []  # How high, how wide, which ledge, and how mossy.
	for k in ledges:
		var low := pow(float(k) / ledges, 0.85)
		var high := pow(float(k + 1) / ledges, 0.85)
		var wide := 1.0 - 0.52 * pow(float(k) / ledges, 1.2)
		rows.append_array([[low, wide * 0.94, k, 0.0], [lerpf(low, high, 0.62), wide * 0.98, k, 0.0], [high - 0.03, wide * 1.05, k, 1.0]])
	rows.append([1.0, 0.36, ledges, 1.0])
	rows.append([1.02, 0.0, ledges, 1.0])
	m.stuff_at = func(_u: float, v: float, _q: Vector3) -> String: return "moss" if rows[roundi(v * (rows.size() - 1))][3] > 0.0 else "rock"
	m.surf(around, rows.size() - 1, func(u: float, v: float) -> Vector3:
		var r: Array = rows[roundi(v * (rows.size() - 1))]
		var a := u * TAU
		var k: float = r[2]
		var out: float = r[1] * (1.0 + 0.09 * sin(a * 3.0 + o + k * 1.7) + 0.06 * sin(a * 5.0 - o * 2.0 + k * 2.6))
		var c := cos(a)
		var s := sin(a)
		out /= pow(pow(absf(c), 3.0) + pow(absf(s), 3.0), 1.0 / 3.0)
		var y: float = r[0] * half.y
		if r[3] > 0.0 and r[1] > 0.0:
			y += 0.09 * sin(a * 4.0 + o + k) + 0.06 * sin(a * 2.0 - k)
		elif r[0] > 0.0 and is_equal_approx(fposmod(roundf(v * (rows.size() - 1)), 3.0), 1.0):
			y += 0.22 * sin(a * 6.0 + o * 3.0 + k * 2.0)  # Where the moss lets go of the edge.
		return p + Vector3(c * out * half.x, y, s * out * half.z),
		func(u: float, v: float, q: Vector3) -> Color:
			var r: Array = rows[roundi(v * (rows.size() - 1))]
			if r[3] > 0.0:
				return moss.lerp(BRIGHT, 0.30 + 0.30 * sin(u * TAU * 3.0 + o))
			var c := rock.lerp(DEEP, clampf(0.35 + 0.35 * sin(u * TAU * 4.0 + o) + 0.5 * (1.0 - fposmod(v * ledges, 1.0)), 0.0, 0.85))
			return c.lerp(DEEP, smoothstep(1.2, 0.2, q.y - p.y)), true)
	m.stuff_at = Callable()


## One layer of leaves: a shallow dome with a scalloped edge, dark below and light on top.
static func crown(m: MeshKit, p: Vector3, r: Vector3, lobes: int, color: Color, light := 0.35) -> void:
	m.stuff = "leaf_clump"
	var o := m.rng.randf() * TAU
	var c := m.vary(color, 0.03)
	m.surf(lobes * 2, 5, func(u: float, v: float) -> Vector3:
		var row := roundi(v * 5.0)
		var a := u * TAU + o
		var wide: float = [0.0, 0.62, 0.93, 1.0, 0.72, 0.0][row]
		var high: float = [1.0, 0.80, 0.30, -0.18, -0.10, 0.02][row]
		var edge := cos(u * TAU * lobes)
		var out := wide * (1.0 + (0.13 * edge if row in [2, 3] else 0.05 * edge if row == 1 else 0.0) + 0.06 * sin(a * 2.0 + o))
		return p + Vector3(cos(a) * out * r.x, (high + (0.10 * edge if row == 2 else -0.12 * edge if row == 3 else 0.0)) * r.y, sin(a) * out * r.z),
		func(_u: float, v: float, _q: Vector3) -> Color:
			return c.lerp(BRIGHT, light * (1.0 - v * 1.9)) if v < 0.5 else c.darkened(0.30 if v > 0.7 else 0.05), true)
	m.stuff = ""


## A tall tree of the deep forest: roots like low walls, a pale trunk, and leaves in layers.
static func giant(m: MeshKit, p: Vector3, s: float, layers := 4, lean := 0.0) -> void:
	var o := m.rng.randf() * TAU
	var bark := m.vary(BARK, 0.04)
	var top := p + Vector3(lean, 3.1, 0) * s
	m.stuff = "bark"
	m.tube([p + Vector3(0, -0.2, 0), p + Vector3(0, 0.55, 0) * s, p + Vector3(lean * 0.4, 1.8, 0) * s, top], [0.34 * s, 0.19 * s, 0.13 * s, 0.09 * s], func(_u: float, _v: float, q: Vector3) -> Color:
		return bark.lerp(MOSS, 0.65 * smoothstep(1.5 * s, 0.1, q.y - p.y)), 7, 5)
	_roots(m, p, 0.46 * s, 0.75 * s, 4, o, bark)
	for i in layers:
		var a := o + i * 2.4
		var far := 0.0 if i == layers - 1 else 0.72
		crown(m, top + Vector3(cos(a) * far, -0.50 + 0.34 * i, sin(a) * far) * s, Vector3(1.08 - 0.10 * i, 0.46, 1.02 - 0.10 * i) * s, 7, LEAF, 0.22 + 0.12 * i)


static func _roots(m: MeshKit, p: Vector3, far: float, high: float, count: int, turn: float, bark: Color) -> void:
	m.stuff = "bark"
	for i in count:
		var a := turn + i * TAU / count
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var bend := 0.18 * sin(i * 2.3 + turn)
		m.surf(2, 4, func(u: float, v: float) -> Vector3:
			var ridge := high * pow(1.0 - v, 1.8)
			return p + out * (0.05 + v * far) + side * ((u - 0.5) * (0.26 - 0.10 * v) * (0.8 if far < 1.0 else 1.5) + bend * v * v) + Vector3(0, ridge + 0.07 if is_equal_approx(u, 0.5) else -0.12, 0),
			func(u: float, v: float, _q: Vector3) -> Color: return bark.lerp(MOSS, 0.7 * v) if is_equal_approx(u, 0.5) else bark.darkened(0.15), false, false)
	m.stuff = ""


## The old fig: roots, a trunk plaited from many, and a bough out over the water.
static func fig(m: MeshKit, p: Vector3, bough: Vector3) -> void:
	var bark := Color("85705a")
	var mossy := func(_u: float, _v: float, q: Vector3) -> Color: return bark.lerp(MOSS, 0.6 * smoothstep(1.6, 0.0, q.y - p.y))
	var fork := p + Vector3(-0.35, 3.5, -0.15)
	m.stuff = "bark"
	m.tube([p, p + Vector3(-0.05, 1.8, 0), fork], [0.34, 0.26, 0.26], bark.darkened(0.12), 7, 5)
	for i in 5:
		var a := i * TAU / 5.0
		m.tube([p + Vector3(cos(a) * 0.46, -0.1, sin(a) * 0.46), p + Vector3(cos(a + 0.8) * 0.26, 1.2, sin(a + 0.8) * 0.26), p + Vector3(cos(a + 1.9) * 0.24 - 0.1, 2.5, sin(a + 1.9) * 0.24), fork + Vector3(cos(a + 2.6) * 0.12, 0.1, sin(a + 2.6) * 0.12)], [0.13, 0.10, 0.08, 0.09], mossy, 5, 8)
	_roots(m, p, 0.78, 0.8, 5, 0.6, bark)
	m.stuff = "bark"
	m.tube([fork + Vector3(0.1, -0.25, 0), fork + Vector3(-0.8, 0.55, -0.15), bough + Vector3(0.6, 0.10, 0.2), bough + Vector3(-1.2, 0.05, -0.2), bough + Vector3(-2.6, 0.5, -0.3)], [0.24, 0.20, 0.14, 0.10, 0.03], bark, 7, 16)
	for i in 5:  # Roots let down from the bough.
		var x := 0.9 + i * 0.62 - 1.2 * float(i > 2)
		m.tube([bough + Vector3(x, 0.0, 0.1), bough + Vector3(x + 0.05, -1.4 - 0.3 * sin(i * 2.0), 0.15), bough + Vector3(x, -2.3 - 0.5 * sin(i * 2.0), 0.1)], [0.03, 0.025, 0.01], bark.lightened(0.1), 4, 4, func(_u: float, v: float) -> float: return 0.05 * v * v)
	m.stuff = ""


## Its top, apart from the rest, because it sinks away when somebody walks behind it.
static func fig_crown(m: MeshKit, p: Vector3) -> void:
	var fork := p + Vector3(-0.35, 3.5, -0.15)
	m.stuff = "bark"
	for i in 3:
		m.tube([fork, fork + Vector3([0.9, -0.2, 0.3][i], 0.9, [0.2, -0.9, 0.8][i])], [0.16, 0.07], Color("85705a"), 5, 2)
	for i in 7:
		var a := i * 2.4
		var r := 0.62 * sqrt(i)
		crown(m, fork + Vector3(0.1 + cos(a) * r, 1.55 - 0.16 * i + 0.25 * sin(i * 2.0), sin(a) * r - 0.1), Vector3(1.15, 0.52, 1.05), 7, Color("2f7449"), 0.42 - 0.04 * i)


## A vine let down from `p`, with leaves in pairs. `flower` gives it blossom.
static func vine(m: MeshKit, p: Vector3, long: float, flower := false) -> void:
	var o := m.rng.randf() * TAU
	var c := m.vary(Color("4b8f3e"), 0.05)
	var at := func(v: float) -> Vector3: return p + Vector3(0.09 * sin(v * 5.0 + o), -long * v, 0.09 * cos(v * 4.0 + o))
	m.surf(2, 5, func(u: float, v: float) -> Vector3:
		return at.call(v) + Vector3(cos(u * PI), 0, sin(u * PI)) * 0.016, c.darkened(0.25), false, false, func(_u: float, v: float) -> float: return 0.06 * v)
	var pairs := int(long / 0.21)
	for i in pairs:
		var v := (i + 0.6) / pairs
		var q: Vector3 = at.call(v)
		var a := o + i * 1.9
		var size := 0.21 * (1.0 - 0.45 * v)
		for s: float in [0.0, PI]:
			m.blade(q, Vector3(cos(a + s), -0.55, sin(a + s)) * size, size * 0.36, c, c.lerp(BRIGHT, 0.6), 0.1, 0.06 * v)
		if flower and i % 3 == 1:
			orchid(m, q + Vector3(cos(a) * 0.07, 0.02, sin(a) * 0.07), 0.10, Vector3(cos(a), 0.2, sin(a)))


static func orchid(m: MeshKit, p: Vector3, r: float, look: Vector3, color := ORCHID) -> void:
	m.stuff = "petal"
	var out := look.normalized()
	var side := out.cross(Vector3.UP).normalized()
	var up := side.cross(out)
	var k := m.points.size()
	for i in 5:
		var a := PI * 0.5 + i * TAU / 5.0
		m.blade(p, (side * cos(a) + up * sin(a) + out * 0.25) * r, r * (0.42 if i in [1, 4] else 0.28), color.lightened(0.18), color, 0.0, 0.02)
	for i in range(k, m.points.size()):
		m.normals[i] = m.xf.basis * (out * 0.8 + Vector3.UP * 0.5).normalized()
	m.ball(p + out * r * 0.22, r * 0.20, Color("ffe08a"), 4, 2)
	m.stuff = ""


## Orchids on a trunk or a rock: strap leaves, and flowers along a stem that bends down.
static func orchids(m: MeshKit, p: Vector3, look: Vector3, s: float, sprays := 2, color := ORCHID) -> void:
	var out := look.normalized()
	var side := out.cross(Vector3.UP).normalized()
	for i in 6:
		var a := (i - 2.5) * 0.45
		m.blade(p, (out * 0.7 + side * sin(a) * 1.2 + Vector3(0, 0.55 - absf(a) * 0.35, 0)) * 0.30 * s, 0.05 * s, Color("3d8a48"), Color("8fc75a"), 0.4, 0.02)
	for j in sprays:
		var way := (out + side * (0.55 * (j * 2 - sprays + 1))).normalized()
		var bend := func(v: float) -> Vector3: return p + (way * v * 0.62 + Vector3(0, 0.62 * sin(v * 2.5) - 0.12 * v, 0)) * s
		m.surf(2, 5, func(u: float, v: float) -> Vector3: return bend.call(v) + Vector3(cos(u * PI), 0, sin(u * PI)) * 0.010, Color("6f8f45"), false, false)
		for i in 5:
			orchid(m, bend.call(0.42 + 0.145 * i), (0.115 - 0.010 * i) * s, way + side * (0.5 if i % 2 else -0.5), color)


## Toadstools in a ring of three or more. They shine a little after dark.
static func toadstools(m: MeshKit, p: Vector3, s: float, count := 4, color := Color("d8704f")) -> void:
	m.stuff = "smooth"
	var o := m.rng.randf() * TAU
	for i in count:
		var a := o + i * 2.4
		var k := s * (1.0 - 0.13 * i)
		var foot := p + Vector3(cos(a), 0, sin(a)) * 0.15 * s * sqrt(i)
		var top := foot + Vector3(cos(a) * 0.03, 0.27 * k, sin(a) * 0.03)
		m.glow = -0.25
		m.tube([foot, top], [0.028 * k, 0.020 * k], Color("efe9d2"), 5, 1)
		m.glow = -0.55
		m.surf(8 if i == 0 else 6, 4, func(u: float, v: float) -> Vector3:
			var r: float = [0.0, 0.085, 0.135, 0.128, 0.0][roundi(v * 4.0)]
			var y: float = [0.075, 0.055, 0.0, -0.018, 0.005][roundi(v * 4.0)]
			return top + Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r) * k,
			func(u: float, v: float, _q: Vector3) -> Color: return Color("f3ead0") if v > 0.6 or v < 0.1 else color.lerp(Color("f0b48a"), v), true)
	m.glow = 0.0
	m.stuff = ""


## A lily pad with a turned-up rim, red below, and a cut in one side.
static func pad(m: MeshKit, p: Vector3, r: float, rim := 0.0) -> void:
	m.stuff = "leaf"
	var o := m.rng.randf() * TAU
	var c := m.vary(Color("4f9a48"), 0.035)
	var up := (0.10 if r > 0.45 else 0.035) if rim == 0.0 else rim
	m.surf(18, 3, func(u: float, v: float) -> Vector3:
		var a := lerpf(0.16, TAU - 0.16, u) + o
		var row := roundi(v * 3.0)
		var out: float = [0.0, 0.86, 0.97, 1.0][row] * r * (1.0 + 0.02 * sin(a * 5.0))
		return p + Vector3(cos(a) * out, [0.012, 0.0, up * 0.35, up][row], sin(a) * out),
		func(u: float, v: float, _q: Vector3) -> Color:
			var vein := 0.5 + 0.5 * cos(u * TAU * 9.0)
			return Color("c4566e") if v > 0.9 else c.lerp(BRIGHT, 0.50 * vein * smoothstep(0.7, 0.2, v) + 0.12), false, false)
	m.stuff = ""


## A water lily, open.
static func lily(m: MeshKit, p: Vector3, r: float, color: Color) -> void:
	m.stuff = "petal"
	for ring in 2:
		var n := 9 - ring * 3
		for i in n:
			var a := i * TAU / n + ring * 0.4
			m.blade(p + Vector3(0, 0.02, 0), Vector3(cos(a), 0.45 + ring * 0.75, sin(a)) * r * (1.0 - 0.25 * ring), r * 0.23, color.lightened(0.25), color, 0.0, 0.0)
	m.ball(p + Vector3(0, r * 0.35, 0), r * 0.20, Color("f6c54a"), 6, 4)
	m.stuff = ""


## A fallen trunk lying half in the water, with moss along its back.
static func log(m: MeshKit, a: Vector3, b: Vector3, r: float) -> void:
	var bark := Color("6e5846")
	m.stuff_at = func(_u: float, _v: float, q: Vector3) -> String: return "moss" if q.y > a.lerp(b, 0.5).y + r * 0.45 else "bark"
	m.tube([a, a.lerp(b, 0.5) + Vector3(0, 0.05, 0), b], [r * 1.1, r, r * 0.8], func(u: float, _v: float, q: Vector3) -> Color:
		var top := smoothstep(0.02, 0.8, (q.y - a.lerp(b, 0.5).y) / r)
		return bark.lerp(DEEP, 0.4 + 0.4 * sin(u * TAU * 4.0)).lerp(MOSS.lerp(BRIGHT, 0.25), top), 10, 8)
	m.stuff_at = Callable()
	var side := (b - a).normalized()
	m.ball(b + side * r * 0.10, Vector3(r * 0.68, r * 0.68, r * 0.68) * Vector3(0.35, 1, 1), Color("c9a77c"), 8, 5)
	m.tube([a.lerp(b, 0.62), a.lerp(b, 0.62) + Vector3(0.10, 0.38, 0.05)], [r * 0.35, r * 0.2], bark, 6, 2)


## A fern of long fronds, each with a bright rib.
static func fern(m: MeshKit, p: Vector3, s: float, fronds := 8) -> void:
	m.stuff = "frond"
	var o := m.rng.randf() * TAU
	var c := m.vary(Color("3a8a4a"), 0.04)
	for i in fronds:
		var a := o + i * TAU / fronds
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var long := s * (0.80 if i % 2 else 0.62)
		m.surf(2, 4, func(u: float, v: float) -> Vector3:
			var w := 0.17 * s * sin(PI * clampf(v * 0.86 + 0.10, 0.0, 1.0))
			return p + d * v * long + side * (u - 0.5) * 2.0 * w + Vector3(0, 0.66 * s * sin(v * 2.35) + (0.0 if is_equal_approx(u, 0.5) else -0.10 * s * sin(v * PI)), 0),
			func(u: float, v: float, _q: Vector3) -> Color: return c.lerp(BRIGHT, 0.25 + 0.5 * v) if is_equal_approx(u, 0.5) else c.lerp(BRIGHT, 0.28 * v), false, false,
			func(_u: float, v: float) -> float: return 0.05 * v)
	m.stuff = ""


## The worn steps down from the bank, drawn from where the fern stands. They go on under the water.
static func steps(m: MeshKit, fern: Vector3) -> void:
	m.stuff = "stone"
	for i in 6:
		var top := 0.62 - i * 0.235
		m.box(Vector3(-4.86 + i * 0.36 + 0.14, top - 0.30, -15.5) - fern, Vector3(0.42, 0.60, 0.94), m.vary(Color("b9b6a4"), 0.03), Vector3.ZERO, 0.02)
	m.stuff = ""
