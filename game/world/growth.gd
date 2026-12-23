class_name Growth
extends RefCounted
## What grows, lies and was built on the island beyond the landings, and the small islets out at sea. Where each thing
## stands is worked out by tools/make_island.py. Here they get their shapes, and all of one stretch are joined into one mesh.

enum { PALM_TALL, PALM_LEAN, BROADLEAF, TREE_FERN, BANKSIA, SHRUB, SHRUB_FLOWER, BOULDER, CLUMP, WALL, HUT, MOUTH }

const NAMES := ["palm_tall", "palm_lean", "broadleaf", "tree_fern", "banksia", "shrub", "shrub_flower", "boulder", "clump", "wall", "hut", "mouth"]
const LOOKS := 4  ## Different shapes of each, so that no two neighbours match.
const INNER := 84.0  ## The land is in pieces: five in the middle, and round them one at each landing and one between.

## Far islets: angle in degrees, distance from the middle, half its width, height, and what stands on top.
const ISLETS := [[33.0, 262.0, 15.0, 13.0, "arch"], [52.0, 300.0, 9.0, 17.0, ""], [118.0, 285.0, 17.0, 9.0, "door"], [186.0, 268.0, 8.0, 21.0, "nest"], [252.0, 300.0, 20.0, 8.0, "lamp"], [322.0, 275.0, 11.0, 14.0, ""]]


static func piece_at(x: float, z: float) -> int:
	var gap := TAU / 5.0
	var a := atan2(x, z)
	var near := posmod(roundi(a / gap), 5)
	if Vector2(x, z).length() < INNER:
		return 10 + near
	var off := wrapf(a - near * gap, -PI, PI)
	return near if absf(off) < deg_to_rad(13.0) else 5 + (near if off > 0.0 else posmod(near - 1, 5))


## One mesh for each piece of land. `things` holds six numbers each: what, x, y, z, turn and size.
static func build(things: PackedFloat32Array, look: Look) -> Array[MeshInstance3D]:
	var models := {}
	var groups := {}
	for i in range(0, things.size(), 6):
		var what := int(things[i])
		var key := Vector2i(what, (i / 6) % LOOKS)
		if not models.has(key):
			models[key] = _model(what, key.y)
		var at := Vector3(things[i + 1], things[i + 2], things[i + 3])
		var size := things[i + 5]
		var by := Vector3(1.0, 0.88 + 0.24 * fposmod(i * 0.137, 1.0), 1.0) * size
		var p := piece_at(at.x, at.z)
		if not groups.has(p):
			groups[p] = []
		groups[p].append([models[key], Transform3D(Basis(Vector3.UP, things[i + 4]).scaled_local(by), at), Color.WHITE])
	var out: Array[MeshInstance3D] = []
	for p: int in groups:
		var node := MeshInstance3D.new()
		node.name = "growth_%d" % p
		node.mesh = Nature._join(groups[p], false)
		node.material_override = look.paint
		look.set_far(node)
		out.append(node)
	return out


## The model sculpted for far away, once there is one, or the one drawn here.
static func _model(what: int, which: int) -> Array:
	if ResourceLoader.exists(Nature.SCULPT):
		var sculpted: Mesh = load(Nature.SCULPT).mesh(NAMES[what] + "_far")
		if sculpted:
			return sculpted.surface_get_arrays(0)
	var m := MeshKit.new(what * 10 + which + 1)
	m.keep_shape = true
	match what:
		PALM_TALL: _palm(m, 4.6, 0.35 + 0.2 * which)
		PALM_LEAN: _palm(m, 3.3, 1.3 + 0.25 * which)
		BROADLEAF: _broadleaf(m, which)
		TREE_FERN: _tree_fern(m)
		BANKSIA: _banksia(m, which)
		SHRUB: _shrub(m, [Color("4f7a3c"), Color("6b8a45"), Color("3f6a44"), Color("7d8c4a")][which], false)
		SHRUB_FLOWER: _shrub(m, Color("557f42"), true, [Color("e58aa6"), Color("f6ead2"), Color("b58acb"), Color("f0b64e")][which])
		BOULDER: _boulder(m, which)
		CLUMP: _clump(m, which)
		WALL: _wall(m)
		MOUTH: _mouth(m)
		HUT: Scenery.cottage(m, Vector3.ZERO, 0.0, [Color("f3e3c8"), Color("a9c4bd"), Color("f0c98f"), Color("e6d3c0")][which], [Color("b8553f"), Color("4b6470"), Color("b8553f"), Color("c08a3e")][which])
	return m.mesh().surface_get_arrays(0)


