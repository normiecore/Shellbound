class_name ShoulderModels
extends RefCounted
## What stands and grows on Grass Shoulder and nowhere else: long grass laid over by the sea wind, thrift, stones with
## lichen on them, trees that have grown sideways, old posts and the cairn. Each stands on its foot at the middle.

const WIND := Vector3(0.80, 0, -0.60)  ## Which way everything leans: in from the sea.
const STRAW := [Color("5a5230"), Color("b08f45"), Color("eedca6")]  ## Grass at the root, half way up and at the tip.
const TURF := [Color("5f5a30"), Color("a99448"), Color("e6d592")]
const STONE := Color("9c938c")
const WOOD := Color("9a8f84")


## Teaches the shared kit these names, so that they are put down like any other plant or stone.
static func learn() -> void:
	if Nature._models.has("wind_daisies"):
		return
	for i in 3:
		_know("long_grass_%d" % i, _long_grass(i))
		_know("turf_%d" % i, _turf(i))
		_know("lichen_stone_%d" % i, _lone_stone(i))
	for i in 2:
		_know("thrift_%d" % i, _thrift(i))
		_know("wind_tree_%d" % i, _wind_tree(i))
	_know("wind_daisies", _daisies())


## Draws a finished model into another kit.
static func add(m: MeshKit, from: Array, at: Transform3D) -> void:
	var base := m.points.size()
	var p: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	for i in p.size():
		m.points.append(at * p[i])
		m.normals.append((at.basis * n[i]).normalized())
	m.colors.append_array(from[Mesh.ARRAY_COLOR])
	m.extras.append_array(from[Mesh.ARRAY_TEX_UV2])
	for i: int in from[Mesh.ARRAY_INDEX]:
		m.indices.append(base + i)


static func _know(id: String, m: MeshKit) -> void:
	m.keep_shape = true  # Drawn as round as it needs to be.
	Nature._models[id] = m.mesh().surface_get_arrays(0)


## One bent blade in three pieces, dark at the root and pale at the tip.
static func _blade(m: MeshKit, root: Vector3, high: float, lean: Vector3, wide: float, colors: Array, sways: float, pieces := 3) -> void:
	var k := m.points.size()
	var side := Vector3(-lean.z, 0, lean.x).normalized().rotated(Vector3.UP, m.rng.randf_range(-0.9, 0.9)) * wide
	var tone := m.rng.randf_range(-0.05, 0.05)
	var normal := (Vector3.UP * 0.75 - lean.normalized() * 0.45 + side.normalized() * m.rng.randf_range(-0.3, 0.3)).normalized()
	for i in pieces + 1:
		var t := float(i) / pieces
		var p := root + Vector3.UP * high * t * (1.0 - 0.28 * t * t) + lean * high * t * t
		var c: Color = colors[0].lerp(colors[1], t * 2.0) if t < 0.5 else colors[1].lerp(colors[2], t * 2.0 - 1.0)
		c = Color(c.r + tone, c.g + tone, c.b + tone * 0.6)
		if i == pieces:
			m._point(p, normal, c, sways)
		else:
			var half := side * (1.0 - 0.55 * t)
			m._point(p - half, normal, c, sways * t * t)
			m._point(p + half, normal, c, sways * t * t)
	for i in pieces - 1:
		var a := k + i * 2
		m.indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var last := k + (pieces - 1) * 2
	m.indices.append_array([last, last + 2, last + 1])


