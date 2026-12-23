class_name PlugModels
extends RefCounted
## The plug in the rock pool at Washing Cove, the deep well under it, and what is at the bottom. In metres.

const CREAM := Color("fff1d6")
const BRICK := Color("d9694a")
const SEA := Color("4f9fae")
const GOLD := Color("eebb4a")
const PLUM := Color("8a5a86")
const MOSS := Color("8fae5c")
const INK := Color("231f2a")
const WOOD := Color("a57a52")
const SKIN := Color("5f86a6")
const FILL := -2.6
const DEEP := 11.0  ## From the water at the top to the floor.
const WIDE := 2.05
const ANEMONES := [Color("ef8f9c"), Color("f2b45a"), Color("b48fd6"), Color("7fc9a8"), Color("f07f63")]

static var _made := {}


static func piece(id: String) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		m.keep_shape = true
		_draw(m, id)
		_made[id] = m.mesh()
	return _made[id]


static func _draw(m: MeshKit, id: String) -> void:
	match id:
		"rest": _rest(m)
		"chain": _links(m, [Vector3.ZERO, Vector3(0, 3.2, 0)])
		"plug": _plug(m)
		"shelves": _shelves(m)
		"floor": _floor(m)
		"lights": _house_lights(m)
		"tower": _tower(m)
		"column": _column(m)
		"boat": _boat(m)
		"captain": _captain(m)
		"tub": _tub(m)
		"bather": _bather(m)
		"duck": _duck(m)
		"curtain": _curtain(m)
		"rail": _rail(m)
		"frame": _frame(m)
		"leaf": _leaf(m)
		"someone": _someone(m)
		"skin": _skin(m)
		"eye": _eye(m)
		"lid": _lid(m)
		_:
			if id.begins_with("house"):
				_house(m, int(id.right(1)))
			elif id.begins_with("crown"):
				_crown(m, int(id.right(1)))


# --- At the pool ------------------------------------------------------------------------------------------------------


static func _links(m: MeshKit, path: Array) -> void:
	m.stuff = "iron"
	var all := 0.0
	for i in path.size() - 1:
		all += path[i].distance_to(path[i + 1])
	var count := int(all / 0.105)
	for k in count:
		var along := (k + 0.5) * all / count
		var i := 0
		while i < path.size() - 2 and along > path[i].distance_to(path[i + 1]):
			along -= path[i].distance_to(path[i + 1])
			i += 1
		var way: Vector3 = (path[i + 1] - path[i]).normalized()
		var side := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		if k % 2:
			side = side.cross(way)
		var at: Vector3 = path[i] + way * along
		var ring := []
		for j in 9:
			var a := j * TAU / 8.0
			ring.append(at + way * cos(a) * 0.078 + side * sin(a) * 0.042)
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.017), GOLD, 5, 8)


## The chain as it lies there: out of the water, over the stones, and a ring to pull it by. 0 is the middle of the pool.
static func _rest(m: MeshKit) -> void:
	_plug(m)
	_links(m, [Vector3(0, 0.10, 0), Vector3(-0.05, 0.05, -0.45), Vector3(-0.10, 0.24, -0.85), Vector3(-0.12, 0.20, -1.12), Vector3(-0.02, 0.02, -1.42)])
	var ring := []
	for j in 17:
		var a := j * TAU / 16.0
		ring.append(Vector3(-0.02 + cos(a) * 0.19, 0.06 + 0.10 * sin(a), -1.60 + sin(a) * 0.17))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.034), BRICK, 7, 24)


static func _plug(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.surf(24, 6, func(u: float, v: float) -> Vector3:
		var p: Vector2 = [Vector2(0, -0.20), Vector2(0.17, -0.20), Vector2(0.21, -0.02), Vector2(0.27, 0.0), Vector2(0.27, 0.05), Vector2(0.08, 0.08), Vector2(0, 0.08)][roundi(v * 6.0)]
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x), func(_u: float, v: float, _p: Vector3) -> Color: return INK.lightened(0.12) if v < 0.45 else BRICK, true)
	m.stuff = "iron"
	m.ball(Vector3(0, 0.10, 0), 0.05, GOLD, 8, 6)


# --- The well ---------------------------------------------------------------------------------------------------------


static func _reach(a: float, y: float) -> float:
	var r := WIDE + 0.12 * sin(y * 1.9) + 0.07 * sin(a * 3.0 + y * 0.8) + 0.05 * sin(a * 5.0 - y)
	return r + 1.15 * smoothstep(2.6, 0.4, y)


