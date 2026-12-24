class_name HutModels
extends RefCounted
## The beach hut under the dune on Long Sand: what shows of it, the room inside, the three hanging things made of shells
## and driftwood that are only a picture in their shadow, and the big teapot.

const HUT := Vector3(0.5, 0.25, -3.75)  ## In the landing's space, on the sand in the middle of it.
const BY_HATCH := Vector2i(8, 5)
const HINGE := Vector3(-0.12, 0.80, 0.02)
const HATCH := Vector3(-0.12, 0.45, 0.42)
const PIPE_TOP := Vector3(0.98, 1.62, -0.42)
const RIDGE := Vector2(-0.15, 0.98)  ## Towards the sea, and up.
const EAVE := Vector2(0.78, -0.12)
const BACK_EAVE := Vector2(-1.02, 0.22)
const SAND := Color("f3cd95")
const TAR := Color("4e4038")
const PALE := Color("b7a585")
const PAINT := Color("4f8f92")
const GLAZE := Color("7fa9b0")  ## The same as the one under the ring of shells.
const KNOB := Color("d9694a")

static var _made := {}


static func piece(id: String) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 100)
		match id:
			"roof": _roof(m)
			"hatch": _lid(m)
			"mound": _mound(m)
		_made[id] = m.mesh()
	return _made[id]


static func make_all() -> void:
	for id: String in ["roof", "hatch", "mound"]:
		piece(id)
	for i in PICTURES.size():
		hanging(i, "body")
		hanging(i, "moves")
		threads(i)
	for draw: Callable in [things, big_pot]:
		var m := MeshKit.new(181 if draw == things else 182)
		draw.call(m)
		m.mesh()


# --- From outside -----------------------------------------------------------------------------------------------------


static func _on_slope(k: float, x: float, up := 0.0) -> Vector3:
	var p := RIDGE.lerp(EAVE, k)
	return Vector3(x, p.y, p.x) + Vector3(0, 0.65, 0.76) * up


