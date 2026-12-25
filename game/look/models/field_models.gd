class_name FieldModels
extends RefCounted
## What stands about in the three fields besides plants: the old plough, whole or not, what the tide leaves to be raked
## in, and the little gate that lets the creek into the circle in the dunes.

const GREY := Color("a08a72")
const IRON := Color("5d6a70")
const TEAL := Color("2f8f93")


## For tests/collect.gd.
static func make_all() -> void:
	for yes: bool in [false, true]:
		plough(yes)
		gate(yes)
	weed()


## A walking plough, with its nose towards +x. Broken, it has lost one handle and its beam lies beside it.
static func plough(whole: bool) -> ArrayMesh:
	var m := MeshKit.new(31)
	m.stuff = "wood"
	var heel := Vector3(-0.12, 0.10, 0.0)
	if whole:
		m.tube([heel, Vector3(0.22, 0.34, 0.0), Vector3(0.62, 0.40, 0.0), Vector3(0.80, 0.36, 0.0)], [0.050, 0.052, 0.044, 0.038], GREY, 9, 8)
	else:
		m.tube([Vector3(0.02, 0.05, 0.34), Vector3(0.42, 0.06, 0.30), Vector3(0.72, 0.05, 0.40)], [0.050, 0.048, 0.040], GREY, 9, 6)
	for side: float in ([-1.0, 1.0] if whole else [-1.0]):
		m.tube([heel + Vector3(0, 0.02, 0.05 * side), Vector3(-0.42, 0.50, 0.15 * side), Vector3(-0.66, 0.74, 0.18 * side), Vector3(-0.80, 0.77, 0.18 * side)],
			[0.036, 0.034, 0.030, 0.034], GREY.lightened(0.06), 8, 8)
	if whole:
		m.stick(Vector3(-0.42, 0.50, -0.15), Vector3(-0.42, 0.50, 0.15), 0.020, GREY.darkened(0.1), 7)
		# The new piece of wood, bound on with cord.
		m.tube([Vector3(0.10, 0.22, 0.0), Vector3(0.12, 0.29, 0.0)], [0.062, 0.062], Color("e8d6ae"), 9, 1)
	m.stuff = "iron"
	# The share, a curled leaf of iron.
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var along := lerpf(-0.18, 0.30, v)
		var wide := 0.20 * sin(PI * clampf(v * 0.85 + 0.12, 0.0, 1.0))
		return Vector3(along, 0.02 + 0.20 * u + 0.05 * sin(v * PI), wide * u * u - 0.02 * (1.0 - u)), IRON, false, true)
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var along := lerpf(-0.18, 0.30, v)
		var wide := 0.20 * sin(PI * clampf(v * 0.85 + 0.12, 0.0, 1.0))
		return Vector3(along, 0.02 + 0.20 * u + 0.05 * sin(v * PI), wide * u * u - 0.02 * (1.0 - u) - 0.018), IRON.darkened(0.2), false, false)
	m.stuff = ""
	return m.mesh()


## Seaweed the tide has left in a heap, with a rake stuck in it.
static func weed() -> ArrayMesh:
	var m := MeshKit.new(32)
	var brown := Color("6d5a2c")
	var green := Color("5f8a3c")
	m.ball(Vector3(0, 0.06, 0), Vector3(0.40, 0.15, 0.30), brown.darkened(0.15), 14, 6, 0.10)
	for i in 26:
		var a := m.rng.randf() * TAU
		var r := sqrt(m.rng.randf())
		var c := m.vary(brown.lerp(green, m.rng.randf()), 0.08)
		m.blade(Vector3(cos(a) * r * 0.34, 0.15 * (1.0 - r * 0.7), sin(a) * r * 0.25), Vector3(cos(a) * 0.26, m.rng.randf_range(-0.02, 0.14), sin(a) * 0.22), 0.055, c, c.lightened(0.22), 0.5, 0.0)
	m.stuff = "wood"
	m.tube([Vector3(0.05, 0.08, -0.02), Vector3(0.22, 0.98, -0.16)], [0.022, 0.020], GREY.lightened(0.08), 8, 1)
	m.stick(Vector3(-0.12, 0.10, 0.04), Vector3(0.22, 0.12, -0.08), 0.022, GREY, 7)
	m.stuff = ""
	return m.mesh()


## Two posts and a board between them, which is up once the water runs.
static func gate(up: bool) -> ArrayMesh:
	var m := MeshKit.new(33)
	m.stuff = "wood"
	for side: float in [-1.0, 1.0]:
		m.tube([Vector3(0.34 * side, -0.2, 0), Vector3(0.34 * side, 0.74, 0)], [0.055, 0.046], GREY.darkened(0.1), 9, 1)
	m.stick(Vector3(-0.38, 0.70, 0), Vector3(0.38, 0.70, 0), 0.036, GREY, 8)
	m.box(Vector3(0, 0.50 if up else 0.17, 0.0), Vector3(0.58, 0.32, 0.05), TEAL)
	m.stick(Vector3(0, 0.60 if up else 0.30, 0.0), Vector3(0, 0.96 if up else 0.66, 0.0), 0.022, GREY.lightened(0.08), 7)
	m.stick(Vector3(-0.09, 0.96 if up else 0.66, 0.0), Vector3(0.09, 0.96 if up else 0.66, 0.0), 0.022, GREY.lightened(0.08), 7)
	m.stuff = ""
	return m.mesh()


## The creek, from the gate down the steps along `way` (x and z), on whatever `floor_at` says. `to` is how far it has got.
static func creek(way: Array, floor_at: Callable, to := 1.0) -> ArrayMesh:
	var m := MeshKit.new(34)
	m.glow = -0.3
	m.surf(4, 44, func(u: float, v: float) -> Vector3:
		var f := v * to * (way.size() - 1)
		var i := mini(int(f), way.size() - 2)
		var c: Vector2 = (way[i] as Vector2).lerp(way[i + 1], f - i)
		var x := c.x + (u - 0.5) * (0.44 + 0.12 * sin(v * to * 17.0))
		return Vector3(x, maxf(floor_at.call(c.x, c.y), floor_at.call(x, c.y)) + 0.045, c.y),
		func(u: float, v: float, _q: Vector3) -> Color: return Color("3b9aa0").lerp(Color("c5efe2"), clampf(absf(u - 0.5) + 0.25 * maxf(0.0, sin(v * to * 60.0)), 0.0, 1.0)), false, false)
	m.glow = 0.0
	return m.mesh()