## Seen from inside. UV.x goes round, UV.y is the height in metres.
static func well() -> ArrayMesh:
	if not _made.has("well"):
		var colors := [Color("2f6470"), Color("3f8590"), Color("7a6a9c"), Color("b06a7c"), Color("d08a62"), Color("d9b27a"), Color("a9b27c"), Color("8fae8c")]
		_made.well = ListeningModels._inside(44, 64, func(u: float, v: float) -> Vector3:
			var y := lerpf(-0.6, DEEP + 7.0, v)
			var r := _reach(u * TAU, y)
			return Vector3(sin(u * TAU) * r, y, cos(u * TAU) * r),
			func(_u: float, v: float) -> Color:
				var x := clampf(lerpf(-0.6, DEEP + 7.0, v) / DEEP, 0.0, 0.999) * (colors.size() - 1)
				return colors[int(x)].lerp(colors[int(x) + 1], x - int(x)),
			func(v: float) -> float: return lerpf(-0.6, DEEP + 7.0, v))
	return _made.well


## A flat round of water, UV in metres.
static func water() -> ArrayMesh:
	if not _made.has("water"):
		var points := PackedVector3Array()
		var uvs := PackedVector2Array()
		var tris := PackedInt32Array()
		for j in 15:
			for i in 49:
				var r := 3.4 * pow(j / 14.0, 1.6)
				var a := i * TAU / 48.0
				points.append(Vector3(cos(a) * r, 0, sin(a) * r))
				uvs.append(Vector2(cos(a), sin(a)) * r)
				if j < 14 and i < 48:
					var k := j * 49 + i
					tris.append_array([k, k + 1, k + 49, k + 1, k + 50, k + 49])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = tris
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_made.water = mesh
	return _made.water


## Somewhere on the far side, `aside` radians from straight ahead: inwards is +z.
static func _on_wall(aside: float, y: float) -> Transform3D:
	var a := PI - aside
	var r := _reach(fposmod(a, TAU), y)
	return Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a) * r, y, cos(a) * r))


## Who lives in the side of it, on ledges, from the top down.
static func _shelves(m: MeshKit) -> void:
	var things := [_mussels, _washing, _jar, _small_door, _stars, _lamp_snail, _teapot, _ferns]
	var where := [[-0.30, 9.9], [0.34, 8.9], [-0.42, 7.9], [0.26, 6.7], [-0.36, 5.7], [0.38, 4.8], [-0.30, 3.8], [0.48, 3.1]]
	for i in things.size():
		m.xf = _on_wall(where[i][0], where[i][1])
		m.stuff = "thrown"
		m.glow = 0.0
		if things[i] != _stars and things[i] != _washing:
			m.ball(Vector3(0, -0.14, 0.05), Vector3(0.62, 0.15, 0.42), [Color("8fae8c"), Color("d9b27a"), Color("d08a62"), Color("b06a7c"), Color("7a6a9c")][mini(i / 2, 4)].lightened(0.10), 18, 8, 0.05)
		things[i].call(m)
	m.xf = Transform3D()


static func _mussels(m: MeshKit) -> void:
	m.stuff = "smooth"
	for i in 7:
		var x := -0.36 + 0.12 * i
		m.ball(Vector3(x, 0.10 + 0.03 * (i % 3), 0.16 + 0.05 * (i % 2)), Vector3(0.06, 0.17, 0.085), Color("33446e").lerp(PLUM, 0.2 * (i % 3)), 9, 8)


static func _washing(m: MeshKit) -> void:
	m.stuff = "rope"
	m.tube([Vector3(-0.62, 0.42, 0.10), Vector3(0, 0.30, 0.30), Vector3(0.62, 0.42, 0.10)], [0.012, 0.012, 0.012], CREAM, 5, 12)
	m.stuff = "cloth"
	for i in 4:  # Socks, none of them a pair.
		var x := -0.36 + i * 0.24
		var c: Color = [BRICK, SEA, GOLD, PLUM][i]
		m.ball(Vector3(x, 0.20, 0.25), Vector3(0.05, 0.13, 0.03), c, 8, 7)
		m.ball(Vector3(x + 0.05, 0.08, 0.25), Vector3(0.09, 0.045, 0.03), c.lightened(0.15), 8, 6)