static func _roof(m: MeshKit) -> void:
	m.stuff = "wood"
	var lean := atan2(RIDGE.y - EAVE.y, EAVE.x - RIDGE.x)
	var long := RIDGE.distance_to(EAVE)
	for row in 5:
		var k := (row + 0.5) / 5.0
		for i in 9:
			var x := ((i + 0.5 + 0.5 * float(row % 2)) / 9.0 - 0.5) * 2.7
			if absf(x) > 1.35 or absf(x - HATCH.x) < 0.42 and row > 0 and row < 4:
				continue
			m.box(_on_slope(k, x), Vector3(0.315, 0.045, long / 5.0 + 0.09), m.vary(Color("7d8a86").lerp(Color("c7a878"), 0.75 * smoothstep(0.3, 1.0, k) * m.rng.randf()), 0.04), Vector3(lean, 0, m.rng.randf_range(-0.03, 0.03)), 0.008)
	var back := atan2(RIDGE.y - BACK_EAVE.y, RIDGE.x - BACK_EAVE.x)
	for row in 3:
		var p := RIDGE.lerp(BACK_EAVE, (row + 0.5) / 3.0)
		for i in 8:
			m.box(Vector3(((i + 0.5) / 8.0 - 0.5) * 2.7, p.y, p.x), Vector3(0.34, 0.045, 0.46), m.vary(Color("7d8a86"), 0.05), Vector3(-back, 0, m.rng.randf_range(-0.03, 0.03)), 0.008)
	m.tube([Vector3(-1.42, RIDGE.y + 0.04, RIDGE.x), Vector3(1.42, RIDGE.y + 0.04, RIDGE.x)], [0.06, 0.06], TAR, 6, 1)
	# The boards under the ends of the roof, as far down as the sand lets them be seen.
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var z := lerpf(BACK_EAVE.x + 0.1, EAVE.x - 0.12, (i + 0.5) / 6.0)
			var top := lerpf(EAVE.y, RIDGE.y, clampf(inverse_lerp(EAVE.x, RIDGE.x, z), 0.0, 1.0)) if z > RIDGE.x else lerpf(BACK_EAVE.y, RIDGE.y, clampf(inverse_lerp(BACK_EAVE.x, RIDGE.x, z), 0.0, 1.0))
			m.box(Vector3(s * 1.27, top * 0.5 - 0.12, z), Vector3(0.06, top + 0.2, 0.27), m.vary(PALE, 0.05), Vector3.ZERO, 0.006)
	# Round the hatch, and dark down there.
	for d: float in [-1.0, 1.0]:
		m.stick(_on_slope(0.17, HATCH.x + d * 0.42, 0.03), _on_slope(0.86, HATCH.x + d * 0.42, 0.03), 0.045, PAINT, 5)
	for k: float in [0.17, 0.86]:
		m.stick(_on_slope(k, HATCH.x - 0.44, 0.03), _on_slope(k, HATCH.x + 0.44, 0.03), 0.045, PAINT, 5)
	m.box(_on_slope(0.52, HATCH.x, -0.06), Vector3(0.86, 0.02, long * 0.70), Color("2a1c12"), Vector3(lean, 0, 0), 0.0)
	for d: float in [-0.14, 0.14]:  # The top of a ladder.
		m.stick(_on_slope(0.80, HATCH.x + d, -0.03), _on_slope(0.52, HATCH.x + d, 0.13), 0.022, PALE, 5)
	m.stick(_on_slope(0.62, HATCH.x - 0.14, 0.07), _on_slope(0.62, HATCH.x + 0.14, 0.07), 0.018, PALE, 5)
	m.stuff = "iron"
	m.tube([Vector3(PIPE_TOP.x + 0.05, 0.2, PIPE_TOP.z), Vector3(PIPE_TOP.x + 0.03, 1.05, PIPE_TOP.z), Vector3(PIPE_TOP.x, PIPE_TOP.y - 0.14, PIPE_TOP.z)], [0.085, 0.085, 0.085], Color("5b6466"), 10, 4)
	m.tube([Vector3(PIPE_TOP.x, PIPE_TOP.y - 0.09, PIPE_TOP.z), Vector3(PIPE_TOP.x - 0.01, PIPE_TOP.y, PIPE_TOP.z)], [0.17, 0.03], Color("6d7678"), 12, 2)
	m.stuff = ""


## The lid of the hatch, from its hinge.
static func _lid(m: MeshKit) -> void:
	m.stuff = "wood"
	var lean := atan2(RIDGE.y - EAVE.y, EAVE.x - RIDGE.x)
	var down := Vector3(0, -sin(lean), cos(lean))
	for i in 3:
		m.box(down * 0.44 + Vector3((i - 1) * 0.255, 0.05, 0), Vector3(0.245, 0.04, 0.86), m.vary(PAINT.lightened(0.08), 0.04), Vector3(lean, 0, 0), 0.006)
	for k: float in [0.2, 0.68]:
		m.box(down * k + Vector3(0, 0.085, 0.02), Vector3(0.70, 0.03, 0.09), PAINT.darkened(0.15), Vector3(lean, 0, 0), 0.004)
	m.stuff = ""


static func _mound(m: MeshKit) -> void:
	m.stuff = "sand"
	m.surf(30, 18, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 2.0
		var z := (v - 0.5) * 2.0
		var r := Vector2(x, z).length()
		var on := Vector2(x, z) * (maxf(absf(x), absf(z)) / maxf(r, 0.001))  # A square bent into a round.
		r = on.length()
		var y := 1.34 * (1.0 - pow(absf(on.x), 5.0)) * pow(cos(minf(absf(on.y) / sqrt(maxf(1.0 - on.x * on.x, 0.01)), 1.0) * PI * 0.5), 0.80) + 0.035 * sin(on.x * 9.0 + on.y * 4.0) * (1.0 - r) - 0.10
		return Vector3(on.x * 1.95, y, on.y * 1.36 - 0.12), func(_u: float, _v: float, p: Vector3) -> Color: return SAND.lightened(0.10 * smoothstep(0.3, 1.1, p.y)), false, false)
	m.stuff = ""


