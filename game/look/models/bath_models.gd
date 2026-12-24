class_name BathModels
extends RefCounted
## The old bath house behind the Green Pool: a tall round room of tiles with a hole in its roof, a warm bath sunk in the
## floor, a wall of tiles that turn over, and the tin bath under them. In its own space: y is up from the floor, +z is
## towards the view.

const ROUND := 4.2
const STRAIGHT := 5.4  ## As far up as the walls go before the roof begins.
const HIGH := 9.0
const HOLE := 1.05
const BATH := Vector3(0, 0, 1.0)
const WIDE := 1.75
const WATER := -0.10
const TIN := Vector3(0, 0, -2.45)
const TAP := Vector3(0.98, 1.12, -3.36)
const FROG := Vector3(0, 1.02, -3.42)
const DOOR := Vector3(-3.05, 0, -2.55)
const WALL := Vector3(0, 3.42, -3.40)  ## The middle of the picture.
const PICTURE := Vector2(4.2, 3.15)
const ENTRY := Vector2i(-2, -2)
const BY_TAP := Vector2i(1, -2)
const LAMPS := [Vector3(-2.75, 3.05, -2.62), Vector3(2.75, 3.05, -2.62)]
const TINNY := Color("a9b7b8")
const BLUE := Color("2c4f8c")
const OLD_STONE := Color("b9ab90")
const WOOD := Color("a87f55")
const BRASS := Color("c79a4e")


static func at(t: Vector2i) -> Vector3:
	return Vector3(t.x, 0, t.y)


static func in_bath(x: float, z: float, more := 0.0) -> bool:
	return Vector2(x - BATH.x, z - BATH.z).length() < WIDE + more


static func can_walk(t: Vector2i) -> bool:
	if in_bath(t.x, t.y, 0.18) or t.y > 3 or t.y < -2 or absi(t.x) > 3:
		return false
	if t == Vector2i(0, -2):
		return false
	return Vector2(t).length() < 3.2


## The tiled parts, for their own shader. Red says which part a point is.
static func walls(m: MeshKit) -> void:
	m.keep_shape = true
	m.surf(48, 16, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var y := v * 2.0 * STRAIGHT
		var r := ROUND
		if v > 0.5:
			var up := (v - 0.5) * 2.0 * acos(HOLE / ROUND)
			r = ROUND * cos(up)
			y = STRAIGHT + (HIGH - STRAIGHT) * sin(up) / sin(acos(HOLE / ROUND))
		return Vector3(cos(a) * r, y, sin(a) * r), Color(0, 0, 0), true, false)


static func ground(m: MeshKit) -> void:
	m.keep_shape = true
	m.surf(48, 8, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var far := ROUND + 0.2 if sin(a) < 0.25 else lerpf(ROUND + 0.2, 10.0, smoothstep(0.25, 0.7, sin(a)))
		var edge := Vector2(BATH.x + cos(a) * WIDE, BATH.z + sin(a) * WIDE)
		var out := Vector2(cos(a), sin(a)) * far
		var p := edge.lerp(out, pow(v, 1.3))
		return Vector3(p.x, 0, p.y), Color(0.25, 0, 0), true, false)
	var down := [[1.0, 0.0], [0.995, -0.34], [0.76, -0.345], [0.755, -0.62], [0.55, -0.625], [0.545, -0.92], [0.0, -0.925]]
	for i in down.size() - 1:  # Each step on its own, so that its edges stay sharp.
		m.surf(40, 1, func(u: float, v: float) -> Vector3:
			var r := lerpf(down[i][0], down[i + 1][0], v) * WIDE
			return Vector3(BATH.x + cos(u * TAU) * r, lerpf(down[i][1], down[i + 1][1], v), BATH.z + sin(u * TAU) * r), Color(0.5, 0, 0), true, false)
	# The green seen through the door.
	var side := Vector3(-DOOR.z, 0, DOOR.x).normalized() * 0.52
	var out_ := Vector3(DOOR.x, 0, DOOR.z).normalized() * 0.03
	m.surf(8, 5, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		return DOOR + out_ + side * x + Vector3(0, v * (1.25 + 0.52 * sqrt(maxf(0.0, 1.0 - x * x))), 0), Color(0.75, 0, 0), false, true)