static func _jar(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.ball(Vector3(0, 0.22, 0.15), Vector3(0.24, 0.23, 0.24), Color("a4d8dc"), 18, 12)
	m.tube([Vector3(0, 0.40, 0.15), Vector3(0, 0.45, 0.15)], [0.15, 0.16], CREAM, 16, 1)
	m.ball(Vector3(0.0, 0.22, 0.36), Vector3(0.085, 0.05, 0.03), BRICK, 10, 7)
	m.ball(Vector3(-0.10, 0.22, 0.355), Vector3(0.035, 0.05, 0.02), BRICK, 7, 5)
	m.ball(Vector3(0.05, 0.235, 0.388), 0.012, INK, 5, 4)


static func _small_door(m: MeshKit) -> void:
	m.stuff = "wood"
	m.surf(16, 1, func(u: float, v: float) -> Vector3: return Vector3(lerpf(-0.22, 0.22, u), v * (0.34 + 0.20 * sqrt(maxf(0.0, 1.0 - pow(2.0 * u - 1.0, 2.0)))), 0.10), SEA)
	m.box(Vector3(0, 0.02, 0.24), Vector3(0.50, 0.05, 0.26), WOOD)
	m.stuff = "iron"
	m.ball(Vector3(0.12, 0.25, 0.12), 0.028, GOLD, 7, 5)
	m.glow = 0.9
	m.ball(Vector3(0.34, 0.42, 0.14), 0.06, Color("ffd16b"), 10, 7)
	m.glow = 0.0
	m.stuff = "wood"
	for s: float in [-1.0, 1.0]:  # A ladder down from it.
		m.stick(Vector3(s * 0.10 - 0.02, 0.02, 0.44), Vector3(s * 0.10 - 0.02, -0.95, 0.34), 0.016, WOOD)
	for i in 6:
		m.stick(Vector3(-0.12, -0.10 - i * 0.15, 0.43 - i * 0.015), Vector3(0.08, -0.10 - i * 0.15, 0.43 - i * 0.015), 0.013, WOOD)


static func _stars(m: MeshKit) -> void:
	m.stuff = "smooth"
	for each: Array in [[-0.28, 0.05, 0.24, GOLD], [0.30, 0.28, 0.17, BRICK], [0.12, -0.24, 0.13, CREAM]]:
		for k in 5:
			var a: float = k * TAU / 5.0 + each[0]
			var way := Vector3(sin(a), cos(a), 0)
			var at := Vector3(each[0], each[1], 0.08)
			m.tube([at, at + way * each[2] * 0.6, at + way * each[2]], [each[2] * 0.34, each[2] * 0.24, 0.012], each[3], 8, 6)


static func _lamp_snail(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.tube([Vector3(-0.30, 0.03, 0.20), Vector3(0, 0.05, 0.22), Vector3(0.22, 0.07, 0.24), Vector3(0.28, 0.20, 0.25)], [0.02, 0.07, 0.07, 0.055], Color("d9b48a"), 9, 12)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(0.28, 0.23, 0.25 + s * 0.02), Vector3(0.33, 0.33, 0.25 + s * 0.06), 0.012, Color("d9b48a"))
		m.ball(Vector3(0.33, 0.34, 0.25 + s * 0.06), 0.024, INK, 7, 5)
	m.stuff = "thrown"
	m.glow = 0.7
	m.ball(Vector3(-0.06, 0.22, 0.22), Vector3(0.19, 0.18, 0.13), Color("ffcf7a"), 16, 11)
	m.glow = 0.0


static func _teapot(m: MeshKit) -> void:
	m.stuff = "thrown"
	m.ball(Vector3(0, 0.18, 0.15), Vector3(0.21, 0.18, 0.21), CREAM, 16, 11)
	m.ball(Vector3(0, 0.36, 0.15), Vector3(0.10, 0.03, 0.10), SEA, 12, 6)
	m.ball(Vector3(0, 0.41, 0.15), 0.032, SEA, 8, 6)
	m.tube([Vector3(0.18, 0.14, 0.15), Vector3(0.28, 0.20, 0.15), Vector3(0.33, 0.32, 0.15)], [0.05, 0.036, 0.026], CREAM, 8, 8)
	m.tube([Vector3(-0.17, 0.28, 0.15), Vector3(-0.32, 0.27, 0.15), Vector3(-0.30, 0.12, 0.15), Vector3(-0.18, 0.09, 0.15)], [0.02, 0.022, 0.022, 0.02], CREAM, 7, 12)
	m.ball(Vector3(0, 0.19, 0.345), Vector3(0.09, 0.05, 0.022), BRICK, 10, 6)


static func _ferns(m: MeshKit) -> void:
	m.stuff = "smooth"
	for i in 6:
		var x := -0.35 + i * 0.14
		m.tube([Vector3(x, 0.0, 0.15), Vector3(x + 0.05 * sin(i), 0.25, 0.20), Vector3(x + 0.14 * sin(i * 1.7), 0.42 + 0.06 * (i % 2), 0.28)], [0.035, 0.030, 0.012], MOSS.lightened(0.1 * (i % 3)), 6, 8)


static func _height(r: float) -> float:
	return 0.075 * r * r + 0.028 * sin(r * 6.0) * smoothstep(1.2, 1.8, r)


static func _floor(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.surf(44, 18, func(u: float, v: float) -> Vector3:
		var r := v * 3.5
		return Vector3(cos(u * TAU) * r, _height(r), sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color: return Color("fff4dd").lerp(Color("e6c9a2"), smoothstep(0.3, 0.9, v)), true)
	for i in 7:  # What has not run off yet.
		var a := i * 2.4 + 1.1
		var r := 1.55 + 0.45 * sin(i * 2.7)
		m.ball(Vector3(cos(a) * r, _height(r) + 0.012, sin(a) * r), Vector3(0.24 + 0.07 * sin(i * 1.3), 0.012, 0.15), Color("5fbdbb"), 20, 5)
	for i in 15:
		var a := i * 2.4
		var r := 1.75 + 0.35 * sin(i * 1.9)
		m.ball(Vector3(cos(a) * r, _height(r) + 0.02, sin(a) * r), Vector3(0.10, 0.06, 0.085) * (0.7 + 0.5 * fposmod(i * 0.37, 1.0)), [CREAM, SEA, BRICK, Color("b9b4c4")][i % 4], 9, 6)


# --- What is down there -----------------------------------------------------------------------------------------------


## Limpets with a door and a chimney. Their lights are drawn by themselves, for all of them alike.
static func _house(m: MeshKit, i: int) -> void:
	var c: Color = [BRICK, SEA, GOLD][i]
	m.stuff = "thrown"
	m.surf(28, 8, func(u: float, v: float) -> Vector3:
		var r := 0.36 * pow(1.0 - v, 0.75) * (1.0 + 0.045 * cos(u * TAU * 9.0) * (1.0 - v))
		return Vector3(cos(u * TAU) * r, 0.56 * v, sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color: return CREAM if v < 0.36 else c.lightened(0.14 * float(int(u * 18.0) % 2)), true)
	m.tube([Vector3(0.13, 0.34, -0.05), Vector3(0.13, 0.60, -0.05)], [0.045, 0.05], CREAM, 9, 2)
	m.stuff = "wood"
	m.box(Vector3(0, 0.11, 0.335), Vector3(0.13, 0.23, 0.05), PLUM, Vector3(-0.35, 0, 0))


static func _house_lights(m: MeshKit) -> void:
	m.glow = 1.0
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.17, 0.20, 0.265), Vector3(0.062, 0.07, 0.03), Color("ffb648"), 10, 7)
	m.ball(Vector3(0, 0.35, 0.215), Vector3(0.05, 0.05, 0.03), Color("ffb648"), 10, 7)
	m.glow = 0.0


## The church, as far as there is one: a whelk, standing up, with a bell in it.
static func _tower(m: MeshKit) -> void:
	m.stuff = "thrown"
	for k in 6:
		var g := pow(0.76, k)
		m.ball(Vector3(0, 0.20 + (1.0 - g) * 1.15, 0), Vector3(0.34, 0.27, 0.34) * g, CREAM.lerp(PLUM, float(k % 2) * 0.55), 20, 11)
	m.stuff = "smooth"
	m.ball(Vector3(0, 0.56, 0.20), Vector3(0.12, 0.15, 0.06), INK.lightened(0.10), 12, 8)
	m.stuff = "iron"
	m.ball(Vector3(0, 0.55, 0.245), Vector3(0.06, 0.07, 0.04), GOLD, 10, 7)
	m.stuff = "wood"
	m.box(Vector3(0, 0.12, 0.335), Vector3(0.15, 0.24, 0.05), BRICK)


static func _column(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.tube([Vector3(0, -0.04, 0), Vector3(0, 0.18, 0), Vector3(0, 0.50, 0)], [0.21, 0.15, 0.17], Color("e8cdb0"), 14, 8)


## The arms of an anemone. 0 is where they meet.
static func _crown(m: MeshKit, i: int) -> void:
	var c: Color = ANEMONES[i]
	m.stuff = "smooth"
	m.ball(Vector3.ZERO, Vector3(0.17, 0.05, 0.17), c.darkened(0.25), 14, 6)
	for ring in 2:
		for k in 11:
			var a := (k + 0.5 * ring) * TAU / 11.0
			var way := Vector3(cos(a), 0, sin(a))
			var far := 0.36 - 0.12 * ring
			m.tube([way * 0.11, way * far * 0.75 + Vector3(0, 0.16 + 0.08 * ring, 0), way * far + Vector3(0, 0.30 + 0.12 * ring, 0)], [0.045, 0.040, 0.034], c.lightened(0.10 * ring), 7, 7)
			m.ball(way * far + Vector3(0, 0.31 + 0.12 * ring, 0), 0.047, CREAM, 7, 6)


static func _boat(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.surf(26, 9, func(u: float, v: float) -> Vector3:
		var z := lerpf(-0.80, 0.80, u)
		var w := 0.40 * pow(maxf(0.0, 1.0 - pow(absf(z) / 0.84, 2.6)), 0.7)
		var a := lerpf(-PI * 0.5, PI * 0.5, v)
		return Vector3(sin(a) * w, 0.36 - 0.36 * cos(a) + 0.10 * z * z, z), func(_u: float, v: float, _p: Vector3) -> Color: return CREAM if absf(v - 0.5) > 0.40 else BRICK, false)
	m.surf(20, 2, func(u: float, v: float) -> Vector3:
		var z := lerpf(-0.76, 0.76, u)
		var w := 0.37 * pow(maxf(0.0, 1.0 - pow(absf(z) / 0.84, 2.6)), 0.7)
		return Vector3((v * 2.0 - 1.0) * w, 0.30 + 0.10 * z * z, z), WOOD.lightened(0.15))
	m.box(Vector3(0, 0.46, -0.18), Vector3(0.36, 0.34, 0.42), CREAM)
	m.box(Vector3(0, 0.65, -0.18), Vector3(0.44, 0.05, 0.50), SEA)
	m.tube([Vector3(0, 0.66, -0.24), Vector3(0, 0.98, -0.27)], [0.09, 0.095], GOLD, 14, 3)
	m.tube([Vector3(0, 0.86, -0.257), Vector3(0, 0.95, -0.267)], [0.098, 0.10], INK.lightened(0.12), 14, 1)
	m.glow = 0.9
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.28, -0.08]:
			m.ball(Vector3(s * 0.185, 0.49, z), Vector3(0.015, 0.055, 0.055), Color("ffd16b"), 9, 7)
	m.glow = 0.0
	m.stuff = "iron"
	for z: float in [0.30, 0.55]:
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(s * 0.30, 0.34, z), Vector3(s * 0.28, 0.52, z), 0.012, GOLD)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.28, 0.52, 0.30), Vector3(s * 0.28, 0.52, 0.55), 0.012, GOLD)


