class_name PassingModels
## What goes by while somebody rests, and what a fire does when a twig is tossed in. Each mesh is made the first time it
## is needed. Those marked bare are painted by look/shaders/passing.gdshader, where a colour's alpha is how much it shines.

const FISH := [Color("ffffff"), Color("ffe0c0"), Color("fff2d0")]
static var _kept := {}


static func make_all() -> void:
	for id: String in ["sail", "whale", "fish", "bottle", "petal", "stick", "cloud"]:
		find(id)
	for id: String in ["drop", "glint", "star", "lantern", "bell", "firefly", "ember", "disc", "letter", "flames"]:
		bare(id)


## Painted like everything else in the game.
static func find(id: String) -> ArrayMesh:
	if not _kept.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		m.keep_shape = true
		Callable(PassingModels, "_" + id).call(m)
		_kept[id] = m.mesh()
	return _kept[id]


static func bare(id: String) -> ArrayMesh:
	if not _kept.has(id):
		match id:
			"disc": _kept[id] = _disc()
			"letter": _kept[id] = _letter()
			"flames": _kept[id] = _flames()
			_:
				var m := MeshKit.new(hash(id) % 1000)
				Callable(PassingModels, "_" + id).call(m)
				_kept[id] = _plain(m)
	return _kept[id]


static func _plain(m: MeshKit) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.points
	a[Mesh.ARRAY_NORMAL] = m.normals
	a[Mesh.ARRAY_COLOR] = m.colors
	a[Mesh.ARRAY_TEX_UV2] = m.extras
	a[Mesh.ARRAY_INDEX] = m.indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## How many triangles one of them is.