static func water() -> ArrayMesh:
	var points := PackedVector3Array([BATH + Vector3(0, WATER, 0)])
	var colors := PackedColorArray([Color.BLACK])
	var indices := PackedInt32Array()
	for i in 40:
		var a := i * TAU / 40
		points.append(BATH + Vector3(cos(a) * WIDE, WATER, sin(a) * WIDE))
		colors.append(Color(1, 0, 0))
		indices.append_array([0, 1 + i, 1 + (i + 1) % 40])
	return _sheet(points, colors, indices, PackedVector2Array())


static func picture() -> ArrayMesh:
	var s := PICTURE * 0.5
	return _sheet(PackedVector3Array([WALL + Vector3(-s.x, -s.y, 0), WALL + Vector3(s.x, -s.y, 0), WALL + Vector3(s.x, s.y, 0), WALL + Vector3(-s.x, s.y, 0)]),
		PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]), PackedInt32Array([0, 2, 1, 0, 3, 2]),
		PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]))


## Three sheets of steam, one over the tin bath and two over the warm one, and the light from the roof.
static func steam() -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for p: Array in [[Vector3(0, 2.3, -2.9), 2.3, 2.2, 1.0], [Vector3(-0.4, 1.0, 0.2), 2.1, 1.3, 0.55], [Vector3(0.5, 0.8, 1.7), 1.9, 1.1, 0.5]]:
		var k := points.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(p[0] + Vector3(c.x * p[1], c.y * p[2], 0))
			colors.append(Color(0, p[3], fposmod(k * 0.23, 1.0)))
			uvs.append(Vector2(c.x * 0.5 + 0.5, 0.5 - c.y * 0.5))
		indices.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	return _sheet(points, colors, indices, uvs)


static func beam() -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var from := Vector3(0, HIGH, 0)
	var to := Vector3(0.45, -0.1, 0.45)
	for i in 25:
		var a := i * TAU / 24
		for j in 2:
			var c := to if j else from
			points.append(c + Vector3(cos(a), 0, sin(a)) * (1.45 if j else HOLE * 0.94))
			normals.append(Vector3(cos(a), 0, sin(a)))
			colors.append(Color(1, 1, 0))
			uvs.append(Vector2(i / 24.0, 1.0 - j))
		if i < 24:
			var k := i * 2
			indices.append_array([k, k + 2, k + 1, k + 1, k + 2, k + 3])
	return _sheet(points, colors, indices, uvs, normals)