## Grass rooted on an edge and hanging down over it.
static func hang(m: MeshKit, root: Vector3, out: Vector3, long: float, wide: float) -> void:
	var k := m.points.size()
	var side := Vector3(-out.z, 0, out.x) * wide
	var tone := m.rng.randf_range(-0.07, 0.07)
	var drift := side.normalized() * m.rng.randf_range(-0.12, 0.12)
	for i in 5:
		var t := i / 4.0
		var p := root + out * (0.16 + 0.10 * m.rng.randf()) * sqrt(t) + drift * t + Vector3(0, 0.16 * sin(t * PI) - long * t * t, 0)
		var c: Color = STRAW[0].lerp(STRAW[1], t * 2.5) if t < 0.4 else STRAW[1].lerp(STRAW[2], (t - 0.4) * 1.4)
		c = Color(c.r + tone, c.g + tone, c.b + tone * 0.6)
		var normal := (out + Vector3.UP * (0.9 - 0.6 * t)).normalized()
		if i == 4:
			m._point(p, normal, c, 0.03)
		else:
			m._point(p - side * (1.0 - 0.5 * t), normal, c, 0.03 * t * t)
			m._point(p + side * (1.0 - 0.5 * t), normal, c, 0.03 * t * t)
	for i in 3:
		var a := k + i * 2
		m.indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	m.indices.append_array([k + 6, k + 8, k + 7])


## Bramble canes across a gap `wide` across, arching over each other, with leaves in threes and a few berries.
static func brambles(m: MeshKit, at: Vector3, wide: float, deep: float, high: float) -> void:
	for i in 9:
		var x := lerpf(-0.5, 0.5, i / 8.0) * wide
		var over := 0.35 * (1.0 if i % 2 else -1.0)
		var path := [at + Vector3(x, 0.0, 0.25), at + Vector3(x + over * 0.4, high * (0.55 + 0.1 * (i % 3)), 0.05), at + Vector3(x + over, high * (0.8 + 0.1 * (i % 2)), -deep * 0.5), at + Vector3(clampf(x + over * 1.8, -wide * 0.5, wide * 0.5), high * 0.62, -deep)]
		m.tube(path, [0.032, 0.028, 0.022, 0.012], m.vary(Color("7d4f45"), 0.04), 5, 9)
		for k in 13:
			var t := 0.12 + k * 0.066
			var n := t * 3.0
			var j := mini(int(n), 2)
			var p: Vector3 = path[j].lerp(path[j + 1], n - j)
			var out := Vector3(sin(k * 2.4 + i), 0.35 + 0.3 * cos(k * 1.7), 0.55 + 0.45 * cos(k * 2.4 + i)).normalized()
			for q in 3:
				var d := out.rotated(Vector3(0, 0, 1), (q - 1) * 0.8)
				m.blade(p, d * 0.20, 0.060, m.vary(Color("55643a"), 0.04), Color("a8a566") if (k + i) % 5 else Color("b0573a"), 0.15, 0.01)
		m.ball(path[2] + Vector3(0.05, -0.08, 0.10), Vector3(0.045, 0.045, 0.045), Color("4a2f4a") if i % 3 else Color("a83f38"), 6, 4)


## A swathe of tall grass a stride and a half wide, combed one way.
static func _long_grass(which: int) -> MeshKit:
	var m := MeshKit.new(300 + which)
	var side := Vector3(-WIND.z, 0, WIND.x)
	for i in 32:
		var a := i * 2.4
		var r := sqrt(i / 32.0)
		var root := WIND * cos(a) * r * 0.42 + side * sin(a) * r * 0.62
		var high: float = m.rng.randf_range(0.62, 1.0) * (1.0 - 0.35 * r * r) * [1.0, 0.8, 1.15][which]
		_blade(m, root, high, WIND * m.rng.randf_range(0.65, 1.05) + side * m.rng.randf_range(-0.16, 0.16), m.rng.randf_range(0.032, 0.050), STRAW, 0.10)
	for i in 3:  # Heads heavy with seed.
		var root := side * (0.32 * i - 0.32) + WIND * 0.1
		var high := 0.95 + 0.08 * i
		var lean := WIND * (0.75 + 0.1 * i)
		_blade(m, root, high, lean, 0.014, STRAW, 0.10, 2)
		var tip := root + Vector3.UP * high * 0.72 + lean * high
		m.sway = 0.10
		m.ball(tip, Vector3(0.036, 0.036, 0.036) + WIND.abs() * 0.080, m.vary(Color("dcbd80")), 4, 3)
		m.sway = 0.0
	return m