static func triangles(mesh: Mesh) -> int:
	if not mesh.has_meta("corners"):
		mesh.set_meta("corners", (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	return mesh.get_meta("corners")


static func _shines(c: Color, how := 1.0) -> Color:
	return Color(c.r, c.g, c.b, how)


# --- On the water -----------------------------------------------------------------------------------------------------


## A little fishing boat, its bow towards +x: round-bellied, with one big patched sail and a small one before it.
static func _sail(m: MeshKit) -> void:
	var red := Color("b5493a")
	var cream := Color("f3e6c8")
	m.surf(14, 10, func(u: float, v: float) -> Vector3:
		var x := lerpf(-4.2, 4.8, u)
		var half := 1.35 * pow(maxf(sin(PI * clampf(u * 0.88 + 0.10, 0.0, 1.0)), 0.0), 0.6)
		var a := v * PI
		return Vector3(x, 1.25 + 0.55 * pow(absf(u - 0.45) * 2.0, 2.2) - 1.75 * pow(sin(a), 0.7), cos(a) * half),
		func(_u: float, v: float, _p: Vector3) -> Color: return cream if absf(v - 0.5) > 0.37 else red, false, false)
	m.surf(8, 2, func(u: float, v: float) -> Vector3:
		var half := 1.25 * pow(maxf(sin(PI * clampf(u * 0.88 + 0.10, 0.0, 1.0)), 0.0), 0.6)
		return Vector3(lerpf(-4.1, 4.5, u), 1.05 + 0.5 * pow(absf(u - 0.45) * 2.0, 2.2), (v * 2.0 - 1.0) * half), Color("9a6a48"), false, false)
	m.box(Vector3(-2.2, 1.7, 0), Vector3(1.9, 1.3, 1.5), cream)
	m.box(Vector3(-2.2, 2.45, 0), Vector3(2.3, 0.28, 1.9), Color("4f7f86"))
	m.stick(Vector3(0.6, 0.6, 0), Vector3(0.5, 11.6, 0), 0.17, Color("7a553c"), 7)
	m.stick(Vector3(0.6, 2.3, 0.1), Vector3(-5.2, 2.9, 0.5), 0.13, Color("7a553c"), 6)
	m.surf(10, 12, func(u: float, v: float) -> Vector3:
		var foot := Vector3(0.35, 2.6, 0.12).lerp(Vector3(-5.1, 3.2, 0.5), u)
		var top := Vector3(0.35, 11.2, 0.05)
		return foot.lerp(top, v) + Vector3(-0.8 * u * sin(v * PI), 0, 1.15 * sin(u * PI * 0.9 + 0.1) * sin(PI * minf(v * 0.8 + 0.18, 1.0))),
		func(u: float, v: float, _p: Vector3) -> Color:
			if u > 0.30 and u < 0.62 and v > 0.24 and v < 0.42:
				return Color("d9893f")
			return Color("f6ecd2") if int(v * 5.99) % 2 == 0 else Color("e2a08a"), false, false)
	m.surf(6, 8, func(u: float, v: float) -> Vector3:
		return Vector3(1.0, 2.4, 0.1).lerp(Vector3(4.6, 2.2, 0.1), u).lerp(Vector3(0.7, 9.4, 0.05), v) + Vector3(0, 0, 0.7 * sin(u * PI) * sin(PI * v)),
		Color("f6ecd2"), false, false)
	m.surf(4, 2, func(u: float, v: float) -> Vector3: return Vector3(0.45 - 1.7 * u, 11.7 - 0.15 * u + 0.8 * (v - 0.5) * (1.0 - 0.7 * u), 0.22 * sin(u * 4.0)), red, false, false)


## The back of a whale, bent round a circle of BEND metres so that turning it rolls it through the water: brow first,
## then a small fin, then the flukes. At no turn the brow is on top. Forward is +z.
const BEND := 12.0

static func _whale(m: MeshKit) -> void:
	var dark := Color("3f5472")
	var along := func(turn: float, out: float, side: float) -> Vector3: return Vector3(side, (BEND + out) * cos(turn), -(BEND + out) * sin(turn))
	m.surf(12, 22, func(u: float, v: float) -> Vector3:
		var turn := lerpf(-0.10, 1.75, v)
		var girth := 2.5 * pow(sin(PI * clampf(pow(v, 0.62) * 0.94 + 0.04, 0.0, 1.0)), 0.72)
		var a := u * TAU
		return along.call(turn, sin(a) * girth * 0.72 - 0.9, cos(a) * girth),
		func(u: float, v: float, _p: Vector3) -> Color: return dark.lerp(Color("8aa0b4"), 0.55 * smoothstep(0.10, -0.6, sin(u * TAU))).lerp(Color("5a7290"), 0.35 * smoothstep(0.2, 0.0, v)), true)
	m.surf(8, 5, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		return along.call(0.98 + 0.05 * v + cos(a) * 0.10 * (1.0 - v * 0.8), 0.55 + 1.15 * v, sin(a) * 0.20 * (1.0 - v * 0.8)), dark.darkened(0.1), true)
	for s: float in [-1.0, 1.0]:
		m.ball(along.call(0.13, 0.72, s * 0.32), Vector3(0.20, 0.14, 0.34), Color("22304a"), 7, 5)
		m.surf(8, 8, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var chord := 0.95 * pow(1.0 - v, 0.55) + 0.05
			var base: Vector3 = along.call(1.76 + 0.10 * v * v + cos(a) * chord / BEND, -0.95 + sin(a) * 0.20 * (1.0 - v * 0.6), s * v * 3.6)
			return base, dark, true)


## Fat enough to be seen, nose towards +z.
static func _fish(m: MeshKit) -> void:
	var back := Color("e98a4e")
	m.surf(8, 8, func(u: float, v: float) -> Vector3:
		var r := 0.19 * pow(sin(PI * clampf(pow(v, 0.75) * 0.93 + 0.03, 0.0, 1.0)), 0.8)
		return Vector3(cos(u * TAU) * r * 0.72, sin(u * TAU) * r * 1.15, lerpf(0.5, -0.42, v)),
		func(u: float, _v: float, _p: Vector3) -> Color: return back.lerp(Color("fff0d8"), smoothstep(0.25, -0.35, sin(u * TAU))), true)
	for s: float in [-1.0, 1.0]:
		m.surf(3, 2, func(u: float, v: float) -> Vector3: return Vector3(0.02 * (u - 0.5), s * (0.03 + 0.24 * v + 0.05 * u), -0.38 - 0.30 * v - 0.10 * (1.0 - u)), Color("c9502f"), false, false)
		m.ball(Vector3(s * 0.085, 0.05, 0.33), 0.034, Color("1c1a26"), 6, 4)
	m.surf(3, 2, func(u: float, v: float) -> Vector3: return Vector3(0, 0.17 + 0.15 * v * (1.0 - u * 0.4), 0.10 - 0.32 * u - 0.10 * v), Color("c9502f"), false, false)


## Green glass, with a rolled sheet and its red ribbon showing through the side. It lies along y, neck up.
static func _bottle(m: MeshKit) -> void:
	var green := Color("3f9a78")
	var rings := [[0.0, 0.0], [0.17, 0.0], [0.215, 0.04], [0.225, 0.14], [0.225, 0.30], [0.225, 0.46], [0.22, 0.58], [0.17, 0.70], [0.095, 0.78], [0.075, 0.88], [0.075, 0.96], [0.105, 0.97], [0.105, 1.03], [0.07, 1.04]]
	m.surf(14, rings.size() - 1, func(u: float, v: float) -> Vector3:
		var ring: Array = rings[roundi(v * (rings.size() - 1))]
		return Vector3(cos(u * TAU) * ring[0], ring[1], sin(u * TAU) * ring[0]),
		func(u: float, v: float, p: Vector3) -> Color:
			if p.y > 0.12 and p.y < 0.60 and absf(sin(u * TAU)) > 0.30:  # The roll inside.
				return Color("c43f3a") if absf(p.y - 0.30) < 0.02 else Color("f2e6bc")
			return green.lightened(0.18) if v > 0.8 else green, true)
	m.tube([Vector3(0, 1.0, 0), Vector3(0, 1.14, 0)], [0.072, 0.085], Color("c08a58"), 9, 1)


## A paper light on a little wooden saucer. Its reflection lies in front of it on the water, towards +z.
static func _lantern(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.05, 0), Vector3(0.52, 0.17, 0.52), Color(0.36, 0.22, 0.16, 0.0), 8, 3)
	m.surf(8, 4, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.34, 0.40, sin(v * PI * 0.9))
		return Vector3(cos(u * TAU) * r, 0.18 + 0.86 * v, sin(u * TAU) * r),
		func(u: float, v: float, _p: Vector3) -> Color:
			if v < 0.05 or v > 0.95 or int(roundf(u * 8.0)) % 4 == 0:
				return Color(0.93, 0.42, 0.16, 0.9)
			return _shines(Color(1.0, 0.90, 0.58).lerp(Color(1.0, 0.66, 0.26), absf(v - 0.40) * 1.5)), true)
	m.surf(8, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * lerpf(0.42, 0.22, v), 1.04 + 0.05 * v, sin(u * TAU) * lerpf(0.42, 0.22, v)), Color(0.45, 0.20, 0.13, 0.35), true, false)
	for i in 6:
		var z := 0.10 + i * 0.165
		var wide := 0.44 * (1.0 - 0.105 * i)
		var thick := 0.052 - 0.004 * i
		var c := Color(1.0, 0.72, 0.30).lerp(Color(0.86, 0.38, 0.18), i / 5.0)
		var k := m.points.size()
		for q: Vector2 in [Vector2(-1, 0), Vector2(-0.8, 1), Vector2(0.8, 1), Vector2(1, 0), Vector2(0.8, -1), Vector2(-0.8, -1)]:
			m.points.append(Vector3(q.x * wide, 0.05, z + q.y * thick))
			m.normals.append(Vector3.UP)
			m.colors.append(_shines(c))
			m.extras.append(Vector2(0.2 + i * 0.16, 1.0))
		m.indices.append_array([k, k + 1, k + 5, k + 1, k + 2, k + 5, k + 2, k + 4, k + 5, k + 2, k + 3, k + 4])