static func _sheet(points: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array, uvs: PackedVector2Array, normals := PackedVector3Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	if uvs:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if normals:
		arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Everything that stands about: the frame, the pipes, the ladder somebody had to fetch and the brush that went with it.
static func things(m: MeshKit) -> void:
	var s := PICTURE * 0.5 + Vector2(0.10, 0.10)
	m.stuff = "stone"
	for side: float in [-1.0, 1.0]:
		m.box(WALL + Vector3(side * s.x, 0, 0.02), Vector3(0.22, s.y * 2.0 + 0.2, 0.20), OLD_STONE, Vector3.ZERO, 0.01)
		m.box(WALL + Vector3(0, side * s.y, 0.02), Vector3(s.x * 2.0 + 0.2, 0.22, 0.20), OLD_STONE.lightened(0.05), Vector3.ZERO, 0.01)
	m.box(FROG + Vector3(0, -0.09, 0.12), Vector3(0.80, 0.16, 0.62), OLD_STONE, Vector3.ZERO, 0.012)
	m.box(FROG + Vector3(0, -0.24, 0.02), Vector3(0.44, 0.18, 0.36), OLD_STONE.darkened(0.08), Vector3.ZERO, 0.012)
	# Round the door.
	var side_ := Vector3(-DOOR.z, 0, DOOR.x).normalized()
	for i in 17:
		var k := i / 16.0
		var x := cos(PI * clampf((k - 0.30) / 0.40, 0.0, 1.0))
		var y := (k / 0.30 if k < 0.30 else ((1.0 - k) / 0.30 if k > 0.70 else 1.0)) * 1.25
		y += 0.56 * sin(PI * clampf((k - 0.30) / 0.40, 0.0, 1.0))
		m.ball(DOOR * 0.985 + side_ * -x * 0.62 + Vector3(0, y, 0), Vector3(0.20, 0.17, 0.20), m.vary(OLD_STONE, 0.07), 8, 6, 0.08)
	# Pipes.
	m.stuff = "brass"
	m.tube([Vector3(TAP.x, 0.0, -3.62), Vector3(TAP.x, 0.75, -3.62), TAP + Vector3(0, 0, -0.10), Vector3(0.52, 1.13, -3.44), Vector3(0.25, 1.12, -3.44)], [0.05, 0.05, 0.05, 0.05, 0.05], BRASS, 7, 14)
	# The ladder. It goes most of the way up.
	m.stuff = "wood"
	var foot := Vector3(2.35, 0, -1.35)
	var top := Vector3(3.30, 4.3, -2.30)
	var across := Vector3(0.50, 0, 0.50) * 0.42
	for d: float in [-1.0, 1.0]:
		m.stick(foot + across * d, top + across * d * 0.82, 0.045, WOOD, 6)
	for i in 9:
		var p := foot.lerp(top, (i + 0.8) / 9.6)
		m.stick(p - across, p + across, 0.030, WOOD.lightened(0.08), 5)
	# And the brush with the long handle, hung on it.
	var low := Vector3(1.90, 0.05, -2.30)
	var high := Vector3(2.55, 3.7, -3.02)
	m.stick(low, high, 0.032, WOOD.darkened(0.12), 6)
	m.stuff = "cloth"
	m.ball(high + Vector3(0.02, 0.12, 0.05), Vector3(0.20, 0.16, 0.15), Color("e8d9b0"), 11, 7, 0.10)
	m.stuff = "wood"
	m.ball(high + Vector3(0, 0.20, -0.02), Vector3(0.22, 0.06, 0.12), WOOD, 9, 5)
	# A stool with a towel nobody has used.
	var stool := Vector3(-2.35, 0, -0.65)
	m.ball(stool + Vector3(0, 0.46, 0), Vector3(0.34, 0.045, 0.34), WOOD, 12, 5)
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		m.stick(stool + Vector3(cos(a) * 0.17, 0.45, sin(a) * 0.17), stool + Vector3(cos(a) * 0.27, 0, sin(a) * 0.27), 0.032, WOOD.darkened(0.1), 5)
	m.stuff = "cloth"
	for i in 3:
		m.box(stool + Vector3(0, 0.55 + 0.095 * i, 0), Vector3(0.44 - 0.02 * i, 0.085, 0.32), [Color("f0e9d6"), BLUE, Color("f0e9d6")][i], Vector3(0, 0.06 * i, 0), 0.012)
	# Two lamps on brackets.
	m.stuff = "brass"
	for p: Vector3 in LAMPS:
		var out_ := Vector3(p.x, 0, p.z).normalized()
		m.stick(p + out_ * 0.42 + Vector3(0, -0.12, 0), p + Vector3(0, -0.12, 0), 0.028, BRASS, 5)
		m.ball(p + Vector3(0, -0.05, 0), Vector3(0.13, 0.085, 0.13), BRASS, 10, 6)
	m.stuff = ""
	for p: Vector3 in LAMPS:
		var was := m.glow
		m.glow = 0.9
		m.ball(p + Vector3(0, 0.11, 0), Vector3(0.095, 0.13, 0.095), Color("ffcf7a"), 9, 7)
		m.glow = was
	# Ferns that have found the damp.
	for p: Array in [[Vector3(-1.75, 0.0, -3.55), 0.55], [Vector3(-3.75, 0.0, 0.2), 0.6], [Vector3(3.55, 0.0, -0.4), 0.55]]:
		m.stuff = "leaf"
		for i in 9:
			var a := i * 2.4
			m.blade(p[0], Vector3(cos(a) * 0.55, 0.75 + 0.25 * sin(i * 1.7), sin(a) * 0.55) * (p[1] as float), 0.13 * p[1], Color("4c8a3c"), Color("8fc153"), 0.5, 0.0)
	m.stuff = ""


## The wheel on the pipe.
static func tap(m: MeshKit) -> void:
	m.stuff = "brass"
	var rim := []
	var r := []
	for i in 13:
		rim.append(Vector3(cos(i * TAU / 12.0) * 0.17, sin(i * TAU / 12.0) * 0.17, 0))
		r.append(0.028)
	m.tube(rim, r, BRASS, 6, 24)
	for i in 2:
		var d := Vector3(cos(i * PI * 0.5), sin(i * PI * 0.5), 0) * 0.17
		m.stick(-d, d, 0.020, BRASS.darkened(0.1), 5)
	m.stick(Vector3(0, 0, -0.14), Vector3(0, 0, 0.03), 0.035, BRASS.darkened(0.1), 7)
	m.ball(Vector3(0, 0, 0.035), 0.045, Color("d9635a"), 9, 6)
	m.stuff = ""


## The tin bath, about the middle of the floor it stands on, `long` from end to end. Somebody has scratched a crab in it.
static func tin(m: MeshKit, long: float) -> void:
	var s := long
	m.keep_shape = true
	m.stuff = "iron"
	var paint := func(u: float, v: float, p: Vector3) -> Color:
		var c := TINNY.lerp(Color("8fa3aa"), 0.5 + 0.5 * sin(u * TAU * 3.0 + v * 4.0))
		return c.lerp(Color("b98b62"), 0.45 * smoothstep(0.55, 0.95, sin(u * 17.0) * sin(v * 9.0 + 1.0)) + 0.25 * smoothstep(0.15, 0.0, v))
	var shell := func(u: float, v: float, inset: float) -> Vector3:
		var a := u * TAU
		var y := 0.06 + 0.36 * v
		var out := (0.80 + 0.20 * pow(v, 0.8)) - inset
		return Vector3(cos(a) * 0.50 * out, y + 0.03 * v * cos(a) * cos(a) + inset * 0.2, sin(a) * 0.32 * out) * s
	m.surf(28, 7, func(u: float, v: float) -> Vector3: return shell.call(u, v, 0.0), paint, true, true)
	m.surf(24, 5, func(u: float, v: float) -> Vector3: return shell.call(u, v, 0.025), Color("d7dcd2"), true, false)
	m.ball(Vector3(0, 0.075, 0) * s, Vector3(0.40, 0.012, 0.25) * s, Color("c3cbc4"), 16, 4)
	var rim := []
	var r := []
	for i in 21:
		rim.append(shell.call(i / 20.0, 1.0, 0.0))
		r.append(0.016 * s)
	m.tube(rim, r, TINNY.lightened(0.15), 6, 40)
	for y: float in [0.38, 0.62]:
		var band := []
		for i in 21:
			band.append(shell.call(i / 20.0, y, -0.004))
		m.tube(band, range(21).map(func(_i: int) -> float: return 0.007 * s), TINNY.darkened(0.16), 4, 40)
	for side: float in [-1.0, 1.0]:
		m.tube([Vector3(side * 0.485, 0.38, -0.08) * s, Vector3(side * 0.57, 0.36, -0.07) * s, Vector3(side * 0.57, 0.36, 0.07) * s, Vector3(side * 0.485, 0.38, 0.08) * s], [0.014 * s, 0.014 * s, 0.014 * s, 0.014 * s], BRASS, 6, 12)
		for front: float in [-1.0, 1.0]:
			m.ball(Vector3(side * 0.29, 0.035, front * 0.16) * s, Vector3(0.045, 0.045, 0.045) * s, BRASS, 8, 6)
	# The crab, as in the teapot and in the bell.
	m.stuff = ""
	var mark := Color("f6efdc")
	var on := func(x: float, y: float) -> Vector3:
		var v := (y - 0.06) / 0.36
		var out := 0.80 + 0.20 * pow(v, 0.8)
		return Vector3(x, y, sqrt(maxf(0.0, 1.0 - pow(x / (0.50 * out), 2.0))) * 0.32 * out + 0.004) * s
	var line := func(from: Vector2, to: Vector2) -> void: m.stick(on.call(from.x, from.y), on.call(to.x, to.y), 0.0075 * s, mark, 4)
	for i in 8:
		line.call(Vector2(cos(i * TAU / 8.0) * 0.068, 0.245 + 0.045 * sin(i * TAU / 8.0)), Vector2(cos((i + 1) * TAU / 8.0) * 0.068, 0.245 + 0.045 * sin((i + 1) * TAU / 8.0)))
	for side: float in [-1.0, 1.0]:
		for i in 3:
			line.call(Vector2(side * (0.035 + 0.022 * i), 0.210), Vector2(side * (0.055 + 0.034 * i), 0.172))
		line.call(Vector2(side * 0.066, 0.258), Vector2(side * 0.108, 0.310))
		line.call(Vector2(side * 0.108, 0.310), Vector2(side * 0.085, 0.330))
	m.keep_shape = false


## Water in it, a flat sheet to be raised and let down.
static func tin_water(m: MeshKit, long: float) -> void:
	m.stuff = "crackle"
	m.ball(Vector3.ZERO, Vector3(0.455, 0.010, 0.285) * long, Color("7fc4bd"), 20, 4)
	m.stuff = ""