## A snail with a cap and a spyglass. It looks along +z.
static func _captain(m: MeshKit) -> void:
	var c := Color("d9b48a")
	m.stuff = "smooth"
	m.glow = FILL
	m.tube([Vector3(0, 0.03, -0.24), Vector3(0, 0.05, 0.0), Vector3(0, 0.08, 0.14), Vector3(0, 0.26, 0.18)], [0.02, 0.075, 0.075, 0.075], c, 9, 12)
	m.stick(Vector3(-0.03, 0.30, 0.19), Vector3(-0.08, 0.41, 0.24), 0.013, c)
	m.ball(Vector3(-0.08, 0.42, 0.24), 0.030, INK, 8, 6)
	m.glow = 0.0
	m.stuff = "thrown"
	m.ball(Vector3(0, 0.20, -0.07), Vector3(0.11, 0.17, 0.17), SEA, 14, 10)
	m.ball(Vector3(0.07, 0.21, -0.06), Vector3(0.06, 0.10, 0.10), CREAM, 12, 8)
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.375, 0.16), Vector3(0.11, 0.045, 0.11), CREAM, 12, 7)
	m.ball(Vector3(0, 0.345, 0.22), Vector3(0.09, 0.015, 0.08), INK, 12, 5)
	m.stuff = "iron"
	m.tube([Vector3(0.05, 0.35, 0.22), Vector3(0.06, 0.37, 0.42)], [0.024, 0.024], GOLD, 9, 1)
	m.tube([Vector3(0.06, 0.37, 0.38), Vector3(0.07, 0.39, 0.56)], [0.034, 0.038], WOOD, 9, 1)