# --- Inside, a place of its own ------------------------------------------------------------------------------------------

const HALF := 1.75
const WALLS := 2.35
const TOP := 4.3
const BACK := -2.0
const NEAR := 3.2
const SHEET := Rect2(-1.16, 0.62, 2.32, 2.36)
const LAMP := Vector3(0.0, 0.56, 0.42)  ## The flame.
const HANGS := Vector3(0.0, 1.16, -0.75)  ## The middle of whatever hangs before it.
const ENTRY := Vector2i(-1, -1)
const BY_LAMP := ENTRY
const BY_POT := Vector2i(1, 1)
const POT := Vector3(0.90, 0.0, -0.10)
const EXIT := Vector3(-1.42, 1.0, -1.2)


static func at(t: Vector2i) -> Vector3:
	return Vector3(t.x * (1.04 if t.x < 0 and t.y < 1 else 0.78), 0.0, t.y * 0.75 + 0.15)


static func can_walk(t: Vector2i) -> bool:
	return absi(t.x) <= 1 and t.y >= -1 and t.y <= 2 and t not in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(1, -1)]


## The room, for its own shader. Red says which part a point is: 0 the back, 0.25 the floor, 0.5 the sides and the roof,
## 0.75 the sheet somebody has hung up. UV is where on it, in metres.
static func room() -> ArrayMesh:
	var m := [PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]
	var sheet := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, part_: float, uv: Array) -> void:
		var k: int = m[0].size()
		for p: Vector3 in [a, b, c, d]:
			m[0].append(p)
			m[1].append(Color(part_, 0, 0))
		for p: Vector2 in uv:
			m[2].append(p)
		m[3].append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	sheet.call(Vector3(-9, 0, BACK), Vector3(9, 0, BACK), Vector3(9, 9, BACK), Vector3(-9, 9, BACK), 0.0, [Vector2(-9, 0), Vector2(9, 0), Vector2(9, 9), Vector2(-9, 9)])
	for s: float in [-1.0, 1.0]:
		var x := s * HALF
		sheet.call(Vector3(x, 0, NEAR), Vector3(x, 0, BACK), Vector3(x, WALLS, BACK), Vector3(x, WALLS, NEAR), 0.5, [Vector2(NEAR, 0), Vector2(BACK, 0), Vector2(BACK, WALLS), Vector2(NEAR, WALLS)])
		sheet.call(Vector3(x * 1.06, WALLS - 0.12, NEAR), Vector3(x * 1.06, WALLS - 0.12, BACK), Vector3(0, TOP, BACK), Vector3(0, TOP, NEAR), 0.5, [Vector2(NEAR, WALLS), Vector2(BACK, WALLS), Vector2(BACK, WALLS + 2.7), Vector2(NEAR, WALLS + 2.7)])
	# Sand has come in, most of it by the hatch.
	var k: int = m[0].size()
	for j in 25:
		for i in 29:
			var x := lerpf(-HALF - 0.05, HALF + 0.05, i / 28.0)
			var z := lerpf(BACK, NEAR, j / 24.0)
			var y := 0.62 * exp(-Vector2((x + 1.75) * 1.7, (z + 1.6) * 1.3).length_squared()) + 0.34 * exp(-Vector2((x - 1.8) * 1.5, (z + 1.9) * 1.2).length_squared()) + 0.16 * smoothstep(1.25, 1.75, absf(x)) + 0.10 * smoothstep(-1.5, -2.0, z)
			m[0].append(Vector3(x, y + 0.012 * sin(x * 7.0 + z * 11.0), z))
			m[1].append(Color(0.25, 0, 0))
			m[2].append(Vector2(x, z))
	for j in 24:
		for i in 28:
			var q := k + j * 29 + i
			m[3].append_array([q, q + 1, q + 30, q, q + 30, q + 29])
	k = m[0].size()
	for i in 23:
		for j in 9:
			var u := i / 22.0
			var v := j / 8.0
			var sag := 0.09 * sin(u * PI) * v
			m[0].append(Vector3(SHEET.position.x + u * SHEET.size.x, SHEET.position.y + v * SHEET.size.y - sag, BACK + 0.05 + 0.012 * sin(u * 29.0) * v))
			m[1].append(Color(0.75, 0, 0))
			m[2].append(Vector2(u, v))
	for i in 22:
		for j in 8:
			var q := k + i * 9 + j
			m[3].append_array([q, q + 9, q + 10, q, q + 10, q + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m[0]
	arrays[Mesh.ARRAY_COLOR] = m[1]
	arrays[Mesh.ARRAY_TEX_UV] = m[2]
	arrays[Mesh.ARRAY_INDEX] = m[3]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## What stands about: beams, the rail, the ladder up to the hatch, the box with the lamp, a small stove and some shelves.
static func things(m: MeshKit) -> void:
	m.stuff = "wood"
	m.stick(Vector3(-HALF, 3.36, HANGS.z), Vector3(HALF, 3.40, HANGS.z), 0.042, Color("b79a74"), 7)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * (HALF - 0.05), WALLS * 0.5, BACK + 0.08), Vector3(0.13, WALLS, 0.13), TAR.lightened(0.18), Vector3.ZERO, 0.012)
	m.box(Vector3(0, WALLS + 0.70, BACK + 0.07), Vector3(HALF * 1.3, 0.12, 0.10), TAR.lightened(0.18), Vector3.ZERO, 0.012)
	for d: float in [-0.17, 0.17]:
		m.stick(Vector3(EXIT.x + d, 0.2, EXIT.z + 0.22), Vector3(EXIT.x + d * 0.94, 3.1, EXIT.z - 0.30), 0.028, PALE, 6)
	for i in 7:
		var k := (i + 0.7) / 7.4
		m.stick(Vector3(EXIT.x - 0.18, 0.2 + 2.9 * k, EXIT.z + 0.22 - 0.52 * k), Vector3(EXIT.x + 0.18, 0.2 + 2.9 * k, EXIT.z + 0.22 - 0.52 * k), 0.022, PALE.lightened(0.08), 5)
	m.box(Vector3(LAMP.x, 0.13, LAMP.z), Vector3(0.44, 0.28, 0.34), Color("a27e58"), Vector3(0, 0.10, 0), 0.012)
	m.box(Vector3(LAMP.x, 0.285, LAMP.z), Vector3(0.50, 0.035, 0.40), Color("b58f66"), Vector3(0, 0.10, 0), 0.008)
	m.stuff = "clay"  # A saucer with a stub of candle, and half a shell behind it that sends the light one way.
	m.surf(18, 3, func(u: float, v: float) -> Vector3:
		return LAMP + Vector3(cos(u * TAU) * lerpf(0.05, 0.13, v), -0.25 + 0.035 * v * v, sin(u * TAU) * lerpf(0.05, 0.13, v)), Color("efe3cb"), true, true)
	m.tube([LAMP + Vector3(0, -0.24, 0), LAMP + Vector3(0, -0.07, 0)], [0.050, 0.046], Color("fbf3df"), 10, 2)
	m.surf(18, 6, func(u: float, v: float) -> Vector3:
		var a := lerpf(0.25, PI - 0.25, u)
		var r := 0.22 * sin(minf(v * 1.7 + 0.15, 1.57)) * (1.0 + 0.045 * absf(sin(a * 9.0)))
		return LAMP + Vector3(cos(a) * r, -0.25 + v * 0.34, 0.08 + sin(a) * r * 0.62), func(u: float, _v: float, _p: Vector3) -> Color: return Color("f0a58c").lerp(Color("fbe6d2"), 0.5 + 0.5 * sin(u * 54.0)), false, true)
	m.stuff = ""