static func _crown(m: MeshKit, at: Vector3, radius: Vector3, low: Color, high: Color, nu := 7, nv := 4, lumps := 0.12) -> void:
	m.ball(at, radius, func(_u: float, _v: float, p: Vector3) -> Color:
		return low.lerp(high, smoothstep(-0.55, 0.95, (p.y - at.y) / radius.y)), nu, nv, lumps)


static func _palm(m: MeshKit, tall: float, lean: float) -> void:
	var top := Vector3(lean, tall, 0.2)
	m.tube([Vector3(0, -0.2, 0), Vector3(lean * 0.25, tall * 0.5, 0.05), top], [0.20, 0.13, 0.10], Color("a08163"), 4, 3)
	var turn := m.rng.randf() * TAU
	for i in 9:
		var a := turn + i * TAU / 9.0 + m.rng.randf_range(-0.12, 0.12)
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		var long := 1.75 + 0.35 * (i % 2)
		var up := 0.75 - 0.35 * (i % 2)
		var c := m.vary(Color("4f8a3f"), 0.05)
		m.surf(2, 3, func(u: float, v: float) -> Vector3:
			return top + d * v * long + Vector3(0, up * sin(v * 2.2) - 1.25 * v * v - absf(u - 0.5) * 0.34, 0) + side * (u - 0.5) * (0.12 + 0.85 * sin(PI * minf(v * 0.85 + 0.12, 1.0))),
			func(u: float, v: float, _p: Vector3) -> Color: return c.darkened(0.25 * (1.0 - v)).lerp(Color("c9d678"), v * 0.55 + 0.3 * float(absf(u - 0.5) < 0.1)), false, false,
			func(_u: float, v: float) -> float: return v * 0.08)


static func _broadleaf(m: MeshKit, which: int) -> void:
	var green: Color = [Color("3d7444"), Color("4f8440"), Color("2f6a4a"), Color("5f8b3c")][which]
	m.tube([Vector3(0, -0.2, 0), Vector3(0.12, 2.0, 0)], [0.20, 0.13], Color("6f5644"), 4, 1)
	for b: Array in [[0.0, 2.75, 0.0, 1.05, 0.85], [0.85, 2.15, 0.25, 0.85, 0.62], [-0.55, 2.25, 0.70, 0.80, 0.58], [-0.45, 2.05, -0.75, 0.85, 0.60]]:
		_crown(m, Vector3(b[0], b[1] + 0.12 * which * float(b[0] == 0.0), b[2]), Vector3(b[3], b[4], b[3]), green.darkened(0.42), m.vary(green.lerp(Color("b4cd68"), 0.42), 0.04), 7, 4, 0.14)


static func _tree_fern(m: MeshKit) -> void:
	m.tube([Vector3(0, -0.2, 0), Vector3(0.1, 2.3, 0)], [0.17, 0.13], Color("54453a"), 4, 1)
	var c := m.vary(Color("37793f"), 0.05)
	for i in 10:
		var a := i * TAU / 10.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP)
		m.surf(2, 3, func(u: float, v: float) -> Vector3:
			return Vector3(0.1, 2.3, 0) + d * v * 1.55 + Vector3(0, 0.62 * sin(v * 2.4) - 0.8 * v * v - absf(u - 0.5) * 0.14, 0) + side * (u - 0.5) * 0.75 * sin(PI * minf(v * 0.85 + 0.12, 1.0)),
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("a9cc66"), v * 0.55 + 0.25 * float(absf(u - 0.5) < 0.1)), false, false,
			func(_u: float, v: float) -> float: return v * 0.05)


