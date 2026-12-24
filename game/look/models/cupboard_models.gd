class_name CupboardModels
extends RefCounted
## What Washing Cove's story needs: the stairs up the side of Nell's hut with a cupboard under them, the basket by the
## washing line, the inside of the cupboard, six round boxes one inside the other, and what is in the last.

const HUT := Vector2i(13, 6)
const TURNED := -0.45  ## The way the hut stands, as in world/dress/washing_cove.gd.
const DOOR := Vector3(-1.93, 0.02, -0.18)  ## The hinge, in the hut's own space.
const DOOR_SIZE := Vector2(0.62, 1.02)
const BASKET := Vector2i(5, 7)
const LATCH := Vector3(-1.97, 1.32, -0.62)  ## Where the end of the washing line comes in.

const CREAM := Color("f7f3e6")
const INK := Color("1c3a8c")
const WOOD := Color("a98a63")
const CLOTHS := [Color("a2452f"), Color("33687c"), Color("cf962f"), Color("f3ead6"), Color("7fa35a"), Color("8fb0b4")]
const BOXES := [Vector2(0.62, 0.56), Vector2(0.52, 0.47), Vector2(0.425, 0.385), Vector2(0.34, 0.31), Vector2(0.265, 0.245), Vector2(0.20, 0.19)]  ## Radius and height, without the lid.
const RIMS := [Color("33687c"), Color("a2452f"), Color("cf962f"), Color("7fa35a"), Color("8a6a9a"), Color("c9614a")]
const LID := 0.10
const TOWER := Vector3(-0.22, 0.0, -0.15)  ## Where the boxes stand in the cupboard.
const BY_BOXES := Vector2i(1, 0)
const ENTRY := Vector2i(1, 1)
const EXIT := Vector3(1.42, 0.75, 0.55)
const CUP := 0.20  ## How high it is in the cupboard.


static func hut_xf(shore: Shore) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, TURNED), shore.at(HUT))


# --- Outside ----------------------------------------------------------------------------------------------------------


## Steps up the side of the hut to a hatch under the roof, boarded in underneath. In the hut's own space.
static func stairs(m: MeshKit, xf: Transform3D) -> void:
	var before := m.xf
	m.xf = before * xf
	var steps := 6
	for i in steps:
		var y := 0.22 * (i + 1)
		var z := 0.80 - 0.27 * i
		m.box(Vector3(-1.62, y, z), Vector3(0.62, 0.07, 0.31), m.vary(WOOD, 0.05), Vector3.ZERO, 0.008)
		m.box(Vector3(-1.60, (y - 0.3) * 0.5, z - 0.02), Vector3(0.54, y + 0.26, 0.26), m.vary(Color("cfc7b4"), 0.04), Vector3.ZERO, 0.0)
	m.box(Vector3(-1.62, 1.37, -0.83), Vector3(0.62, 0.07, 0.34), WOOD, Vector3.ZERO, 0.008)
	# The hatch at the top, and a rail to hold.
	m.box(Vector3(-1.335, 1.68, -0.62), Vector3(0.06, 0.52, 0.50), CLOTHS[1], Vector3.ZERO, 0.006)
	m.stick(Vector3(-1.90, 0.22, 0.88), Vector3(-1.90, 0.92, 0.88), 0.035, CLOTHS[3], 6)
	m.stick(Vector3(-1.90, 1.32, -0.92), Vector3(-1.90, 2.02, -0.92), 0.035, CLOTHS[3], 6)
	m.stick(Vector3(-1.90, 0.90, 0.92), Vector3(-1.90, 2.00, -0.96), 0.030, CLOTHS[2], 6)
	# The cupboard, and the frame of its door.
	for z: float in [DOOR.z + 0.03, DOOR.z - DOOR_SIZE.x - 0.03]:
		m.box(Vector3(-1.90, 0.50, z), Vector3(0.09, 1.10, 0.07), CREAM, Vector3.ZERO, 0.004)
	m.box(Vector3(-1.90, 1.09, DOOR.z - DOOR_SIZE.x * 0.5), Vector3(0.10, 0.08, DOOR_SIZE.x + 0.20), CREAM, Vector3.ZERO, 0.004)
	m.box(Vector3(-1.885, 0.52, DOOR.z - DOOR_SIZE.x * 0.5), Vector3(0.03, 1.02, DOOR_SIZE.x), Color("3b2c28"), Vector3.ZERO, 0.0)
	# The wheel the washing line runs over on its way to the latch.
	m.box(LATCH + Vector3(0.10, 0.06, 0), Vector3(0.20, 0.06, 0.05), WOOD, Vector3.ZERO, 0.004)
	m.ball(LATCH, Vector3(0.035, 0.085, 0.085), CLOTHS[2], 10, 6)
	m.xf = before