## The stand the big pot has always had: a stool, with a small ladder up to it and a mat.
static func stand(m: MeshKit) -> void:
	m.stuff = "wood"
	m.tube([Vector3(0, 0.17, 0), Vector3(0, 0.215, 0)], [0.31, 0.31], Color("b98a57"), 18, 1)
	for i in 3:
		var a := i * TAU / 3.0 + 0.5
		m.stick(Vector3(cos(a) * 0.22, 0.18, sin(a) * 0.22), Vector3(cos(a) * 0.29, 0.0, sin(a) * 0.29), 0.032, Color("8d6641"), 6)
	for d: float in [-0.055, 0.055]:
		m.stick(Vector3(d + 0.10, 0.0, 0.40), Vector3(d + 0.10, 0.23, 0.29), 0.011, PALE, 5)
	for i in 3:
		m.stick(Vector3(0.04, 0.05 + 0.065 * i, 0.373 - 0.034 * i), Vector3(0.16, 0.05 + 0.065 * i, 0.373 - 0.034 * i), 0.009, PALE, 5)
	m.stuff = "cloth"
	m.box(Vector3(0.10, 0.012, 0.445), Vector3(0.20, 0.016, 0.09), Color("c9614a"), Vector3(0, 0.12, 0), 0.006)
	m.stuff = ""