## Bent by the wind, with flat plates of leaves.
static func _banksia(m: MeshKit, which: int) -> void:
	var bend := 0.7 + 0.25 * which
	m.tube([Vector3(0, -0.2, 0), Vector3(bend * 0.25, 0.9, 0), Vector3(bend, 1.75, 0.1)], [0.19, 0.13, 0.07], Color("7d6654"), 4, 2)
	m.tube([Vector3(bend * 0.3, 0.95, 0), Vector3(-0.35, 1.45, -0.2)], [0.10, 0.05], Color("7d6654"), 4, 1)
	var green := Color("5d7a4e") if which % 2 else Color("6d8450")
	for b: Array in [[bend, 1.95, 0.1, 0.95, 0.36], [bend * 0.35, 2.15, -0.45, 0.80, 0.32], [-0.45, 1.65, -0.2, 0.62, 0.28], [bend + 0.55, 1.65, 0.45, 0.55, 0.26]]:
		_crown(m, Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[3] * 0.85), green.darkened(0.45), m.vary(green.lerp(Color("c3c77c"), 0.35), 0.04), 7, 4, 0.12)


## A dark heart with leaves standing out of it all round.
static func _shrub(m: MeshKit, green: Color, flowers: bool, petal := Color.WHITE) -> void:
	_crown(m, Vector3(0, 0.22, 0), Vector3(0.52, 0.42, 0.50), green.darkened(0.55), green.darkened(0.1), 6, 3, 0.15)
	for i in 17:
		var a := i * 2.4
		var up := 0.15 + 0.85 * fposmod(i * 0.618, 1.0)
		var out := Vector3(cos(a) * sqrt(1.0 - up * up * 0.9), up * 0.95, sin(a) * sqrt(1.0 - up * up * 0.9))
		var side := out.cross(Vector3.UP).normalized() * 0.15
		var root := Vector3(0, 0.12, 0) + out * 0.30
		var tip := Vector3(0, 0.12, 0) + out * (0.80 + 0.12 * (i % 3))
		var mid := root.lerp(tip, 0.55) + Vector3(0, 0.05, 0)
		var c := m.vary(green.lerp(Color("c6d27c"), 0.15 + 0.45 * up), 0.05)
		if flowers and i % 5 < 3 and up > 0.35:
			c = petal
			side *= 0.8
		var from := m.points.size()
		for p: Array in [[root, c.darkened(0.45), 0.0], [mid - side, c, 0.02], [mid + side, c.darkened(0.12), 0.02], [tip, c.lightened(0.12), 0.04]]:
			m.points.append(p[0])
			m.normals.append((out + Vector3(0, 0.35, 0)).normalized())
			m.colors.append(p[1])
			m.extras.append(Vector2(p[2], 0.0))
		m.indices.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2])


static func _boulder(m: MeshKit, which: int) -> void:
	var c: Color = [Color("a89a86"), Color("978e80"), Color("b39a7c"), Color("8f8b80")][which]
	var wide := Vector3([1.0, 0.85, 1.15, 0.9][which], [0.68, 0.95, 0.5, 0.75][which], [0.85, 0.8, 0.9, 1.05][which])
	m.ball(Vector3(0, wide.y * 0.45, 0), wide, func(_u: float, _v: float, p: Vector3) -> Color:
		return c.darkened(0.35).lerp(c, smoothstep(0.0, 0.5, p.y)).lerp(Color("aab17a"), smoothstep(0.7, 1.0, p.y / (wide.y * 1.45)) * 0.5), 7, 5, 0.16)