static func _tub(m: MeshKit) -> void:
	m.stuff = "thrown"
	m.surf(36, 8, func(u: float, v: float) -> Vector3:
		var p: Vector2 = [Vector2(0, 0.14), Vector2(0.60, 0.14), Vector2(0.78, 0.26), Vector2(0.88, 0.60), Vector2(0.95, 0.70), Vector2(0.93, 0.74), Vector2(0.86, 0.70), Vector2(0.80, 0.56), Vector2(0, 0.54)][roundi(v * 8.0)]
		return Vector3(cos(u * TAU) * p.x, p.y, sin(u * TAU) * p.x * 0.66), func(_u: float, v: float, _p: Vector3) -> Color: return SEA if v < 0.45 else CREAM, true)
	m.stuff = "iron"
	for x: float in [-0.55, 0.55]:
		for z: float in [-0.32, 0.32]:
			m.ball(Vector3(x, 0.08, z), Vector3(0.09, 0.09, 0.09), GOLD, 9, 7)
	m.tube([Vector3(0.90, 0.66, -0.12), Vector3(0.92, 0.98, -0.12), Vector3(0.72, 1.02, -0.10), Vector3(0.68, 0.90, -0.10)], [0.035, 0.035, 0.035, 0.04], GOLD, 8, 14)
	m.stuff = "smooth"
	for i in 26:  # Foam.
		var a := i * 2.4
		var r := sqrt((i + 0.5) / 26.0) * 0.70
		m.ball(Vector3(cos(a) * r, 0.58 + 0.03 * sin(i * 1.7), sin(a) * r * 0.64), 0.11 + 0.035 * sin(i * 2.9), Color("f4fbff"), 10, 7)


