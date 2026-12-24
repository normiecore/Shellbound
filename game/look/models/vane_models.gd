class_name VaneModels
extends RefCounted
## The three weathervanes on Grass Shoulder, and the front door of the old shell that they keep. The vanes are cut out of
## sheet copper that has gone green: a crab, somebody small with a scarf, and a house with a door. Each is drawn round
## its pole, with its nose towards +X. In the landing's own space.

const FEET := [Vector3(-2.5, 0, 1.5), Vector3(3.5, 0, 2.5), Vector3(5.5, 0, 1.5)]  ## Where the poles stand. The ground gives the height.
const HIGH := [1.95, 2.25, 2.05]  ## From the ground to the middle of each vane.
const INTO_WIND := PI + 0.6435  ## The turn that points a nose at where the wind comes from: see ShoulderModels.WIND.
const COPPER := Color("5fa393")
const WORN := Color("c98a55")
const DARK := Color("3f6f68")
const IRON := Color("55565c")
const RED := Color("cf5140")
const STRING := Color("e6d5ae")

const DOOR := Vector3(0.93, 1.27, -0.60)  ## The middle of the door, on the ground outside. Its lower half is in the hill.
const DOOR_TURN := -0.5826  ## The way OldShell.MOUTH faces.
const DOOR_R := Vector2(0.98, 1.06)
const PAINT := Color("4b8a9b")
const BRASS := Color("d0a04c")


## A flat shape cut from sheet, from points in (along, up).
static func _sheet(m: MeshKit, points: Array, color: Color, thick := 0.03, z := 0.0) -> void:
	var middle := Vector2.ZERO
	for p: Vector2 in points:
		middle += p / points.size()
	for side: float in [-1.0, 1.0]:
		var c := Vector3(middle.x, middle.y, z + side * thick * 0.5)
		for i in points.size():
			var a: Vector2 = points[i]
			var b: Vector2 = points[(i + 1) % points.size()]
			m.quad(c, Vector3(a.x, a.y, c.z), Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, c.z), Vector3(b.x, b.y, c.z), color, c - Vector3(0, 0, side))
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		m.quad(Vector3(a.x, a.y, z - thick * 0.5), Vector3(b.x, b.y, z - thick * 0.5), Vector3(b.x, b.y, z + thick * 0.5), Vector3(a.x, a.y, z + thick * 0.5), color.darkened(0.12), Vector3(middle.x, middle.y, z))


static func _round(at: Vector2, r: Vector2, n := 14, from := 0.0, to := TAU) -> Array:
	var out := []
	for i in n:
		var a := lerpf(from, to, float(i) / (n if to - from >= TAU - 0.01 else n - 1))
		out.append(at + Vector2(cos(a), sin(a)) * r)
	return out


## What never turns: a pole of driftwood with an iron tip, a cross on it, and a ribbon that shows the wind.
static func poles(m: MeshKit, ground: Array) -> void:
	for i in 3:
		var foot: Vector3 = FEET[i] + Vector3(0, ground[i], 0)
		var top := foot + Vector3(0, HIGH[i], 0)
		ShoulderModels.post(m, foot, HIGH[i] - 0.52, Vector3.ZERO)
		m.stuff = "iron"
		m.stick(top - Vector3(0, 0.56, 0), top + Vector3(0, 0.05, 0), 0.026, IRON, 6)
		m.ball(top - Vector3(0, 0.50, 0), 0.060, IRON, 8, 5)
		for k in 3:  # Stones round the foot, to keep it up.
			var a := k * 2.1 + i
			ShoulderModels.stone(m, foot + Vector3(cos(a) * 0.17, 0.03, sin(a) * 0.17), Vector3(0.13, 0.10, 0.12), ShoulderModels.STONE, 0.6, Vector3(0, a, 0), 8, 5)
		# The ribbon, straight out in the wind. It is what the vane is measured by.
		var knot := top - Vector3(0, 0.40, 0)
		var way := ShoulderModels.WIND.normalized()
		var side := way.cross(Vector3.UP)
		m.stuff = "cloth"
		for tail in 2:
			var long := 0.95 - 0.25 * tail
			m.surf(12, 2, func(u: float, v: float) -> Vector3:
				return knot + way * (0.02 + u * long) + Vector3(0, -0.10 * tail - 0.05 * u - (v - 0.5) * 0.13, 0) + side * (0.075 * sin(u * 8.0 + tail * 1.7) * u + 0.03 * tail),
				RED if tail == 0 else RED.darkened(0.14), false, false, func(u: float, _v: float) -> float: return 0.16 * u)
		m.ball(knot, Vector3(0.05, 0.055, 0.05), RED.darkened(0.08), 7, 5)
		m.stuff = ""