static func _clump(m: MeshKit, which: int) -> void:
	var low: Color = [Color("6f7d42"), Color("8a7f45"), Color("7d8a4a"), Color("9a8a4c")][which]
	var tip: Color = [Color("cfd08a"), Color("ead9a0"), Color("dcd796"), Color("f0dfaa")][which]
	for i in 7:
		var a := i * 2.4 + which
		var d := Vector3(cos(a), 0, sin(a))
		var side := d.cross(Vector3.UP) * 0.05
		var at := d * 0.09
		var mid := at + d * 0.16 + Vector3(0, 0.42, 0)
		var end := at + d * (0.44 + 0.05 * (i % 3)) + Vector3(0, 0.62 + 0.08 * (i % 3), 0)
		var from := m.points.size()
		for p: Array in [[at - side, low, 0.0], [at + side, low, 0.0], [mid - side * 0.8, low.lerp(tip, 0.6), 0.05], [mid + side * 0.8, low.lerp(tip, 0.6), 0.05], [end, tip, 0.11]]:
			m.points.append(p[0])
			m.normals.append((Vector3.UP + d * 0.4).normalized())
			m.colors.append(p[1])
			m.extras.append(Vector2(p[2], 0.0))
		m.indices.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2, from + 2, from + 3, from + 4])


## A length of dry stone wall, its open side facing +z.
static func _wall(m: MeshKit) -> void:
	for s: Array in [[-0.72, 0.42, 0.62], [0.02, 0.5, 0.78], [0.74, 0.44, 0.66]]:
		var c := m.vary(Color("a59c8b"), 0.06)
		m.box(Vector3(s[0], s[2] * 0.72, 0.0), Vector3(0.70, s[2] * 1.5, 0.55), c, Vector3(0, m.rng.randf_range(-0.12, 0.12), m.rng.randf_range(-0.05, 0.05)), 0.05)


## A way into the rock, taller than a person, with a breath of cold light in it after dark.
static func _mouth(m: MeshKit) -> void:
	var from := m.points.size()
	var rim := 12
	m.points.append(Vector3(0, 1.3, -0.1))
	m.normals.append(Vector3.BACK)
	m.colors.append(Color("120d18"))
	m.extras.append(Vector2(0, -0.45))
	for i in rim + 1:
		var a := lerpf(-0.35, PI + 0.35, float(i) / rim)
		m.points.append(Vector3(cos(a) * 1.75, 0.9 + sin(a) * 2.1, 0.25))
		m.normals.append(Vector3.BACK)
		m.colors.append(Color("2b1a20"))
		m.extras.append(Vector2(0, -0.05))
		if i > 0:
			m.indices.append_array([from, from + i, from + i + 1])
	var path := []
	for i in 7:
		var a := lerpf(-0.55, PI + 0.55, i / 6.0)
		path.append(Vector3(cos(a) * (2.05 + 0.15 * sin(i * 2.0)), 0.9 + sin(a) * (2.35 + 0.15 * cos(i * 3.0)), 0.15))
	m.tube(path, [0.75, 0.55, 0.62, 0.8, 0.6, 0.5, 0.8], func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("9a5a3c").lerp(Color("d9a072"), 0.5 + 0.5 * sin(p.y * 3.2)).darkened(0.25 * smoothstep(1.0, -0.2, p.y)), 6, 12)


# --- Out at sea and along the water's edge -----------------------------------------------------------------------------


static func islet_height(x: float, z: float) -> float:
	for i: Array in ISLETS:
		var a := deg_to_rad(i[0])
		var d := Vector2(x, z).distance_to(Vector2(sin(a), cos(a)) * i[1])
		if d < i[2] + 8.0:
			return lerpf(1.5, Island.SEA_FLOOR, smoothstep(i[2] - 2.0, i[2] + 8.0, d))
	return Island.SEA_FLOOR