## The door, from its hinge: it is drawn along -z, and opens outwards.
static func door(m: MeshKit) -> void:
	for i in 3:
		m.box(Vector3(0, DOOR_SIZE.y * 0.5, -(i + 0.5) * DOOR_SIZE.x / 3.0), Vector3(0.05, DOOR_SIZE.y - 0.02, DOOR_SIZE.x / 3.0 - 0.012), m.vary(CLOTHS[0], 0.05), Vector3.ZERO, 0.004)
	for y: float in [0.20, 0.80]:
		m.box(Vector3(-0.035, y, -DOOR_SIZE.x * 0.5), Vector3(0.03, 0.09, DOOR_SIZE.x - 0.06), CLOTHS[2], Vector3.ZERO, 0.004)
	m.ball(Vector3(-0.06, 0.52, -DOOR_SIZE.x + 0.09), 0.045, CREAM, 8, 5)


## A round washing basket with more in it than it was made for.
static func basket(m: MeshKit, at: Vector3) -> void:
	var before := m.xf
	m.xf = before * Transform3D(Basis(Vector3.UP, 0.3), at)
	m.surf(18, 6, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.27, 0.37, v) + 0.012 * sin(v * 30.0)
		return Vector3(cos(u * TAU) * r, v * 0.36, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color: return Color("c9a467") if (int(u * 18.0) + int(v * 6.0)) % 2 else Color("b58d50"), true, true)
	for i in 5:
		var a := i * 1.3
		m.ball(Vector3(cos(a) * 0.15, 0.36 + 0.03 * (i % 2), sin(a) * 0.15), Vector3(0.19, 0.10, 0.16), CLOTHS[i], 9, 5, 0.12)
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.36, 0.30, -0.10), Vector3(s * 0.45, 0.42, -0.06), Vector3(s * 0.45, 0.42, 0.06), Vector3(s * 0.36, 0.30, 0.10)], [0.022, 0.022, 0.022, 0.022], Color("b58d50"), 5, 8)
	m.xf = before


## The frame of the old picture, 1.6 across, about its middle. What is in it is laid on by the washing.
static func frame(m: MeshKit) -> void:
	m.keep_shape = true
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(0, s * 0.525, 0), Vector3(1.72, 0.075, 0.05), WOOD, Vector3.ZERO, 0.004)
		m.box(Vector3(s * 0.825, 0, 0), Vector3(0.075, 1.0, 0.05), WOOD, Vector3.ZERO, 0.004)
	m.box(Vector3(0, 0, -0.012), Vector3(1.6, 1.0, 0.015), CREAM, Vector3.ZERO, 0.0)


# --- Inside -------------------------------------------------------------------------------------------------------------


static func at(t: Vector2i) -> Vector3:
	return Vector3(t.x * 0.92, 0, t.y * 0.62 + 0.18)


static func can_walk(t: Vector2i) -> bool:
	return t in [BY_BOXES, ENTRY]


## How high the underside of the stairs is over a point.
static func under(x: float) -> float:
	return 3.05 - 0.62 * x