const RIM := 0.735  ## How high the mouth of it is, on its stand.


## The big teapot on its stand. Its lid leans against it, so that whoever likes can get in.
static func big_pot(m: MeshKit) -> void:
	stand(m)
	m.keep_shape = true
	m.stuff = "clay"
	var foot := Vector3(0, 0.215, 0)
	var glaze := func(u: float, v: float, _p: Vector3) -> Color:
		return GLAZE.darkened(0.14 * smoothstep(0.25, 0.0, v)).lerp(Color("efe6d0"), smoothstep(0.022, 0.012, absf(v - 0.80)))
	m.surf(30, 14, func(u: float, v: float) -> Vector3:
		var r := 0.30 * pow(sin(lerpf(0.42, 2.52, v)), 0.72) + 0.015 * smoothstep(0.96, 1.0, v)
		return foot + Vector3(cos(u * TAU) * r, 0.52 * v, sin(u * TAU) * r), glaze, true, true)
	m.surf(24, 4, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.185, 0.245, v)
		return foot + Vector3(cos(u * TAU) * r, 0.515 - 0.17 * v, sin(u * TAU) * r), GLAZE.darkened(0.35), true, false)
	m.ball(foot + Vector3(0, 0.36, 0), Vector3(0.24, 0.006, 0.24), Color("33484c"), 18, 4)
	m.tube([foot + Vector3(0.24, 0.17, 0), foot + Vector3(0.36, 0.23, 0), foot + Vector3(0.41, 0.36, 0), foot + Vector3(0.455, 0.45, 0)], [0.085, 0.062, 0.043, 0.036], GLAZE, 12, 14)
	m.ball(foot + Vector3(0.457, 0.455, 0), Vector3(0.026, 0.014, 0.026), Color("33484c"), 8, 4)
	m.tube([foot + Vector3(-0.23, 0.40, 0), foot + Vector3(-0.40, 0.42, 0), foot + Vector3(-0.44, 0.27, 0), foot + Vector3(-0.36, 0.14, 0), foot + Vector3(-0.25, 0.12, 0)], [0.030, 0.030, 0.030, 0.028, 0.030], GLAZE.darkened(0.08), 9, 22)
	m.xf = Transform3D(Basis(Vector3.RIGHT, 1.18) * Basis(Vector3.BACK, 0.0), Vector3(-0.21, 0.175, 0.34))
	lid(m)
	m.xf = Transform3D()
	m.stuff = ""
	# A small crab with a house on its back, painted on by somebody with a small brush.
	var ink := Color("f6efdc")
	var on := func(x: float, y: float) -> Vector3:
		var v := y / 0.52
		var r := 0.30 * pow(sin(lerpf(0.42, 2.52, v)), 0.72) + 0.006
		return foot + Vector3(sin(x / 0.3) * r, y, cos(x / 0.3) * r)
	var line := func(from: Vector2, to: Vector2) -> void: m.stick(on.call(from.x, from.y), on.call(to.x, to.y), 0.0075, ink, 4)
	for i in 8:
		line.call(Vector2(cos(i * TAU / 8.0) * 0.082, 0.255 + 0.048 * sin(i * TAU / 8.0)), Vector2(cos((i + 1) * TAU / 8.0) * 0.082, 0.255 + 0.048 * sin((i + 1) * TAU / 8.0)))
	for s: float in [-1.0, 1.0]:
		line.call(Vector2(s * 0.055, 0.305), Vector2(s * 0.055, 0.350))
		line.call(Vector2(s * 0.070, 0.345), Vector2(0.0, 0.395))
		line.call(Vector2(s * 0.078, 0.27), Vector2(s * 0.125, 0.32))
		for i in 2:
			line.call(Vector2(s * (0.035 + 0.03 * i), 0.213), Vector2(s * (0.055 + 0.045 * i), 0.172))
	line.call(Vector2(-0.055, 0.350), Vector2(0.055, 0.350))
	m.keep_shape = false