## Rock worn by the sea: layers of different width, a dark wet foot and whatever grows on top.
static func _stack(m: MeshKit, at: Vector3, wide: float, high: float, low: Color, pale: Color, green: Color, nu := 11, steps := 7) -> void:
	var seed_ := m.rng.randf() * 50.0
	var widths := []
	for i in steps + 1:
		widths.append(m.rng.randf_range(0.86, 1.10) * lerpf(1.12, 0.74, float(i) / steps))
	m.surf(nu, steps * 2 + 2, func(u: float, v: float) -> Vector3:
		var k := v * (steps * 2 + 2)
		var a := u * TAU
		var ring := int(minf(k, steps * 2)) / 2
		var r: float = widths[ring] * wide * (1.0 + 0.16 * sin(a * 2.0 + seed_) + 0.09 * sin(a * 5.0 + seed_ * 2.0))
		var y := -2.0 + (high + 2.0) * (ring + 0.92 * (int(k) % 2)) / steps
		if k > steps * 2 + 0.5:
			y = high * (1.02 if k < steps * 2 + 1.5 else 1.10)
			r *= 0.72 if k < steps * 2 + 1.5 else 0.0
		return at + Vector3(cos(a) * r, minf(y, high * 1.1), sin(a) * r * 0.86),
		func(_u: float, v: float, p: Vector3) -> Color:
			var k := v * (steps * 2 + 2)
			var c := low.lerp(pale, fposmod(sin(floorf(k / 2.0) * 12.9 + seed_) * 43.7, 1.0))
			c = c.darkened(0.45 * smoothstep(1.3, 0.5, p.y - at.y))
			return green if k > steps * 2 - 0.5 else c, true)


## A bridge of rock from one foot to the other.
static func _bridge(m: MeshKit, path: Array, radii: Array, low: Color, pale: Color, green: Color) -> void:
	m.tube(path, radii, func(u: float, _v: float, p: Vector3) -> Color:
		var c := low.lerp(pale, 0.5 + 0.5 * sin(p.y * 1.7 + sin(p.x * 0.7) * 0.6))
		c = c.darkened(0.4 * smoothstep(1.4, 0.4, p.y))
		return c.lerp(green, smoothstep(0.72, 0.8, p.y / 10.5)), 9, 22)


## Rocks standing in the sea near the landings, close enough to belong to them.
static func shallows(look: Look) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var m := MeshKit.new(31)
	m.keep_shape = true
	m.xf = Island.landing("grass_shoulder")
	# The arch the headland ends in.
	_bridge(m, [Vector3(25, -3, 7), Vector3(26, 5, 9), Vector3(30, 10, 11), Vector3(36, 10.6, 12), Vector3(41, 6.5, 12.5), Vector3(42.5, -3, 13)], [4.2, 3.3, 2.5, 2.3, 2.6, 3.4], Color("a9734e"), Color("d8ab80"), Color("c9b468"))
	_stack(m, Vector3(50, 0, 7), 2.2, 6.5, Color("a9734e"), Color("d8ab80"), Color("c9b468"), 9, 5)
	out.append(_node(m, look))
	m = MeshKit.new(32)
	m.keep_shape = true
	m.xf = Island.landing("sounding_caves")
	for s: Array in [[23, 11.5, 2.4, 9.5], [28.5, 8.5, 1.9, 6.0], [33, 11, 2.9, 13.0], [-31, 10, 2.2, 8.0]]:
		_stack(m, Vector3(s[0], 0, s[1]), s[2], s[3], Color("a55c3c"), Color("e0a877"), Color("b3a25c"), 10, 6)
	out.append(_node(m, look))
	return out


static func _node(m: MeshKit, look: Look) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = m.mesh()
	node.material_override = look.paint
	look.set_far(node)
	return node


