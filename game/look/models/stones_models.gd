class_name StonesModels
extends RefCounted
## Skimming stones: the heap at the water, the stones in it, and whoever takes an interest in where they go.

## Flat slate, speckled, one with a white ring, a warm brown one, a round one, a bit of blue plate, sea glass.
const KINDS := 7
const PLATE := 5
const GLASS := 6
const DARK := Color("2b2430")
const LOOKS := [[Vector3(0.150, 0.042, 0.125), Color("66727f")], [Vector3(0.140, 0.052, 0.130), Color("b9ab98")], [Vector3(0.150, 0.054, 0.125), Color("4f5a66")],
	[Vector3(0.155, 0.045, 0.115), Color("b4694c")], [Vector3(0.118, 0.080, 0.112), Color("93a0a0")], [Vector3(0.14, 0.03, 0.12), Color("f4efe2")], [Vector3(0.130, 0.050, 0.110), Color("5fc4a4")]]


## Everything once, so that better copies can be made of it.
static func make_all() -> void:
	heap().mesh()
	for kind in KINDS:
		stone(kind).mesh()
	fish().mesh()
	for part in 3:
		gull(part).mesh()


## One stone, lying flat round its own middle. Stones have a thick rounded edge and a little of the light of the sea at night.
static func stone(kind: int) -> MeshKit:
	var m := MeshKit.new(40 + kind)
	_stone(m, kind, Transform3D.IDENTITY, 1.0, 34, 20)
	return m


static func _stone(m: MeshKit, kind: int, at: Transform3D, size: float, nu := 14, nv := 9) -> void:
	var half: Vector3 = LOOKS[kind][0] * size
	var main: Color = LOOKS[kind][1]
	m.xf = at
	m.glow = -0.08
	if kind == PLATE:
		_plate(m, size, nu * 2, nv)
	else:
		var o := m.rng.randf() * 9.0
		m.surf(nu, nv, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var t := v * PI
			# Flatter than an egg on both sides, and not quite round.
			var out := pow(maxf(sin(t), 0.0), 0.62) * (1.0 + 0.05 * sin(a * 2.0 + o) + 0.03 * sin(a * 3.0 - o))
			return Vector3(cos(a) * out, cos(t) * (1.0 + 0.10 * cos(a + o)), sin(a) * out) * half,
			_paint(kind, main, half), true)
	m.xf = Transform3D.IDENTITY
	m.glow = 0.0


static func _paint(kind: int, main: Color, half: Vector3) -> Callable:
	return func(_u: float, _v: float, q: Vector3) -> Color:
		var p := q / half
		var edge := smoothstep(0.55, 1.0, Vector2(p.x, p.z).length())
		var c := main.darkened(0.22 * edge)
		match kind:
			1:  # Speckled like an egg.
				var s := sin(p.x * 17.0 + sin(p.z * 9.0) * 2.0) * sin(p.z * 19.0 + sin(p.x * 11.0) * 2.0)
				c = Color("5a4c48") if s > 0.62 else c
			2:  # A white ring right round it.
				var off := absf(p.x * 0.92 + p.z * 0.30 - 0.18 + 0.06 * sin(p.z * 5.0))
				c = c.lerp(Color("fbf6ea"), smoothstep(0.27, 0.19, off))
			3:
				c = c.lerp(Color("8c4a3a"), 0.6 * smoothstep(0.3, 0.8, sin(p.z * 8.0 + sin(p.x * 3.0))))
			6:
				c = c.lerp(Color("c9f2dc"), 0.5 * smoothstep(0.2, -0.9, p.x + p.z * 0.4))
		return c


## A corner of somebody's plate, its broken edges worn round, blue bands on the glaze.
static func _plate(m: MeshKit, size: float, nu: int, nv: int) -> void:
	var corners := [Vector2(-0.15, -0.09), Vector2(-0.02, -0.135), Vector2(0.14, -0.07), Vector2(0.10, 0.11), Vector2(-0.08, 0.10)]
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		var x := u * corners.size()
		var i := int(x) % corners.size()
		var k := smoothstep(0.0, 1.0, x - floorf(x))
		var rim: Vector2 = corners[i].lerp(corners[(i + 1) % corners.size()], k)
		var t := v * PI
		var out := pow(maxf(sin(t), 0.0), 0.45)
		return Vector3(rim.x * out, 0.026 * cos(t) + 0.16 * rim.x * rim.x * out * out, rim.y * out) * size,
		func(_u: float, v: float, q: Vector3) -> Color:
			var r := Vector2(q.x + 0.25, q.z * 0.9).length() / size
			var c := Color("f6f1e4")
			c = Color("2f5fa8") if absf(r - 0.27) < 0.030 else (Color("6f97cc") if absf(r - 0.345) < 0.016 or absf(r - 0.17) < 0.014 else c)
			return c.darkened(0.12) if v > 0.55 else c, true)