## Whose bath it was. It looks along +z.
static func _bather(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = FILL
	m.ball(Vector3(0, 0.70, 0), Vector3(0.32, 0.27, 0.25), BRICK, 18, 12)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.11, 0.90, 0.10), Vector3(s * 0.15, 1.18, 0.12), 0.032, BRICK)
		m.ball(Vector3(s * 0.15, 1.24, 0.13), 0.10, INK, 12, 8)
		m.ball(Vector3(s * 0.15 + 0.03, 1.28, 0.215), 0.028, Color(1.35, 1.35, 1.3), 7, 5)
	m.tube([Vector3(-0.30, 0.68, 0.08), Vector3(-0.50, 0.80, 0.16), Vector3(-0.46, 0.98, 0.18)], [0.075, 0.06, 0.05], BRICK, 8, 9)
	m.ball(Vector3(-0.46, 1.03, 0.18), Vector3(0.10, 0.12, 0.08), BRICK, 10, 8)
	m.tube([Vector3(0.30, 0.68, 0.08), Vector3(0.54, 0.74, 0.24), Vector3(0.62, 0.78, 0.34)], [0.075, 0.06, 0.05], BRICK, 8, 9)
	m.ball(Vector3(0.64, 0.79, 0.37), Vector3(0.12, 0.09, 0.09), BRICK, 10, 8)
	m.ball(Vector3(0, 0.66, 0.245), Vector3(0.045, 0.05, 0.02), INK, 9, 6)  # Oh.
	m.glow = 0.0
	m.stuff = "wood"
	m.stick(Vector3(-0.46, 0.86, 0.22), Vector3(-0.44, 1.42, 0.10), 0.022, WOOD)
	m.box(Vector3(-0.44, 1.42, 0.13), Vector3(0.14, 0.22, 0.05), WOOD)
	m.stuff = "smooth"
	m.box(Vector3(-0.44, 1.42, 0.18), Vector3(0.12, 0.20, 0.06), CREAM)
	m.stuff = "cloth"
	m.ball(Vector3(0, 0.93, -0.02), Vector3(0.21, 0.13, 0.20), Color("f2a7b5"), 16, 9)
	for i in 6:
		m.ball(Vector3(0.15 * cos(i * 1.05), 0.98, 0.14 * sin(i * 1.05)), 0.032, CREAM, 7, 5)