## Grass that lies flat in the wind. It is long, but not as high as a boot, so people can walk over it.
static func _turf(which: int) -> MeshKit:
	var m := MeshKit.new(320 + which)
	var side := Vector3(-WIND.z, 0, WIND.x)
	for i in 14:
		var a := i * 2.4
		var r := sqrt(i / 14.0)
		_blade(m, WIND * cos(a) * r * 0.22 + side * sin(a) * r * 0.34, m.rng.randf_range(0.15, 0.24), WIND * m.rng.randf_range(1.4, 2.4) + side * m.rng.randf_range(-0.7, 0.7), 0.030, TURF, 0.02, 2)
	return m


## A cushion with round lilac heads on short stalks.
static func _thrift(which: int) -> MeshKit:
	var m := MeshKit.new(340 + which)
	m.sway = 0.001
	m.ball(Vector3(0, 0.0, 0), Vector3(0.24, 0.12, 0.21), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("49583a").lerp(Color("8a9a6a"), clampf(p.y * 9.0 + 0.1 * sin(p.x * 60.0), 0, 1)), 9, 5, 0.10)
	m.sway = 0.0
	for i in 9:
		var a := i * 2.4 + which
		var r := 0.064 * sqrt(i)
		var foot := Vector3(cos(a) * r, 0.05, sin(a) * r)
		var top := foot * Vector3(1.25, 0, 1.25) + Vector3(0, 0.17 + 0.05 * sin(i * 1.7), 0) + WIND * 0.05
		_blade(m, foot, top.y - 0.03, (top - foot) * Vector3(1, 0, 1) * 3.0, 0.007, [Color("7a7a4a"), Color("8a8a55"), Color("9a9a62")], 0.012, 2)
		m.sway = 0.012
		m.glow = -0.2
		m.ball(top, Vector3(0.050, 0.040, 0.050), m.vary([Color("b689cf"), Color("cc9fd6")][(i + which) % 2], 0.05), 5, 2)
		m.glow = 0.0
		m.sway = 0.0
	return m


static func _daisies() -> MeshKit:
	var m := MeshKit.new(350)
	for i in 6:
		var a := i * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * 0.10 * sqrt(i)
		var top := foot * 1.2 + Vector3(0, 0.17 + 0.03 * (i % 3), 0) + WIND * 0.04
		_blade(m, foot, top.y, WIND * 0.2, 0.008, TURF, 0.012, 2)
		m.glow = -0.28  # They hold a little of the moon.
		for k in 7:
			var b := k * TAU / 7.0
			m.blade(top, Vector3(cos(b), 0.22, sin(b)) * 0.075, 0.026, Color("e9dfd0"), Color("fbf6ea"), 0.0, 0.012)
		m.glow = 0.0
		m.sway = 0.012
		m.ball(top + Vector3(0, 0.012, 0), Vector3(0.026, 0.018, 0.026), Color("d99a35"), 5, 3)
		m.sway = 0.0
	for i in 9:
		var a := i * 2.4 + 1.0
		_blade(m, Vector3(cos(a), 0, sin(a)) * 0.07 * sqrt(i), 0.13, Vector3(cos(a), 0, sin(a)) * 0.6, 0.022, TURF, 0.02, 2)
	return m