## One vane about its pole: a rod with a nose and a tail, and the figure on top.
static func vane(m: MeshKit, which: int) -> void:
	m.keep_shape = true
	m.stuff = "iron"
	m.stick(Vector3(-0.62, 0, 0), Vector3(0.62, 0, 0), 0.022, WORN, 6)
	_sheet(m, [Vector2(0.86, 0), Vector2(0.58, 0.13), Vector2(0.64, 0), Vector2(0.58, -0.13)], WORN, 0.035)
	_sheet(m, [Vector2(-0.52, 0), Vector2(-0.64, 0.16), Vector2(-0.92, 0.19), Vector2(-0.80, 0), Vector2(-0.92, -0.19), Vector2(-0.64, -0.16)], COPPER, 0.03)
	m.ball(Vector3.ZERO, Vector3(0.052, 0.07, 0.052), IRON, 8, 6)
	match which:
		0:  # A crab with its claws up, walking ahead of the others.
			_sheet(m, _round(Vector2(-0.10, 0.27), Vector2(0.25, 0.21)), COPPER)
			for p: Array in [[0.17, DARK], [0.10, WORN]]:
				_sheet(m, _round(Vector2(-0.11, 0.28), Vector2(p[0], p[0] * 0.84), 12), p[1], 0.05 if p[0] > 0.15 else 0.07)
			_sheet(m, [Vector2(0.06, 0.12), Vector2(0.10, 0.26), Vector2(0.24, 0.28), Vector2(0.30, 0.18), Vector2(0.24, 0.09)], WORN, 0.045)
			for x: float in [0.17, 0.25]:
				m.stick(Vector3(x, 0.25, 0), Vector3(x + 0.03, 0.38, 0), 0.012, WORN, 5)
				m.ball(Vector3(x + 0.03, 0.40, 0), 0.034, DARK, 7, 5)
			_sheet(m, [Vector2(0.26, 0.16), Vector2(0.36, 0.20), Vector2(0.42, 0.33), Vector2(0.50, 0.30), Vector2(0.47, 0.20), Vector2(0.38, 0.11)], WORN, 0.045)
			for i in 3:
				m.stick(Vector3(0.02 + 0.10 * i, 0.11, 0), Vector3(-0.03 + 0.14 * i, 0.02, 0), 0.014, WORN, 5)
		1:  # Somebody small, running, with a scarf out behind.
			_sheet(m, [Vector2(-0.05, 0.42), Vector2(0.09, 0.42), Vector2(0.17, 0.15), Vector2(-0.14, 0.15)], COPPER)
			_sheet(m, _round(Vector2(0.05, 0.52), Vector2(0.095, 0.10)), WORN, 0.05)
			_sheet(m, _round(Vector2(0.035, 0.555), Vector2(0.105, 0.085), 9, 0.1, PI + 0.5), DARK, 0.06)
			_sheet(m, [Vector2(0.09, 0.45), Vector2(-0.05, 0.46), Vector2(-0.28, 0.52), Vector2(-0.44, 0.47), Vector2(-0.40, 0.41), Vector2(-0.26, 0.45), Vector2(-0.04, 0.39)], RED, 0.05)
			m.stick(Vector3(0.05, 0.36, 0.02), Vector3(0.26, 0.40, 0.02), 0.020, WORN, 5)
			m.stick(Vector3(0.06, 0.17, 0), Vector3(0.20, 0.02, 0), 0.022, WORN, 5)
			m.stick(Vector3(-0.05, 0.17, 0), Vector3(-0.20, 0.05, 0), 0.022, WORN, 5)
		2:  # A shell with a door in it, and a chimney.
			_sheet(m, _round(Vector2(-0.02, 0.25), Vector2(0.30, 0.25), 16), COPPER)
			_sheet(m, [Vector2(-0.26, 0.36), Vector2(-0.50, 0.44), Vector2(-0.22, 0.17)], COPPER.darkened(0.08))
			for i in 2:
				m.tube(_round(Vector2(-0.05, 0.26), Vector2(0.24, 0.20) * (1.0 - 0.4 * i), 9, 1.7, 4.6).map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, 0)), [0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022], DARK, 5, 10)
			_sheet(m, _round(Vector2(0.11, 0.13), Vector2(0.085, 0.13), 9, 0.0, PI) + [Vector2(0.025, 0.02), Vector2(0.195, 0.02)], WORN, 0.05)
			m.stick(Vector3(0.10, 0.44, 0), Vector3(0.10, 0.60, 0), 0.032, WORN, 6)
	m.stuff = ""
	m.keep_shape = false