## A small heap with three set on top of one another, so it can be told from the stones that belong to the beach.
static func heap() -> MeshKit:
	var m := MeshKit.new(77)
	var order := [0, 3, 1, 0, 4, 2, 0, 1, 3]
	for i in order.size():
		var a := i * TAU / order.size() + m.rng.randf_range(-0.15, 0.15)
		var tilt := Basis(Vector3(-sin(a), 0, cos(a)), -0.20)
		_stone(m, order[i], Transform3D(tilt * Basis(Vector3.UP, m.rng.randf() * TAU), Vector3(cos(a) * 0.27, 0.055, sin(a) * 0.25)), 1.25)
	for i in 5:
		var a := i * TAU / 5.0 + 0.4
		_stone(m, [3, 0, 1, 2, 0][i], Transform3D(Basis(Vector3(-sin(a), 0, cos(a)), -0.16) * Basis(Vector3.UP, m.rng.randf() * TAU), Vector3(cos(a) * 0.14, 0.135, sin(a) * 0.13)), 1.2)
	var y := 0.215
	for each: Array in [[0, 1.45, 0.1], [3, 1.15, 0.9], [2, 0.9, 0.25]]:
		_stone(m, each[0], Transform3D(Basis(Vector3.UP, each[2]) * Basis(Vector3.RIGHT, 0.04), Vector3(0.01 * each[1], y, 0)), each[1])
		y += 0.088 * each[1]
	_stone(m, PLATE, Transform3D(Basis(Vector3(0.4, 0.2, 1).normalized(), 0.85), Vector3(-0.36, 0.10, 0.20)), 1.1)
	_stone(m, GLASS, Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.10, 0.045, 0.45)), 0.9)
	return m


## A round, thoughtful fish, upright in the water as far as its chin. Its middle is at the surface.
static func fish() -> MeshKit:
	var m := MeshKit.new(78)
	var back := Color("3f8f9c")
	var front := Color("f6dcae")
	m.glow = -0.18
	m.tube([Vector3(0, -0.62, -0.10), Vector3(0, -0.15, -0.02), Vector3(0, 0.20, 0.0), Vector3(0, 0.44, 0.05)], [0.16, 0.30, 0.29, 0.13],
			func(_u: float, _v: float, q: Vector3) -> Color:
				var c := back.lerp(front, smoothstep(0.02, 0.12, q.z + 0.10 * (0.3 - q.y)))
				return c.lerp(Color("2d6a78"), 0.7 * smoothstep(0.75, 0.95, sin(q.y * 26.0)) * smoothstep(0.0, -0.1, q.z)), 18, 18)
	m.tube([Vector3(-0.10, 0.36, 0.17), Vector3(0, 0.39, 0.235), Vector3(0.10, 0.36, 0.17)], [0.026, 0.040, 0.026], Color("e58a6a"), 8, 10)
	m.tube([Vector3(-0.09, 0.32, 0.19), Vector3(0, 0.325, 0.235), Vector3(0.09, 0.32, 0.19)], [0.022, 0.034, 0.022], Color("cf6f56"), 8, 10)
	m.glow = 0.0
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.215, 0.30, 0.10), 0.105, Color("fffaf0"), 14, 10)
		m.ball(Vector3(s * 0.262, 0.305, 0.150), 0.062, DARK, 12, 8)
		m.ball(Vector3(s * 0.272, 0.335, 0.195), 0.020, Color(1.3, 1.3, 1.25), 6, 5)
		m.surf(6, 4, func(u: float, v: float) -> Vector3:
			return Vector3(s * (0.24 + u * 0.24), 0.0 + (v - 0.5) * 0.22 * (0.5 + u) + 0.05 * u, 0.02 - 0.10 * u), Color("e58a6a"), false, false)
	for i in 4:
		m.blade(Vector3(0, 0.02 + i * 0.09, -0.26 + 0.02 * i), Vector3(0, 0.13, -0.13), 0.035, Color("e58a6a"), Color("f2b48c"), 0.0, 0.0)
	return m


## A gull in the air: 0 is the body, 1 and 2 the wings, each drawn from its own shoulder outwards.
static func gull(part: int) -> MeshKit:
	var m := MeshKit.new(80 + part)
	var white := Color("fbf7ee")
	m.glow = -2.7  # Readable from behind, against a bright sky.
	if part == 0:
		m.tube([Vector3(0, 0.02, -0.52), Vector3(0, 0.0, -0.22), Vector3(0, 0, 0.12), Vector3(0, 0.05, 0.36), Vector3(0, 0.05, 0.50)], [0.03, 0.12, 0.155, 0.095, 0.05], white, 14, 18)
		m.surf(8, 2, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * (0.12 + 0.24 * v), 0.02, -0.44 - 0.24 * v), white, false, false)
		m.tube([Vector3(0, 0.045, 0.50), Vector3(0, 0.035, 0.60), Vector3(0, 0.005, 0.64)], [0.036, 0.024, 0.008], Color("e8923c"), 8, 6)
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.068, 0.085, 0.43), 0.024, DARK, 8, 6)
		return m
	var s := -1.0 if part == 1 else 1.0
	m.surf(14, 6, func(u: float, v: float) -> Vector3:
		var deep := lerpf(0.36, 0.05, pow(u, 1.5))
		var z := 0.10 + 0.20 * sin(minf(u, 0.6) / 0.6 * PI * 0.5) - 0.42 * smoothstep(0.45, 1.0, u)
		return Vector3(s * u * 1.05, 0.10 * sin(u * PI) + 0.05 * sin(v * PI) * (1.0 - u), z - v * deep),
		func(u: float, v: float, _q: Vector3) -> Color: return DARK if u > 0.80 else (Color("aab6c2") if v < 0.72 else white), false, false)
	return m