static func room(m: MeshKit) -> void:
	m.keep_shape = true
	var wall := Color("8fb0b4")
	for i in 13:
		var x := -1.92 + 0.32 * i
		m.box(Vector3(x, 2.3, -1.25), Vector3(0.31, 4.8, 0.06), m.vary(wall, 0.045), Vector3.ZERO, 0.0)
	for i in 10:
		m.box(Vector3(0, -0.03, -1.4 + 0.34 * i), Vector3(4.6, 0.06, 0.33), m.vary(WOOD.darkened(0.12), 0.05), Vector3.ZERO, 0.0)
	for s: float in [-1.0, 1.0]:
		for i in 10:
			m.box(Vector3(s * 1.95, 2.3, -1.4 + 0.34 * i), Vector3(0.06, 4.8, 0.33), m.vary(wall.darkened(0.10), 0.045), Vector3.ZERO, 0.0)
	# The stairs from below. Somebody's feet have been up and down them a good deal.
	for i in 9:
		var x := -1.95 + 0.45 * i
		var y := under(x)
		m.box(Vector3(x + 0.22, y + 0.02, 0.2), Vector3(0.50, 0.08, 3.2), m.vary(WOOD, 0.05), Vector3.ZERO, 0.0)
		m.box(Vector3(x, y + 0.16, 0.2), Vector3(0.05, 0.30, 3.2), m.vary(WOOD.lightened(0.08), 0.05), Vector3.ZERO, 0.0)
	# Two shelves of folded linen, and pegs in jars.
	for k in 2:
		var y := 1.12 + 0.86 * k
		m.box(Vector3(-0.62 - 0.3 * k, y, -1.06), Vector3(2.4 - 0.55 * k, 0.05, 0.34), WOOD.lightened(0.06), Vector3.ZERO, 0.004)
		for i in 5 - k:
			var x := -1.6 + 0.43 * i
			if i == 3 - k:
				m.tube([Vector3(x, y + 0.03, -1.05), Vector3(x, y + 0.24, -1.05), Vector3(x, y + 0.28, -1.05)], [0.10, 0.11, 0.085], Color("a8cfc4"), 10, 3)
				for j in 5:
					m.stick(Vector3(x - 0.06 + 0.03 * j, y + 0.2, -1.05), Vector3(x - 0.08 + 0.04 * j, y + 0.37, -1.04), 0.014, Color("e8bf7c"), 4)
				continue
			for j in 2 + (i + k) % 3:
				m.box(Vector3(x, y + 0.065 + 0.085 * j, -1.05), Vector3(0.35 - 0.02 * j, 0.075, 0.26), m.vary(CLOTHS[(i * 2 + j * 3 + k) % 6], 0.03), Vector3(0, 0.05 * (j % 2), 0), 0.012)
	# The lantern on its nail, a broom, and one odd sock.
	var l := Vector3(-1.12, 2.36, 0.10)
	m.stick(l + Vector3(0, 0.30, -0.1), l + Vector3(0, 0.62, -0.1), 0.012, Color("5b6466"), 4)
	m.box(l + Vector3(0, 0.19, -0.1), Vector3(0.24, 0.05, 0.24), Color("5b6466"), Vector3.ZERO, 0.0)
	m.box(l + Vector3(0, -0.19, -0.1), Vector3(0.24, 0.05, 0.24), Color("5b6466"), Vector3.ZERO, 0.0)
	m.stick(Vector3(-1.55, 0.05, -0.85), Vector3(-1.72, 1.75, -1.10), 0.022, WOOD.lightened(0.1), 5)
	m.box(Vector3(-1.54, 0.13, -0.84), Vector3(0.36, 0.24, 0.10), Color("d9b266"), Vector3(0, 0.2, 0.1), 0.02)
	Cove.sock(m, Vector3(1.10, 1.70, -1.16), Color("d9694a"), 1.1)


## A round box without its lid: the paper, the bottom, and what shows of the inside.
static func box(m: MeshKit, i: int) -> void:
	m.keep_shape = true
	var r: float = BOXES[i].x
	var h: float = BOXES[i].y
	m.surf(40, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r, v * h, sin(u * TAU) * r), CREAM, true, true)
	m.surf(32, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * 0.965, v * h, sin(u * TAU) * r * 0.965), RIMS[i].lightened(0.35), true, false)
	m.surf(32, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * lerpf(1.0, 0.965, v), h, sin(u * TAU) * r * lerpf(1.0, 0.965, v)), CREAM.darkened(0.1), true, true)
	m.ball(Vector3(0, 0.012, 0), Vector3(r * 0.99, 0.012, r * 0.99), RIMS[i].lightened(0.2), 28, 4)


static func lid(m: MeshKit, i: int) -> void:
	m.keep_shape = true
	var r: float = BOXES[i].x + 0.018
	var c: Color = RIMS[i]
	m.surf(40, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r, (v - 1.0) * LID, sin(u * TAU) * r), func(u: float, _v: float, _p: Vector3) -> Color: return c if int(u * 40.0) % 4 < 3 else CREAM, true, true)
	m.surf(40, 6, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * (1.0 - v), 0.018 * v, sin(u * TAU) * r * (1.0 - v)), func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if int(v * 6.0) in [1, 3] else c.lightened(0.06), true, true)
	m.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * r * v, -0.012, sin(u * TAU) * r * v), CREAM.darkened(0.12), true, false)