## A jellyfish just under the surface, lit from inside, seen from above. Instances tint it.
static func _bell(m: MeshKit) -> void:
	var rings := [[0.02, 0.44, 1.0], [0.42, 0.36, 0.86], [0.86, 0.09, 0.54], [1.04, -0.01, 1.0], [1.20, -0.10, 0.40]]
	m.surf(11, rings.size() - 1, func(u: float, v: float) -> Vector3:
		var ring: Array = rings[roundi(v * (rings.size() - 1))]
		var r: float = ring[0] * (1.0 + (0.08 * sin(u * TAU * 6.0) if v > 0.7 else 0.0))
		return Vector3(cos(u * TAU) * r, ring[1], sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color:
			var b: float = rings[roundi(v * (rings.size() - 1))][2]
			return Color(b, b, b, 1.0), true)


# --- In the air -------------------------------------------------------------------------------------------------------


static func _drop(m: MeshKit) -> void:
	m.ball(Vector3.ZERO, 1.0, func(_u: float, v: float, _p: Vector3) -> Color: return Color(0.97, 1.0, 1.0, 0.7).lerp(Color(0.52, 0.76, 0.92, 0.4), smoothstep(0.25, 0.85, v)), 7, 4)


## Four points, for the sun on the water.
static func _glint(m: MeshKit) -> void:
	var k := m.points.size()
	m.points.append(Vector3.ZERO)
	for i in 8:
		var a := i * TAU / 8.0
		m.points.append(Vector3(cos(a) * (1.35 if i % 4 == 0 else 1.0), sin(a), 0) * (1.0 if i % 2 == 0 else 0.30))
	for i in 9:
		m.normals.append(Vector3.BACK)
		m.colors.append(Color(1, 1, 1, 1))
		m.extras.append(Vector2.ZERO)
	for i in 8:
		m.indices.append_array([k, k + 1 + (i + 1) % 8, k + 1 + i])


## A shooting star, flying towards -y: a round head and a long tail that tapers to nothing.
static func _star(m: MeshKit) -> void:
	m.surf(7, 9, func(u: float, v: float) -> Vector3:
		var r: float = [0.05, 0.75, 1.0, 0.95, 0.66, 0.48, 0.35, 0.23, 0.12, 0.0][roundi(v * 9)]
		var y: float = [-1.0, -0.65, 0.0, 0.5, 1.6, 3.2, 5.2, 7.6, 10.0, 12.5][roundi(v * 9)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return _shines(Color(1.0, 0.99, 0.90).lerp(Color(1.0, 0.84, 0.48), smoothstep(0.25, 0.5, v)).lerp(Color(0.52, 0.50, 0.72), smoothstep(0.5, 1.0, v))), true)


## A dark little beetle with a lamp at the end of it.
static func _firefly(m: MeshKit) -> void:
	m.ball(Vector3(0, 0, 0.62), Vector3(0.30, 0.27, 0.46), Color(0.20, 0.13, 0.12, 0.0), 5, 3)
	m.ball(Vector3(0, -0.05, -0.30), Vector3(0.78, 0.72, 0.84), func(_u: float, v: float, _p: Vector3) -> Color: return _shines(Color(1.0, 1.0, 0.74).lerp(Color(1.0, 0.88, 0.26), smoothstep(0.3, 0.9, v))), 6, 4)
	for s: float in [-1.0, 1.0]:
		m.surf(2, 1, func(u: float, v: float) -> Vector3: return Vector3(s * (0.15 + 0.75 * u), 0.28 + 0.38 * u, 0.55 - 0.50 * v * (0.4 + u)), Color(0.72, 0.74, 0.70, 0.3), false, false)


static func _petal(m: MeshKit) -> void:
	m.glow = -2.6  # As bright on its shaded side.
	m.surf(4, 4, func(u: float, v: float) -> Vector3:
		var w := pow(sin(PI * clampf(v * 0.86 + 0.07, 0.0, 1.0)), 0.7)
		return Vector3((u - 0.5) * w, 0.34 * pow(absf(u - 0.5) * 2.0, 2.0) * w + 0.22 * v * v, v * 1.35 - 0.6),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("f08aa0").lerp(Color("fff6ee"), smoothstep(0.0, 0.55, v)), false, false)


static func _outline(a: float) -> float:
	return 1.0 + 0.15 * sin(a * 3.0 + 0.6) + 0.10 * sin(a * 5.0 + 2.0) + 0.05 * sin(a * 8.0)


## The outline of a cloud, lying flat. It is only ever seen as a shadow.
static func _cloud(m: MeshKit) -> void:
	m.surf(40, 1, func(u: float, v: float) -> Vector3:
		var r := _outline(u * TAU) * maxf(v, 0.001)
		return Vector3(cos(u * TAU) * r * 13.0, 0, sin(u * TAU) * r * 7.5), Color.WHITE, true, false)


## Round, for a bubble. The corners' places in it are kept in UV.
static func _disc() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2.ZERO])
	var tris := PackedInt32Array()
	var many := 44
	for i in many:
		var at := Vector2.from_angle(i * TAU / many)
		p.append(Vector3(at.x, at.y, 0))
		uv.append(at)
		tris.append_array([0, 1 + (i + 1) % many, 1 + i])
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = tris
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