static func lid(m: MeshKit) -> void:
	m.surf(24, 6, func(u: float, v: float) -> Vector3:
		var r := 0.205 * sin(v * PI * 0.5)
		return Vector3(cos(u * TAU) * r, 0.075 * cos(v * PI * 0.5), sin(u * TAU) * r), GLAZE.lightened(0.12), true, true)
	m.ball(Vector3(0, 0.0, 0), Vector3(0.203, 0.008, 0.203), GLAZE.darkened(0.2), 20, 4)
	m.ball(Vector3(0, 0.105, 0), 0.042, KNOB, 12, 8)


# --- What hangs before the lamp ------------------------------------------------------------------------------------------
# Each is a picture on the sheet, taken apart: every piece of it is somewhere along the line from the flame to its place in
# the picture, so that only from one side do they come together again. Metres on the sheet, from the middle of it.
# [x, y, r] is a shell or a pebble, and [x, y, x, y, r] a stick.

const MIDDLE := Vector2(0.0, 1.80)
const DEEP := 0.34

const WALK := {
	"body": [
		# Somebody small, with a scarf that has caught the wind.
		[-0.66, 0.26, 0.150], [-0.72, 0.43, 0.078], [-0.79, 0.30, 0.060], [-0.66, 0.06, -0.66, -0.36, 0.105], [-0.72, -0.12, -0.80, -0.42, 0.075], [-0.60, -0.12, -0.52, -0.42, 0.075],
		[-0.71, -0.44, -0.72, -0.80, 0.055], [-0.59, -0.44, -0.58, -0.80, 0.055], [-0.75, -0.82, 0.070], [-0.54, -0.82, 0.070],
		[-0.60, 0.09, -0.80, 0.07, 0.050], [-0.80, 0.07, -0.98, 0.15, 0.042], [-0.98, 0.15, -1.09, 0.06, 0.034],
		[-0.60, -0.04, -0.20, -0.16, 0.042], [-0.62, -0.16, -0.18, -0.32, 0.042],
		# The pot in their arms.
		[0.16, -0.18, 0.21], [-0.02, -0.16, 0.13], [0.34, -0.16, 0.13], [0.08, -0.33, 0.13], [0.26, -0.33, 0.13], [0.08, -0.03, 0.13], [0.26, -0.03, 0.13],
		[0.40, -0.22, 0.58, -0.10, 0.055], [0.58, -0.10, 0.66, 0.06, 0.040], [-0.06, 0.02, -0.10, -0.12, 0.030],
	],
	"moves": [  # And who is in it.
		[0.10, 0.10, 0.08, 0.34, 0.026], [0.24, 0.10, 0.27, 0.34, 0.026], [0.07, 0.38, 0.068], [0.28, 0.38, 0.068], [0.17, 0.09, 0.105],
	], "at": Vector2(0.17, 0.02), "by": 0.09,
}
const RUNS := {
	"body": [
		[0.30, 0.10, 0.23], [0.08, 0.10, 0.15], [0.52, 0.10, 0.15], [0.18, -0.08, 0.15], [0.42, -0.08, 0.15], [0.18, 0.28, 0.14], [0.42, 0.28, 0.14],
		[0.58, 0.04, 0.80, 0.18, 0.060], [0.80, 0.18, 0.90, 0.36, 0.044],
		[-0.02, 0.24, -0.18, 0.22, 0.032], [-0.18, 0.22, -0.20, 0.04, 0.032], [-0.20, 0.04, -0.04, -0.02, 0.032],
		# Its lid has gone up in the world.
		[0.22, 0.36, 0.20, 0.52, 0.024], [0.38, 0.36, 0.41, 0.52, 0.024], [0.20, 0.55, 0.062], [0.41, 0.55, 0.062], [0.16, 0.65, 0.45, 0.67, 0.045], [0.31, 0.75, 0.050],
		# Somebody after it.
		[-0.88, 0.02, 0.120], [-0.95, 0.16, 0.064], [-0.99, 0.05, 0.048], [-0.86, -0.14, -0.94, -0.42, 0.085], [-0.92, -0.44, -1.06, -0.62, 0.046], [-1.06, -0.62, -1.02, -0.78, 0.042], [-0.90, -0.44, -0.74, -0.60, 0.046], [-0.74, -0.60, -0.70, -0.80, 0.042],
		[-0.84, -0.16, -0.58, -0.04, 0.034], [-0.84, -0.22, -0.56, -0.18, 0.034], [-0.92, -0.10, -1.08, -0.05, 0.038], [-1.08, -0.05, -1.18, -0.13, 0.030],
	],
	"moves": [  # Six legs, going.
		[0.02, -0.14, -0.12, -0.36, 0.036], [-0.12, -0.36, -0.20, -0.74, 0.028], [0.16, -0.20, 0.08, -0.46, 0.036], [0.08, -0.46, 0.10, -0.80, 0.028],
		[0.44, -0.20, 0.54, -0.46, 0.036], [0.54, -0.46, 0.50, -0.80, 0.028], [0.56, -0.12, 0.74, -0.34, 0.036], [0.74, -0.34, 0.80, -0.74, 0.028],
		[0.30, -0.22, 0.32, -0.50, 0.034], [0.32, -0.50, 0.28, -0.78, 0.028],
	], "at": Vector2(0.30, 0.0), "by": 0.07,
}
const VISITS := {
	"body": [
		# The big pot.
		[0.26, -0.36, 0.30], [-0.04, -0.36, 0.20], [0.56, -0.36, 0.20], [0.06, -0.60, 0.20], [0.46, -0.60, 0.20], [0.06, -0.12, 0.20], [0.46, -0.12, 0.20], [0.26, -0.66, 0.18], [0.26, -0.06, 0.18],
		[0.68, -0.42, 0.90, -0.26, 0.080], [0.90, -0.26, 1.02, -0.02, 0.055], [-0.16, -0.12, -0.38, -0.14, 0.040], [-0.38, -0.14, -0.40, -0.48, 0.040], [-0.40, -0.48, -0.18, -0.58, 0.040],
		# Eyes, and what is on them: the small one, upside down.
		[0.16, 0.06, 0.13, 0.28, 0.034], [0.36, 0.06, 0.40, 0.28, 0.034], [0.12, 0.33, 0.085], [0.41, 0.33, 0.085],
		[0.26, 0.50, 0.13], [0.14, 0.49, 0.095], [0.38, 0.49, 0.095], [0.20, 0.62, 0.085], [0.33, 0.62, 0.085], [0.44, 0.52, 0.60, 0.40, 0.034], [0.05, 0.57, -0.05, 0.46, 0.024], [-0.05, 0.46, 0.06, 0.40, 0.024],
		# Somebody pleased about it.
		[-0.80, -0.14, 0.135], [-0.86, 0.02, 0.070], [-0.92, -0.10, 0.052], [-0.80, -0.32, -0.80, -0.62, 0.100], [-0.85, -0.66, -0.86, -0.84, 0.046], [-0.75, -0.66, -0.74, -0.84, 0.046],
		[-0.84, -0.30, -1.02, -0.38, 0.042], [-1.02, -0.38, -1.12, -0.52, 0.036], [-0.76, -0.36, -0.58, -0.18, 0.036], [-0.86, -0.36, -1.06, -0.14, 0.036],
	],
	"moves": [  # And a claw, for waving.
		[-0.02, 0.02, -0.26, 0.20, 0.048], [-0.26, 0.20, -0.28, 0.34, 0.050], [-0.35, 0.44, 0.082], [-0.38, 0.50, -0.46, 0.66, 0.036], [-0.31, 0.50, -0.29, 0.68, 0.036],
	], "at": Vector2(-0.02, 0.02), "by": 0.22,
}
const PICTURES := [WALK, RUNS, VISITS]