## The picture on the front of a box, a hair off the paper. They are two across and three down in boxes.png.
static func picture(i: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var r: float = BOXES[i].x * 1.004
	var h: float = BOXES[i].y - LID * 0.92
	var half := minf(1.45, h * 640.0 / 288.0 / r * 0.5)  # As wide as it was drawn.
	for k in 25:
		var a := lerpf(-half, half, k / 24.0)
		for v in 2:
			points.append(Vector3(sin(a) * r, h * v, cos(a) * r))
			normals.append(Vector3(sin(a), 0, cos(a)))
			colors.append(Color.WHITE)
			uvs.append(Vector2((i % 2 + clampf(k / 24.0, 0.004, 0.996)) / 2.0, (i / 2 + 0.996 - 0.992 * v) / 3.0))
	for k in 24:
		var q := k * 2
		indices.append_array([q, q + 1, q + 3, q, q + 3, q + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Tissue paper, in the last box, round about whatever stands at the origin.
static func tissue(m: MeshKit) -> void:
	for i in 9:
		var a := i * 2.4
		var r := 0.085 + 0.03 * (i % 3)
		m.ball(Vector3(cos(a) * r, 0.02 + 0.012 * (i % 2), sin(a) * r), Vector3(0.075, 0.042, 0.065), Color("fbf6ea").darkened(0.03 * (i % 3)), 8, 5, 0.25)


## The teacup, `high` to the rim, standing at the origin. There is a chip in the rim, and a very small crab scratched in the
## bottom, from the inside.
static func cup(m: MeshKit, high: float) -> void:
	m.keep_shape = true
	var s := high / 0.20
	var outside := [[0.075, 0.0], [0.080, 0.018], [0.066, 0.026], [0.105, 0.055], [0.140, 0.110], [0.152, 0.165], [0.160, 0.200]]
	var at_ := func(list: Array, v: float) -> Vector2:
		var k := clampf(v, 0.0, 0.9999) * (list.size() - 1)
		var a: Array = list[int(k)]
		var b: Array = list[int(k) + 1]
		return Vector2(a[0], a[1]).lerp(Vector2(b[0], b[1]), k - int(k)) * s
	var chip := func(u: float, y: float) -> float: return 0.020 * s * exp(-pow((u - 0.17) * 26.0, 2.0)) * smoothstep(0.8, 1.0, y / high)
	m.surf(36, 18, func(u: float, v: float) -> Vector3:
		var p: Vector2 = at_.call(outside, v)
		return Vector3(cos(u * TAU) * p.x, p.y - chip.call(u, p.y), sin(u * TAU) * p.x), func(u: float, v: float, _p: Vector3) -> Color:
			if v > 0.93 or v > 0.24 and v < 0.29:
				return INK
			if v > 0.62 and v < 0.84:  # A wave round it.
				return INK if absf(v - 0.73 - 0.045 * sin(u * TAU * 9.0)) < 0.022 else CREAM
			return CREAM, true, true)
	m.surf(36, 12, func(u: float, v: float) -> Vector3:
		var p := Vector2(lerpf(0.02, 0.150, pow(v, 0.55)), lerpf(0.045, 0.200, v * v * 0.55 + v * 0.45)) * s
		return Vector3(cos(u * TAU) * p.x, p.y - chip.call(u, p.y), sin(u * TAU) * p.x), func(_u: float, v: float, _p: Vector3) -> Color: return INK.lightened(0.15) if v > 0.90 else CREAM, true, false)
	m.surf(36, 1, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.160, 0.150, v) * s
		return Vector3(cos(u * TAU) * r, high - chip.call(u, high), sin(u * TAU) * r), Color("d9a441"), true, true)
	m.ball(Vector3(0, 0.044, 0) * s, Vector3(0.05, 0.004, 0.05) * s, CREAM, 14, 4)
	m.tube([Vector3(0.140, 0.165, 0) * s, Vector3(0.205, 0.180, 0) * s, Vector3(0.232, 0.125, 0) * s, Vector3(0.190, 0.070, 0) * s, Vector3(0.112, 0.066, 0) * s], [0.016 * s, 0.015 * s, 0.015 * s, 0.015 * s, 0.016 * s], INK, 8, 16)
	var line := func(a: Vector2, b: Vector2) -> void: m.stick(Vector3(a.x, 0.0505, a.y) * s, Vector3(b.x, 0.0505, b.y) * s, 0.0022 * s, Color("5d4a40"), 4)
	for i in 10:
		var a := i * TAU / 10.0
		var b := (i + 1) * TAU / 10.0
		line.call(Vector2(cos(a) * 0.022, sin(a) * 0.015), Vector2(cos(b) * 0.022, sin(b) * 0.015))
	for d: float in [-1.0, 1.0]:
		line.call(Vector2(d * 0.008, -0.014), Vector2(d * 0.010, -0.026))
		line.call(Vector2(d * 0.020, -0.006), Vector2(d * 0.034, -0.020))
		line.call(Vector2(d * 0.034, -0.020), Vector2(d * 0.028, -0.030))
		line.call(Vector2(d * 0.034, -0.020), Vector2(d * 0.040, -0.029))
		for i in 3:
			line.call(Vector2(d * (0.018 - 0.004 * i), 0.008 + 0.003 * i), Vector2(d * (0.034 - 0.006 * i), 0.018 + 0.004 * i))


## As it stands in the garden: on the box it came in.
static func at_home(m: MeshKit) -> void:
	var before := m.xf
	box(m, 3)
	m.xf = before * Transform3D(Basis.IDENTITY, Vector3(0, BOXES[3].y + 0.02, 0))
	lid(m, 3)
	m.xf = before * Transform3D(Basis(Vector3.UP, -0.6), Vector3(0, BOXES[3].y + 0.04, 0))
	cup(m, 0.30)
	m.xf = before