static func _duck(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.ball(Vector3(0, 0.07, 0), Vector3(0.13, 0.085, 0.10), GOLD, 12, 8)
	m.ball(Vector3(0.09, 0.18, 0), 0.07, GOLD, 11, 8)
	m.ball(Vector3(0.165, 0.17, 0), Vector3(0.04, 0.018, 0.035), BRICK, 8, 5)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(0.125, 0.20, s * 0.045), 0.013, INK, 6, 4)
	m.ball(Vector3(-0.12, 0.12, 0), Vector3(0.05, 0.04, 0.04), GOLD, 8, 6)


## Drawn along the rail: 0 is the end it is gathered at, and it reaches over +x.
static func _curtain(m: MeshKit) -> void:
	m.stuff = "cloth"
	for side in 2:
		m.surf(60, 4, func(u: float, v: float) -> Vector3: return Vector3(u * 1.96, 1.04 - v * 0.92, 0.055 * sin(u * TAU * 9.0)), func(u: float, _v: float, _p: Vector3) -> Color: return CREAM if fposmod(u * 9.0 + 0.25, 1.0) < 0.5 else SEA, false, side == 0)


static func _rail(m: MeshKit) -> void:
	m.stuff = "iron"
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 1.02, 0.0, 0.66), Vector3(s * 1.02, 1.09, 0.66), 0.025, GOLD, 8)
		m.ball(Vector3(s * 1.02, 1.12, 0.66), 0.045, GOLD, 9, 7)
	m.stick(Vector3(-1.02, 1.07, 0.66), Vector3(1.02, 1.07, 0.66), 0.018, GOLD, 8)


## A round door in a rock, and the dark behind it.
static func _frame(m: MeshKit) -> void:
	m.stuff = "thrown"
	m.ball(Vector3(0, 0.62, -0.62), Vector3(1.30, 1.10, 0.66), Color("8a93a8"), 26, 16, 0.05)
	m.stuff = "smooth"
	m.surf(36, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.62 * v, 0.72 + sin(u * TAU) * 0.62 * v, 0.045), INK, true)
	m.stuff = "wood"
	var ring := []
	for i in 33:
		ring.append(Vector3(cos(i * TAU / 32.0) * 0.67, 0.72 + sin(i * TAU / 32.0) * 0.67, 0.05))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.085), WOOD, 8, 48)
	m.box(Vector3(0, 0.04, 0.32), Vector3(0.95, 0.07, 0.42), WOOD.lightened(0.1))
	m.stuff = "iron"
	m.stick(Vector3(0.86, 1.10, 0.0), Vector3(0.92, 1.28, 0.40), 0.022, GOLD)
	m.glow = 0.95
	m.ball(Vector3(0.92, 1.14, 0.41), Vector3(0.10, 0.13, 0.10), Color("ffd16b"), 12, 9)
	m.glow = 0.0


## The door itself, hung at 0, reaching over +x.
static func _leaf(m: MeshKit) -> void:
	m.stuff = "wood"
	for z: float in [-0.03, 0.03]:
		m.surf(36, 1, func(u: float, v: float) -> Vector3: return Vector3(0.60 + cos(u * TAU) * 0.60 * v, sin(u * TAU) * 0.60 * v, z), BRICK, true, z > 0.0)
	for i in 4:
		var x := 0.24 + i * 0.24
		var h := sqrt(maxf(0.0, 0.36 - pow(x - 0.60, 2.0)))
		m.box(Vector3(x, 0, 0.034), Vector3(0.018, h * 1.94, 0.012), BRICK.darkened(0.35), Vector3.ZERO, 0.0)
	m.stuff = "iron"
	m.ball(Vector3(1.03, 0, 0.08), 0.055, GOLD, 10, 7)
	m.ball(Vector3(0.60, 0.20, 0.05), Vector3(0.05, 0.05, 0.03), GOLD, 9, 6)
	var ring := []
	for i in 13:
		ring.append(Vector3(0.60 + cos(i * TAU / 12.0) * 0.09, 0.11 + sin(i * TAU / 12.0) * 0.09, 0.07))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.017), GOLD, 6, 18)


