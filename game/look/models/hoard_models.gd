class_name HoardModels
extends RefCounted
## The gull's row of things at River Mouth, on a plank off some boat, and the tracks a turtle leaves in the sand.

const SIZE := 1.4  ## Larger than life, or nobody could tell what they are.
const STEP := 0.152  ## Metres from one thing to the next.
const WOOD := Color("8f7a62")
const PEG := Color("e3bf86")
const BRASS := Color("c99a45")


## Everything in it, in one drawing. x runs along the row and the plank lies on y = 0.
static func row(things: Array[String], most: int) -> MeshKit:
	var m := MeshKit.new(83)
	var long := most * STEP * 0.5 + 0.16
	for x: float in [-long * 0.72, long * 0.70]:  # Two stones under it, so that it stays dry.
		m.ball(Vector3(x, 0.03, 0), Vector3(0.13, 0.07, 0.15), Color("8d8a80"), 8, 5, 0.12)
	m.box(Vector3(0, 0.105, 0), Vector3(long * 2.0, 0.045, 0.26), m.vary(WOOD, 0.03), Vector3(0, 0.02, 0.012), 0.02)
	m.tube([Vector3(long - 0.05, 0.13, 0.10), Vector3(long + 0.08, 0.07, 0.16), Vector3(long + 0.13, 0.015, 0.10), Vector3(long + 0.05, 0.012, 0.0)], [0.014, 0.014, 0.014, 0.010], Color("c9a567"), 5, 10)
	for i in things.size():
		var at := Vector3((i - (most - 1) * 0.5) * STEP, 0.130, 0.018 * sin(i * 2.3))
		m.xf = Transform3D(Basis(Vector3.UP, 0.22 * sin(i * 3.7)).scaled(Vector3.ONE * SIZE), at)
		match things[i]:
			"door_knob": _knob(m)
			"jar_lid": _lid(m)
			"thimble": _thimble(m)
			"glasses": _glasses(m)
			"domino": _domino(m)
			"bell": _bell(m)
			"cork": _cork(m)
			"peg": _peg(m, i)
			"leaf": _leaf(m)
	m.xf = Transform3D.IDENTITY
	return m


## A china door knob with a painted ring.
static func _knob(m: MeshKit) -> void:
	m.tube([Vector3.ZERO, Vector3(0, 0.012, 0), Vector3(0, 0.040, 0)], [0.036, 0.030, 0.014], BRASS, 9, 3)
	m.ball(Vector3(0, 0.074, 0), Vector3(0.046, 0.038, 0.046), func(_u: float, v: float, _p: Vector3) -> Color: return Color("3f6f9c") if v > 0.22 and v < 0.36 else Color("f4ecdb"), 12, 9)


## The lid of a jam tin, leaning on nothing much.
static func _lid(m: MeshKit) -> void:
	m.surf(16, 4, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.046, 0.056, 0.056, 0.050][roundi(v * 4.0)]
		var y: float = [0.016, 0.016, 0.020, 0.0, 0.0][roundi(v * 4.0)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color: return Color("2f6fa3") if v > 0.4 or absf(u - 0.5) > 0.06 and v > 0.2 else Color("f1e4c4"), true)


static func _thimble(m: MeshKit) -> void:
	m.tube([Vector3.ZERO, Vector3(0, 0.008, 0), Vector3(0, 0.045, 0), Vector3(0, 0.056, 0)], [0.029, 0.025, 0.020, 0.010], Color("b9bcc0"), 9, 5)


## Both arms folded back, and looking out to sea.
static func _glasses(m: MeshKit) -> void:
	var was := m.xf
	for s: float in [-1.0, 1.0]:
		m.xf = was * Transform3D(Basis.from_scale(Vector3(0.70, 0.70, 0.70)), Vector3(s * 0.031, 0, 0))
		_glass(m, s)
	m.xf = was
	m.stick(Vector3(-0.006, 0.034, 0), Vector3(0.006, 0.034, 0), 0.0036, Color("5a3d33"), 5)


static func _glass(m: MeshKit, s: float) -> void:
	var ring := []
	for i in 13:
		ring.append(Vector3(cos(i * TAU / 12.0) * 0.038, 0.044 + sin(i * TAU / 12.0) * 0.036, 0))
	m.tube(ring, range(13).map(func(_i: int) -> float: return 0.0055), Color("5a3d33"), 5, 24)
	m.stick(Vector3(s * 0.036, 0.050, 0), Vector3(s * 0.040, 0.012, -0.075), 0.0050, Color("5a3d33"), 5)
	m.ball(Vector3(0, 0.044, 0), Vector3(0.036, 0.034, 0.003), Color("cfe0dc"), 10, 5)