## Six islets, each with its own outline against the sky, all in one mesh.
static func islets(look: Look) -> MeshInstance3D:
	var m := MeshKit.new(33)
	m.keep_shape = true
	var low := Color("7f7466")
	var pale := Color("b8a98d")
	var green := Color("7f9150")
	for i: Array in ISLETS:
		var a := deg_to_rad(i[0])
		m.xf = Transform3D(Basis(Vector3.UP, a + 0.5), Vector3(sin(a), 0, cos(a)) * i[1])
		var w: float = i[2]
		var h: float = i[3]
		match i[4]:
			"arch":
				_bridge(m, [Vector3(-w, -3, 0), Vector3(-w * 0.85, h * 0.5, 0), Vector3(-w * 0.3, h * 0.92, 0), Vector3(w * 0.3, h * 0.85, 1), Vector3(w * 0.7, h * 0.4, 1), Vector3(w * 0.8, -3, 1)], [5.0, 4.4, 3.2, 2.4, 2.6, 3.2], low, pale, green)
				_stack(m, Vector3(w * 1.25, 0, -2), 2.4, h * 0.45, low, pale, green, 8, 4)
			"door":  # A door, and no house.
				_stack(m, Vector3.ZERO, w * 0.62, h * 0.55, low, pale, green)
				_stack(m, Vector3(w * 0.25, 0, 1), w * 0.36, h, low, pale, green, 10, 6)
				var top := Vector3(w * 0.25, h * 1.02, 1)
				m.box(top + Vector3(0, 1.5, 0), Vector3(1.7, 3.2, 0.22), Color("c2503c"), Vector3(0, -1.0, 0))
				m.box(top + Vector3(0, 3.2, 0), Vector3(2.4, 0.35, 0.5), Color("efe2c8"), Vector3(0, -1.0, 0))
				for s: float in [-1.0, 1.0]:
					m.box(top + Vector3(cos(-1.0) * s, 1.55, -sin(-1.0) * s), Vector3(0.3, 3.3, 0.45), Color("efe2c8"), Vector3(0, -1.0, 0))
			"nest":
				_stack(m, Vector3.ZERO, w * 0.62, h, low, pale, Color("a08a62"), 10, 9)
				m.tube([Vector3(0, h * 1.03, 0), Vector3(0, h * 1.03 + 0.9, 0)], [w * 0.42, w * 0.52], Color("8a6a48"), 10, 1)
				_stack(m, Vector3(w * 1.1, 0, 2), 2.0, h * 0.3, low, pale, green, 8, 4)
			"lamp":  # Somebody lights it.
				_stack(m, Vector3.ZERO, w * 0.6, h * 0.5, low, pale, green)
				_stack(m, Vector3(-w * 0.2, 0, 0), w * 0.3, h, low, pale, green, 9, 5)
				m.tube([Vector3(-w * 0.2, h, 0), Vector3(-w * 0.2, h + 4.6, 0)], [0.9, 0.62], func(_u: float, v: float, _p: Vector3) -> Color:
					return Color("f3e8d2") if fposmod(v * 2.0, 1.0) < 0.5 else Color("b8553f"), 9, 8)
				m.glow = 1.0
				m.tube([Vector3(-w * 0.2, h + 4.6, 0), Vector3(-w * 0.2, h + 5.7, 0)], [0.55, 0.55], Color("f2dd9c"), 8, 1)
				m.glow = 0.0
				m.tube([Vector3(-w * 0.2, h + 5.7, 0), Vector3(-w * 0.2, h + 6.7, 0)], [0.85, 0.05], Color("4b6470"), 8, 1)
			_:
				_stack(m, Vector3.ZERO, w * 0.5, h, low, pale, green)
				_stack(m, Vector3(-w * 0.75, 0, 1), w * 0.3, h * 0.55, low, pale, green, 9, 5)
				_stack(m, Vector3(w * 0.8, 0, -1), w * 0.22, h * 0.3, low, pale, green, 8, 4)
	return _node(m, look)