## A stone with flat faces and worn edges: a ball held in by a few planes. Lichen grows on the top and the seaward side.
static func stone(m: MeshKit, at: Vector3, size: Vector3, color := STONE, lichen := 0.5, turn := Vector3.ZERO, nu := 15, nv := 9) -> void:
	var planes: Array[Vector4] = []
	for i in 13:
		var y := 1.0 - (i + 0.5) / 13.0 * 2.0
		var a := i * 2.4 + m.rng.randf() * 0.9
		var n := Vector3(cos(a) * sqrt(1.0 - y * y), y + m.rng.randf_range(-0.2, 0.2), sin(a) * sqrt(1.0 - y * y)).normalized()
		planes.append(Vector4(n.x, n.y, n.z, m.rng.randf_range(0.74, 0.98)))
	var o := m.rng.randf() * 40.0
	var tone := m.rng.randf_range(-0.05, 0.05)
	var b := Basis.from_euler(turn)
	var before := m.glow
	m.glow = -1.75
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
		var sum := 0.0
		for p in planes:
			sum += pow(maxf(0.0, (p.x * d.x + p.y * d.y + p.z * d.z) / p.w), 16.0)
		return at + b * (d * size * pow(sum, -1.0 / 16.0)),
		func(_u: float, v: float, p: Vector3) -> Color:
			var q := p - at
			var c := color.darkened(0.30 * smoothstep(0.35, 0.95, v)).lightened(0.10 * smoothstep(0.5, 0.0, v))
			c = Color(c.r + tone, c.g + tone, c.b + tone)
			c = c.darkened(0.22 * smoothstep(0.80, 0.97, sin(q.y / size.y * 5.0 + sin(q.x * 2.1 + o) * 0.8 + q.z)))
			var patch := sin(q.x * 5.1 + o) * cos(q.z * 4.3 + o * 2.0) + 0.6 * sin(q.y * 7.0 + q.x * 3.0 + o) + 0.5 * (q.y / size.y) + 0.25 * (q.z - q.x) / size.x
			c = c.lerp(Color("b9762f"), 0.85 * lichen * smoothstep(0.55, 0.75, patch) * 2.0 * 0.5)
			return c.lerp(Color("c3c9a8"), 0.9 * lichen * smoothstep(-0.95, -1.15, patch + 0.3 * sin(q.x * 11.0 + q.z * 9.0))), true)
	m.glow = before


static func _lone_stone(which: int) -> MeshKit:
	var m := MeshKit.new(360 + which)
	stone(m, Vector3(0, 0.16, 0), [Vector3(0.62, 0.40, 0.46), Vector3(0.44, 0.52, 0.40), Vector3(0.80, 0.30, 0.52)][which], STONE, 0.9)
	return m


## Grown sideways by the wind: a twisted trunk, and tufts of small leaves streaming away from the sea.
static func _wind_tree(which: int) -> MeshKit:
	var m := MeshKit.new(380 + which)
	var bark := func(u: float, v: float, _p: Vector3) -> Color:
		return Color("6a5a4e").lerp(Color("b3a596"), 0.5 + 0.5 * sin(u * TAU * 2.0 + v * 14.0))
	var w := WIND
	var side := Vector3(-w.z, 0, w.x)
	var trunk := [Vector3(0, -0.1, 0), w * 0.06 + side * 0.08 + Vector3(0, 0.60, 0), w * 0.45 - side * 0.05 + Vector3(0, 1.20, 0), w * 1.10 + side * 0.06 + Vector3(0, 1.62, 0), w * 1.75 + Vector3(0, 1.80, 0)]
	if which == 1:
		trunk = [Vector3(0, -0.1, 0), w * -0.06 - side * 0.05 + Vector3(0, 0.8, 0), w * 0.28 + side * 0.12 + Vector3(0, 1.55, 0), w * 0.85 + side * 0.05 + Vector3(0, 2.10, 0), w * 1.45 - side * 0.1 + Vector3(0, 2.40, 0)]
	m.tube(trunk, [0.20, 0.14, 0.11, 0.08, 0.04], bark, 6, 9)
	var pads := [[2, -0.40, 0.42, 0.60], [2, 0.52, 0.62, 0.66], [3, -0.32, 0.45, 0.74], [3, 0.36, 0.78, 0.70], [4, 0.0, 0.32, 0.84]]
	for i in pads.size():
		var from: Vector3 = trunk[pads[i][0]]
		var at: Vector3 = from + side * pads[i][1] * 1.3 + Vector3(0, pads[i][2], 0) + w * 0.20
		m.tube([from - Vector3(0, 0.03, 0), from.lerp(at, 0.6) - Vector3(0, 0.05, 0), at], [0.06, 0.045, 0.02], bark, 4, 2)
		_pad(m, at + w * 0.1, pads[i][3], 0.06 * i)
	return m