## A sheet one metre wide, in strips so that it can be rolled up.
static func _letter() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var p := PackedVector3Array()
	var uv := PackedVector2Array()
	var tris := PackedInt32Array()
	var many := 72
	for i in many + 1:
		var x := float(i) / many
		for y: float in [0.0, 1.0]:
			p.append(Vector3(x - 0.5, (0.5 - y) * 0.75, 0))
			uv.append(Vector2(x, y))
		if i < many:
			tris.append_array([i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 1, i * 2 + 2, i * 2 + 3])
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = tris
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out


# --- The fire ---------------------------------------------------------------------------------------------------------


## Over the flames the fire ring has by itself, a little wider so that they hide them, and six more that lick up round the
## pot when it burns high. CUSTOM0 is where each stands.
static func _flames() -> ArrayMesh:
	var m := MeshKit.new(5)
	var uv := PackedVector2Array()
	var feet := PackedFloat32Array()
	for i in 15:
		var more := i >= 9
		var a := i * TAU / 9.0 if not more else (i - 9) * TAU / 6.0 + 0.3
		var r := 0.27 if more else (0.14 if i % 2 else 0.07)
		var high := 0.44 + 0.09 * (i % 3) if more else (0.33 if i % 2 else 0.38)
		var fat := 0.108 if more else 0.092
		var x := cos(a) * r
		var z := sin(a) * r
		m.surf(6, 5, func(u: float, v: float) -> Vector3:
			var w := fat * sin(PI * pow(v, 0.62)) * (1.0 - 0.25 * v) + 0.002
			return Vector3(x + cos(u * TAU) * w, 0.045 + high * v, z + sin(u * TAU) * w), Color.WHITE, true)
		while uv.size() < m.points.size():
			uv.append(Vector2(clampf((m.points[uv.size()].y - 0.045) / high, 0.0, 1.0), fposmod(i * 0.618, 1.0)))
			feet.append_array([x, z])
			m.extras[uv.size() - 1] = Vector2(0, float(more))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m.points
	arrays[Mesh.ARRAY_NORMAL] = m.normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = m.extras
	arrays[Mesh.ARRAY_CUSTOM0] = feet
	arrays[Mesh.ARRAY_INDEX] = m.indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


## A twig, or a log when it is fatter. Along z.
static func _stick(m: MeshKit) -> void:
	m.tube([Vector3(0, 0, -0.5), Vector3(0.03, 0.02, 0), Vector3(-0.02, 0.0, 0.5)], [0.11, 0.10, 0.085], func(_u: float, v: float, _p: Vector3) -> Color:
		return Color("e8c79a") if v < 0.02 or v > 0.98 else Color("86603f"), 7, 4)
	m.tube([Vector3(0.05, 0.03, 0.1), Vector3(0.20, 0.10, 0.26)], [0.06, 0.045], Color("93694a"), 6, 1)


static func _ember(m: MeshKit) -> void:
	m.ball(Vector3.ZERO, 1.0, func(_u: float, v: float, _p: Vector3) -> Color: return _shines(Color(1.0, 0.95, 0.62).lerp(Color(1.0, 0.52, 0.14), smoothstep(0.2, 0.8, v))), 6, 3)