## Who opens: mostly a nightcap and two eyes.
static func _someone(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.glow = FILL
	m.ball(Vector3(0, 0.0, 0), Vector3(0.34, 0.27, 0.20), PLUM.lightened(0.12), 18, 12)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.14, 0.24, 0.10), 0.125, CREAM, 14, 10)
		m.ball(Vector3(s * 0.14, 0.235, 0.185), Vector3(0.075, 0.08, 0.05), INK, 12, 8)
		m.ball(Vector3(s * 0.14 + 0.025, 0.265, 0.233), 0.02, Color(1.35, 1.35, 1.3), 6, 4)
	m.tube([Vector3(-0.09, -0.02, 0.195), Vector3(0, -0.055, 0.205), Vector3(0.09, -0.02, 0.195)], [0.012, 0.017, 0.012], INK, 6, 8)
	m.glow = 0.0
	m.stuff = "cloth"
	m.tube([Vector3(0, 0.30, -0.02), Vector3(0.05, 0.52, -0.02), Vector3(0.24, 0.60, 0.02), Vector3(0.36, 0.46, 0.08)], [0.25, 0.15, 0.08, 0.03], SEA, 14, 14)
	m.ball(Vector3(0.37, 0.43, 0.09), 0.065, CREAM, 9, 7)
	m.tube([Vector3(-0.24, 0.29, 0.06), Vector3(0, 0.33, 0.20), Vector3(0.24, 0.29, 0.06)], [0.04, 0.045, 0.04], CREAM, 8, 12)


## It was never a floor.
static func _skin(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.surf(48, 18, func(u: float, v: float) -> Vector3:
		var r := v * 3.5
		var lift := 0.62 * exp(-pow((r - 1.02) / 0.36, 2.0)) + 0.05 * sin(r * 11.0) * smoothstep(1.4, 1.8, r) * smoothstep(3.4, 2.2, r)
		return Vector3(cos(u * TAU) * r * 1.12, _height(r) + lift - 0.30 * smoothstep(0.9, 0.2, r), sin(u * TAU) * r), func(u: float, v: float, _p: Vector3) -> Color: return SKIN.lerp(Color("89adc4"), smoothstep(0.25, 0.75, v)).lightened(0.05 * sin(u * TAU * 3.0)), true)
	for i in 17:
		var a := i * 2.4 + 0.4
		var r := 1.65 + 0.55 * fposmod(i * 0.61, 1.0)
		m.ball(Vector3(cos(a) * r * 1.12, _height(r) + 0.05, sin(a) * r), Vector3(0.09, 0.06, 0.09) * (0.8 + 0.6 * fposmod(i * 0.37, 1.0)), CREAM.darkened(0.06), 9, 6)


## Looking along +y, so that it can be turned to look at anything.
static func _eye(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.surf(48, 30, func(u: float, v: float) -> Vector3:
		var a := v * PI
		return Vector3(sin(a) * cos(u * TAU), cos(a), sin(a) * sin(u * TAU)) * 0.90,
		func(u: float, v: float, _p: Vector3) -> Color:
			if v < 0.105:
				return INK
			if v < 0.235:
				return Color("e2a53c").lerp(Color("fbd98a"), 0.5 + 0.5 * sin(u * TAU * 22.0)).lerp(Color("8a4f2a"), smoothstep(0.215, 0.235, v))
			return Color("fff6e4"), true)
	m.ball(Vector3(-0.17, 0.875, -0.17), Vector3(0.10, 0.05, 0.10), Color(1.4, 1.4, 1.35), 12, 7)


## One half of an eyelid, closed when it is not turned. It turns about x.
static func _lid(m: MeshKit) -> void:
	m.stuff = "smooth"
	m.surf(32, 14, func(u: float, v: float) -> Vector3:
		var a := u * PI
		var b := v * PI * 0.5
		return Vector3(cos(a), sin(a) * cos(b), -sin(a) * sin(b)) * 0.965, func(_u: float, v: float, _p: Vector3) -> Color: return SKIN.lightened(0.10) if v > 0.09 else SKIN.darkened(0.42), false, false)


const PIECES := ["rest", "chain", "plug", "shelves", "floor", "house0", "house1", "house2", "lights", "tower", "column", "crown0", "crown1", "crown2", "crown3", "crown4", "boat", "captain",
	"tub", "bather", "duck", "curtain", "rail", "frame", "leaf", "someone", "skin", "eye", "lid"]


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	for id: String in PIECES:
		piece(id)