## A cloud of leaves, blunt where the wind meets it and drawn out to a ragged tail behind.
static func _pad(m: MeshKit, at: Vector3, size: float, light: float) -> void:
	var w := WIND
	var side := Vector3(-w.z, 0, w.x)
	var o := m.rng.randf() * 20.0
	var c := m.vary(Color("757a50").lerp(Color("9a975e"), light * 2.0), 0.03)
	m.sway = 0.012
	m.surf(11, 6, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
		var rag := 1.0 + 0.13 * sin(u * TAU * 4.0 + o) * sin(v * PI) + 0.10 * sin(u * TAU * 3.0 + v * 9.0 + o)
		var tail := smoothstep(-0.3, 1.0, d.x)
		return at + (w * d.x * (0.72 + 0.60 * tail) + side * d.z * 0.74 * (1.0 - 0.35 * tail)) * size * rag + Vector3(0, d.y * (0.46 if d.y > 0.0 else 0.20) * size * (1.0 - 0.55 * tail) + 0.16 * size * d.x, 0),
		func(_u: float, v: float, p: Vector3) -> Color:
			return c.darkened(0.42 * smoothstep(0.45, 0.8, v)).lerp(Color("c9c083"), 0.55 * smoothstep(0.42, 0.05, v)).darkened(0.12 * float(sin(p.x * 9.0 + o) * sin(p.z * 8.0) > 0.2)), true)
	m.sway = 0.0
	for i in 16:
		var a := i * 2.4
		var d := w * (0.35 + 0.95 * absf(cos(a))) + side * sin(a) * 0.55
		var from := at + d * size * 0.72 + Vector3(0, 0.12 * size + 0.10 * sin(i * 1.7) * size, 0)
		m.blade(from, (w * 1.0 + d * 0.35 + Vector3(0, 0.22, 0)) * 0.34, 0.045, m.vary(Color("757a50")), Color("cdc48a"), 0.1, 0.03)


## A silver post, split by the weather and leaning.
static func post(m: MeshKit, at: Vector3, high: float, lean: Vector3) -> Vector3:
	var top := at + Vector3(0, high, 0) + lean
	var o := m.rng.randf() * 9.0
	m.glow = -1.75
	m.tube([at - Vector3(0, 0.25, 0), at + (top - at) * 0.5 + Vector3(0.02, 0, 0.015), top], [0.085, 0.075, 0.058], func(u: float, v: float, _p: Vector3) -> Color:
		return WOOD.lerp(Color("5e5148"), smoothstep(0.45, 0.95, sin(u * TAU * 3.0 + o + sin(v * 7.0)))).lerp(Color("c9c0b0"), 0.6 * smoothstep(0.7, 1.0, v)), 9, 6)
	m.glow = 0.0
	return top


## A dead tree with one long bare arm at `high`, where birds like to sit.
static func bare_branch(m: MeshKit, at: Vector3, high: float) -> void:
	var bark := func(u: float, v: float, _p: Vector3) -> Color: return WOOD.lerp(Color("5e5148"), 0.5 + 0.5 * sin(u * TAU * 2.0 + v * 11.0))
	var side := Vector3(-WIND.z, 0, WIND.x)
	m.glow = -1.75
	m.tube([at - Vector3(0, 0.1, 0), at + Vector3(-0.08, high * 0.5, 0.05), at + Vector3(0.05, high - 0.12, 0), at + WIND * 0.35 + Vector3(0, high + 0.45, 0)], [0.15, 0.11, 0.08, 0.02], bark, 7, 9)
	m.tube([at + Vector3(0.03, high - 0.30, 0), at + Vector3(-0.35, high - 0.05, 0.10), at + Vector3(-0.95, high, 0.12)], [0.07, 0.05, 0.02], bark, 6, 6)
	m.tube([at + Vector3(0.03, high - 0.30, 0), at + Vector3(0.40, high - 0.04, 0.10), at + Vector3(0.95, high + 0.02, 0.12)], [0.07, 0.05, 0.02], bark, 6, 6)
	m.tube([at + Vector3(-0.05, high * 0.55, 0), at + side * 0.4 + Vector3(0, high * 0.75, 0)], [0.05, 0.015], bark, 5, 3)
	m.glow = 0.0