## How much smaller something at a depth before the lamp is than its shadow.
static func shrinks(deep: float) -> float:
	return (HANGS.z + deep - LAMP.z) / (BACK + 0.09 - LAMP.z)


## Where the thing at a place in the picture hangs, from the middle of them all.
static func hangs(p: Vector2, deep: float) -> Vector3:
	var on := Vector3(MIDDLE.x + p.x, MIDDLE.y + p.y, BACK + 0.09)
	return LAMP + (on - LAMP) * shrinks(deep) - HANGS


## One of the two parts of a picture: "body", or "moves" from the point it moves about.
static func hanging(which: int, part_: String) -> ArrayMesh:
	var id := "%d%s" % [which, part_]
	if _made.has(id):
		return _made[id]
	var m := MeshKit.new(300 + which)
	m.keep_shape = true
	var from := hangs(PICTURES[which].at, 0.0) if part_ == "moves" else Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + which * 7 + part_.length()
	var tones := [Color("f2dcc2"), Color("e9a58d"), Color("f7efe0"), Color("c9b08c"), Color("dcc7a0")]
	var n := 0
	for p: Array in PICTURES[which][part_]:
		# Near and far by turns, so that nothing that belongs together hangs together.
		var deep := (DEEP if n % 2 else -DEEP) * rng.randf_range(0.35, 1.0)
		n += 1
		var c: Color = tones[rng.randi() % tones.size()]
		if p.size() == 3:
			m.stuff = "clay"
			m.ball(hangs(Vector2(p[0], p[1]), deep) - from, p[2] * shrinks(deep), c, 12, 8)
		else:
			m.stuff = "wood"
			m.stick(hangs(Vector2(p[0], p[1]), deep) - from, hangs(Vector2(p[2], p[3]), deep * 0.8) - from, p[4] * shrinks(deep), Color("b79a74").lerp(c, 0.25), 6)
	_made[id] = m.mesh()
	return _made[id]


## The threads and the ring they hang from.
static func threads(which: int) -> ArrayMesh:
	var id := "%dthreads" % which
	if not _made.has(id):
		var m := MeshKit.new(330 + which)
		m.keep_shape = true
		m.stuff = "rope"
		var ring := []
		var thick := []
		for i in 17:
			ring.append(Vector3(cos(i * TAU / 16.0) * 0.30, 0.62, sin(i * TAU / 16.0) * 0.30))
			thick.append(0.011)
		m.tube(ring, thick, Color("b79a74"), 5, 24)
		for i in 7:
			var a := i * TAU / 7.0
			m.stick(Vector3(cos(a) * 0.30, 0.62, sin(a) * 0.30), Vector3(cos(a) * 0.26, 0.05 + 0.3 * float(i % 3) * 0.5, sin(a) * 0.26), 0.0022, Color("e2cfa4"), 3)
		for i in 3:
			var a := i * TAU / 3.0
			m.stick(Vector3(cos(a) * 0.30, 0.62, sin(a) * 0.30), Vector3(0, 0.86, 0), 0.004, Color("e2cfa4"), 3)
		_made[id] = m.mesh()
	return _made[id]