## The little wheel on the nose, that goes round once the wind has hold of it. About its own middle, facing +X.
static func wheel(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "iron"
	for i in 4:
		var a := i * PI * 0.5
		var out := Vector3(0, cos(a), sin(a))
		var side := Vector3(0, -sin(a), cos(a))
		m.quad(out * 0.03, out * 0.19 + side * 0.02 + Vector3(0.03, 0, 0), out * 0.20 + side * 0.12 - Vector3(0.02, 0, 0), out * 0.05 + side * 0.05, WORN if i % 2 else RED, Vector3(-1, 0, 0))
		m.quad(out * 0.03, out * 0.19 + side * 0.02 + Vector3(0.03, 0, 0), out * 0.20 + side * 0.12 - Vector3(0.02, 0, 0), out * 0.05 + side * 0.05, WORN if i % 2 else RED, Vector3(1, 0, 0))
	m.ball(Vector3.ZERO, 0.035, BRASS, 7, 5)
	m.stuff = ""
	m.keep_shape = false


## One turn of kite string round the second.
static func coil(m: MeshKit) -> void:
	m.keep_shape = true
	m.stuff = "rope"
	var ring := []
	var thick := []
	for i in 13:
		var a := i * TAU / 12.0
		ring.append(Vector3(cos(a) * 0.30, 0.035 * sin(a * 2.0), sin(a) * 0.075))
		thick.append(0.017)
	m.tube(ring, thick, STRING, 5, 26)
	m.stuff = ""
	m.keep_shape = false


# --- The front door ---------------------------------------------------------------------------------------------------


## What grew over it and was blown in: about DOOR, looking out along +Z.
static func overgrown(m: MeshKit) -> void:
	m.glow = -1.75
	for i in 7:
		var x := lerpf(-0.95, 0.95, i / 6.0)
		ShoulderModels.stone(m, Vector3(x, 0.12 + 0.05 * sin(i * 2.3), 0.24 + 0.08 * cos(i * 1.9)), Vector3(0.27, 0.26 + 0.08 * sin(i * 1.7), 0.22), ShoulderModels.STONE, 0.8, Vector3(0, i * 1.3, 0.1), 9, 6)
	for i in 12:
		var a := lerpf(0.10, PI - 0.10, i / 11.0)
		var root := Vector3(cos(a) * 1.08, sin(a) * 1.18 + 0.02, 0.18)
		for k in 6:
			ShoulderModels.hang(m, root + Vector3((k - 2.5) * 0.055, 0, 0.012 * k), Vector3((k - 2.5) * 0.08, 0, 1).normalized(), (0.45 + 0.75 * sin(a)) * m.rng.randf_range(0.8, 1.15), 0.036)
	m.glow = 0.0


## The top half of a round door, about its hinge at x = 0, from the ground up. It opens towards +Z.
static func door(m: MeshKit) -> void:
	m.stuff = "wood"
	m.keep_shape = true
	var n := 9
	for i in n:
		var x := (i + 0.5) / n * 2.0 - 1.0
		var high := sqrt(1.0 - x * x * 0.97) * DOOR_R.y
		m.box(Vector3((x + 1.0) * DOOR_R.x, high * 0.5 - 0.06, 0), Vector3(DOOR_R.x * 2.0 / n - 0.012, high + 0.12, 0.07), m.vary(PAINT, 0.035), Vector3.ZERO, 0.004)
	m.box(Vector3(DOOR_R.x, 0.22, 0.05), Vector3(DOOR_R.x * 1.86, 0.11, 0.04), PAINT.darkened(0.2), Vector3.ZERO, 0.004)
	m.stuff = "brass"
	var ring := []  # A window in it, no bigger than a plate, and a knocker below that.
	for i in 13:
		ring.append(Vector3(DOOR_R.x + cos(i * TAU / 12.0) * 0.17, 0.70 + sin(i * TAU / 12.0) * 0.17, 0.045))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.028), BRASS, 6, 24)
	m.tube([Vector3(DOOR_R.x - 0.09, 0.43, 0.06), Vector3(DOOR_R.x - 0.10, 0.33, 0.09), Vector3(DOOR_R.x, 0.27, 0.10), Vector3(DOOR_R.x + 0.10, 0.33, 0.09), Vector3(DOOR_R.x + 0.09, 0.43, 0.06)], [0.018, 0.02, 0.026, 0.02, 0.018], BRASS, 6, 12)
	m.stuff = ""
	m.glow = 0.9
	m.ball(Vector3(DOOR_R.x, 0.70, 0.02), Vector3(0.155, 0.155, 0.03), Color("ffd98a"), 14, 6)
	m.glow = 0.0
	m.keep_shape = false


## Behind it: a warm dark, and steps going down.
static func way_in(m: MeshKit) -> void:
	m.keep_shape = true
	m.glow = 0.55
	m.surf(20, 5, func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * PI) * DOOR_R.x * v, sin(u * PI) * DOOR_R.y * v - 0.05, -0.10),
		func(_u: float, v: float, p: Vector3) -> Color: return Color("ffc877").lerp(Color("5a3426"), clampf(p.y * 0.8 + 0.35 * v, 0.0, 1.0)), false, false)
	m.glow = 0.0
	m.stuff = "stone"
	m.box(Vector3(0, 0.02, 0.10), Vector3(1.7, 0.12, 0.34), Color("c9b79a"), Vector3.ZERO, 0.012)
	m.stuff = ""
	m.keep_shape = false