static func rope(m: MeshKit, a: Vector3, b: Vector3, slack: float) -> void:
	m.glow = -1.75
	m.tube([a, a.lerp(b, 0.25) - Vector3(0, slack * 0.75, 0), a.lerp(b, 0.5) - Vector3(0, slack, 0), a.lerp(b, 0.75) - Vector3(0, slack * 0.75, 0), b], [0.020, 0.018, 0.018, 0.018, 0.020], func(u: float, v: float, _p: Vector3) -> Color:
		return Color("a08a62").lerp(Color("6e5c40"), 0.5 + 0.5 * sin(v * 90.0 + u * TAU)), 5, 12)
	m.glow = 0.0


## Flat stones that somebody balanced, with a driftwood pole through the heap and a strip of faded cloth in the wind.
static func cairn(m: MeshKit, at: Vector3) -> void:
	m.keep_shape = true
	for i in 7:
		var a := i * TAU / 7.0 + 0.2 * sin(i * 3.0)
		stone(m, at + Vector3(cos(a) * 0.80, 0.10, sin(a) * 0.80), Vector3(0.40, 0.34 + 0.08 * sin(i * 2.0), 0.36), STONE.lerp(Color("a8866e"), 0.25 * (i % 3)), 0.8, Vector3(0, a, 0.1), 12, 7)
	var y := at.y + 0.12
	var sizes := [[1.02, 0.30], [0.90, 0.24], [0.94, 0.20], [0.72, 0.25], [0.78, 0.17], [0.56, 0.21], [0.46, 0.16], [0.30, 0.20]]
	for i in sizes.size():
		var half: float = sizes[i][1]
		y += half * 0.80
		stone(m, Vector3(at.x + 0.09 * sin(i * 2.3), y, at.z + 0.08 * cos(i * 1.9)), Vector3(sizes[i][0], half, sizes[i][0] * 0.82),
				[STONE, Color("ab8f7a"), Color("8a8689"), Color("b3a99b")][i % 4], 0.9, Vector3(0.05 * sin(i * 1.7), i * 1.3, 0.05 * cos(i * 2.1)), 15, 7)
		y += half * 0.80
	var foot := at + Vector3(-0.35, 1.2, 0.30)
	var top := at + Vector3(-0.62, y - at.y + 1.05, 0.42)
	m.tube([foot, foot.lerp(top, 0.5) + Vector3(0.05, 0, 0), top], [0.055, 0.045, 0.030], WOOD.lightened(0.1), 7, 8)
	pennant(m, top - Vector3(0, 0.08, 0), 1.45, Color("a8472f"))


## A strip of cloth streaming from a point, torn at the end.
static func pennant(m: MeshKit, at: Vector3, long: float, color: Color) -> void:
	var side := Vector3(-WIND.z, 0, WIND.x)
	m.surf(12, 3, func(u: float, v: float) -> Vector3:
		var wave := sin(u * 7.5 + 0.4) * 0.13 * u
		var deep := 0.30 * (1.0 - 0.45 * u) * (1.0 - 0.25 * float(u > 0.99) * absf(v - 0.5))
		return at + WIND * long * u + side * wave + Vector3(0, -deep * v - 0.22 * u * u + 0.05 * sin(u * 9.0), 0),
		func(u: float, v: float, _p: Vector3) -> Color: return color.lerp(Color("d9a57e"), 0.55 * u + 0.1 * sin(v * 9.0)).darkened(0.15 * float(int(u * 12.0) % 4 == 0)), false, false,
		func(u: float, _v: float) -> float: return 0.01 + 0.10 * u)