static func _domino(m: MeshKit) -> void:
	m.box(Vector3(0, 0.045, 0), Vector3(0.046, 0.090, 0.016), Color("f1e8d4"), Vector3(-0.10, 0, 0), 0.004)
	for i in 12:  # The double six.
		var p := [-0.011 if i % 2 == 0 else 0.011, 0.012 + 0.0125 * (i >> 1) + (0.006 if i > 5 else 0.0)]
		m.ball(Vector3(p[0], p[1], 0.0105 - (p[1] - 0.045) * 0.10), Vector3(0.0042, 0.0042, 0.0022), Color("33302f"), 6, 3)


static func _bell(m: MeshKit) -> void:
	m.tube([Vector3.ZERO, Vector3(0, 0.012, 0), Vector3(0, 0.040, 0), Vector3(0, 0.056, 0)], [0.039, 0.031, 0.024, 0.008], BRASS, 10, 6)
	m.ball(Vector3(0, 0.064, 0), 0.010, BRASS.lightened(0.15), 7, 4)


static func _cork(m: MeshKit) -> void:
	m.tube([Vector3.ZERO, Vector3(0, 0.058, 0)], [0.020, 0.025], Color("c99b68"), 9, 1)
	m.ball(Vector3(0, 0.058, 0), Vector3(0.025, 0.004, 0.025), Color("d9b07e"), 9, 3)


## A plain one, off somebody's seat.
static func _leaf(m: MeshKit) -> void:
	m.surf(8, 6, func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * 0.060 * sin(v * PI) * (1.15 - 0.4 * v), 0.006 + 0.018 * absf(u - 0.5) + 0.012 * v * v, 0.055 - v * 0.110), func(u: float, _v: float, _p: Vector3) -> Color: return Color("c9a24c") if absf(u - 0.5) < 0.07 else Color("8f8a3c"), false)
	m.stick(Vector3(0, 0.006, 0.055), Vector3(0.006, 0.008, 0.080), 0.0022, Color("8a6a3c"), 4)


## What lies there when everything has gone back: a bun on a clean bit of sand.
static func bun() -> MeshKit:
	var m := MeshKit.new(85)
	m.surf(18, 3, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v * 0.62, 0.012 * (1.0 - v), sin(u * TAU) * v * 0.24), Color("e8cf9c"), true)
	m.ball(Vector3(0.05, 0.055, 0.02), Vector3(0.085, 0.060, 0.080), func(_u: float, v: float, _p: Vector3) -> Color: return Color("b9713a").lerp(Color("ecc98c"), smoothstep(0.35, 0.75, v)), 14, 9)
	return m


## A clothes peg, stood up on its legs beside the one before, with none of them quite straight.
static func _peg(m: MeshKit, i: int) -> void:
	peg(m, Vector3(0, 0.0, 0), Vector3(0, 0, 0.09 * sin(i * 5.1)))


static func peg(m: MeshKit, at: Vector3, turn := Vector3.ZERO) -> void:
	var was := m.xf
	m.xf = was * Transform3D(Basis.from_euler(turn), at)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 0.013, 0.036, 0), Vector3(0.012, 0.074, 0.018), PEG, Vector3(0, 0, -s * 0.10), 0.004)
	m.ball(Vector3(0, 0.082, 0), Vector3(0.017, 0.016, 0.014), PEG.lightened(0.08), 8, 5)
	m.xf = was


## A turtle's way up from the sea: her weight down the middle, and a flipper mark on either side for every heave. `ground` gives
## the height at x and z.
static func tracks(path: PackedVector2Array, ground: Callable) -> MeshKit:
	var m := MeshKit.new(84)
	var wet := Color("b9945f")
	var gone := 0.0
	var next := 0.0
	for i in path.size() - 1:
		var a := path[i]
		var b := path[i + 1]
		var way := (b - a).normalized()
		var side := Vector2(-way.y, way.x)
		var long := a.distance_to(b)
		var at := func(p: Vector2) -> Vector3: return Vector3(p.x, float(ground.call(p.x, p.y)) + 0.014, p.y)
		m.surf(2, maxi(2, ceili(long / 0.2)), func(u: float, v: float) -> Vector3: return at.call(a.lerp(b, v) + side * (u - 0.5) * 0.30), wet.lightened(0.10))
		while next < gone + long:
			var middle := a + way * (next - gone)
			for s: float in [-1.0, 1.0]:
				m.surf(4, 2, func(u: float, v: float) -> Vector3:
					var off := lerpf(0.20, 0.47, u)
					var back := 0.13 * sin(u * PI * 0.8) + (v - 0.5) * 0.10 * sin(PI * lerpf(0.15, 0.95, u))
					return at.call(middle + side * s * off - way * back), wet, false, true)
			next += 0.24
		gone += long
	return m
