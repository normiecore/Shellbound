class_name PlantModels
extends RefCounted
## Every plant at each stage: 0 seedling, 1 young, 2 grown. Gifts (flowers, berries, roots) are a separate mesh so
## they can disappear when picked. Meshes are made once and shared.

static var _made := {}
static var _parts := {}


## A dry one has pale soil, and its leaves hang if it is small.
static func body(id: String, stage: int, dry := false) -> ArrayMesh:
	return _mesh(id, stage, false, dry)


static func gift(id: String) -> ArrayMesh:
	return _mesh(id, 2, true)


## A newly planted seedling in two parts: its soil, and the rest.
static func pieces(id: String) -> Array:
	if not _parts.has(id):
		var kit := MeshKit.new(hash(id) % 1000)
		_draw_body(kit, MeshKit.new(1), id, 0, true)
		_parts[id] = kit.split().map(func(p: Dictionary) -> Mesh: return p.mesh)
	return _parts[id]


## How high to float a label or a sparkle over it.
static func height(id: String, stage: int) -> float:
	return 0.35 if stage == 0 else {"lilly_pilly": 2.0, "moonflower": 1.15, "taro": 0.9}.get(id, 0.45) * (0.65 if stage == 1 else 1.0)


static func _mesh(id: String, stage: int, gifts: bool, dry := false) -> ArrayMesh:
	var key := "%s %d %s %s" % [id, stage, gifts, dry]
	if not _made.has(key):
		var green := MeshKit.new(hash(id) % 1000 + stage)
		var fruit := MeshKit.new(hash(id) % 1000 + 7)
		_draw_body(green, fruit, id, stage, dry, not gifts)
		_made[key] = (fruit if gifts else green).mesh()
	return _made[key]


static func _draw_body(green: MeshKit, fruit: MeshKit, id: String, stage: int, dry: bool, soil := true) -> void:
	if soil:
		green.part(0, "soil")
		green.ball(Vector3(0, -0.02, 0), Vector3(0.40, 0.09, 0.38), Color("b48e68") if dry else Color("54382a"), 12, 5, 0.06)
	green.part(1, "leaves")
	if stage == 0:
		_seedling(green, id, dry)
		return
	var draw := Callable(PlantModels, "_" + id)
	if draw.is_valid():
		draw.call(green, fruit, 0.62 if stage == 1 else 1.0)
	else:
		_crate(green)


static func _seedling(g: MeshKit, id: String, dry: bool) -> void:
	var leaf: Color = {"pigface": Color("7fae6a"), "moonflower": Color("7fa58c"), "lilly_pilly": Color("a6604a")}.get(id, Color("7db35a"))
	if dry:
		leaf = leaf.lerp(Color("c9b06a"), 0.45)
		g.tube([Vector3.ZERO, Vector3(0.0, 0.17, 0), Vector3(0.07, 0.23, 0.02), Vector3(0.14, 0.19, 0.04)], [0.025, 0.022, 0.02, 0.018], leaf.darkened(0.1), 5, 8)
		for i in 4:
			var a := i * PI * 0.5 + 0.4
			g.blade(Vector3(0.12 - 0.03 * (i / 2), 0.20, 0.03), Vector3(cos(a) * 0.55, -0.75, sin(a) * 0.55) * 0.2, 0.07, leaf, leaf.lightened(0.2), 0.1, 0.03)
		return
	g.stick(Vector3.ZERO, Vector3(0.02, 0.22, 0), 0.025, Color("8fae62"), 5)
	for i in 4:
		var a := i * PI * 0.5 + 0.4
		g.blade(Vector3(0.02, 0.13 + 0.05 * (i / 2), 0), Vector3(cos(a), 0.6, sin(a)) * 0.24, 0.075, leaf, leaf.lightened(0.25), 0.1, 0.03)


static func _pigface(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(34 * k):
		var a := i * 2.4
		var r := 0.07 * sqrt(i) * k
		g.tube([Vector3(cos(a) * r, 0.02, sin(a) * r), Vector3(cos(a) * (r + 0.05), 0.13 * k, sin(a) * (r + 0.05)), Vector3(cos(a) * (r + 0.06), 0.22 * k, sin(a) * (r + 0.06))],
				[0.035, 0.04, 0.008], g.vary(Color("7fae6a")).lerp(Color("d98a6a"), 0.25 * float(i % 4 == 0)), 5, 3)
	for i in 8:
		var a := i * 2.4 + 0.3
		var r := 0.12 * sqrt(i)
		f.daisy(Vector3(cos(a) * r, 0.25, sin(a) * r), 0.15, Color("e8559a"), Color("fbe59a"), 10)


static func _sea_spinach(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(26 * k):
		var a := i * 2.4
		var r := 0.055 * sqrt(i) * k
		var c := g.vary(Color("4f9a5a"))
		g.blade(Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(cos(a) * 0.55, 0.9, sin(a) * 0.55) * 0.42 * k, 0.095 * k, c, Color("a9d77f"), 0.15, 0.03)
	for i in 7:
		var a := i * 2.4
		var r := 0.13 * sqrt(i)
		f.blade(Vector3(cos(a) * r, 0.26, sin(a) * r), Vector3(cos(a) * 0.5, 0.9, sin(a) * 0.5) * 0.26, 0.10, Color("9fd86a"), Color("e8f7a8"), 0.1, 0.03)


static func _taro(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in int(9 * k):
		var a := i * 2.4
		var tip := Vector3(cos(a) * (0.10 + 0.021 * i), 0.44 + 0.055 * i, sin(a) * (0.10 + 0.021 * i)) * k
		g.tube([Vector3.ZERO, tip * Vector3(0.5, 0.8, 0.5), tip], [0.025, 0.02, 0.015], Color("8f7a5a"), 5, 3)
		var out := Vector3(cos(a), -0.25, sin(a))
		var across := Vector3(-sin(a), 0, cos(a))
		var c := g.vary(Color("4c9468"))
		g.surf(6, 5, func(u: float, v: float) -> Vector3:
			var w := 0.17 * k * sin(PI * pow(clampf(v * 0.93 + 0.05, 0, 1), 0.65))
			return tip + out * (v - 0.28) * 0.36 * k + across * (u - 0.5) * 2.0 * w + Vector3(0, -absf(u - 0.5) * 0.10 + 0.05 * sin(v * PI), 0),
			func(u: float, v: float, _p: Vector3) -> Color: return c.lerp(Color("b7dd9a"), 0.7 * smoothstep(0.10, 0.02, absf(u - 0.5)) + 0.2 * v),
			false, false, func(_u: float, v: float) -> float: return 0.015 + v * 0.03)
	for i in 3:
		var a := i * 2.1 + 0.5
		f.ball(Vector3(cos(a) * 0.27, 0.07, sin(a) * 0.25), Vector3(0.11, 0.12, 0.10), Color("b98a68"), 8, 6, 0.08)


static func _moonflower(g: MeshKit, f: MeshKit, k: float) -> void:
	for i in 3:
		var a := i * TAU / 3.0
		g.stick(Vector3(cos(a) * 0.24, 0, sin(a) * 0.24), Vector3(cos(a) * 0.05, 1.05 * k, sin(a) * 0.05), 0.022, Color("a98a66"), 5)
	var vine := func(t: float) -> Vector3:
		return Vector3(cos(t * 11.0) * (0.25 - 0.17 * t), t * 1.02 * k, sin(t * 11.0) * (0.25 - 0.17 * t))
	g.tube(range(9).map(func(i: int) -> Vector3: return vine.call(i / 8.0)), [0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.018, 0.015, 0.01], Color("5f8a62"), 5, 30)
	for i in int(26 * k):
		var t := i / (26.0 * k)
		var at: Vector3 = vine.call(t)
		g.blade(at, Vector3(at.x, 0.05, at.z).normalized() * 0.18 + Vector3(0, 0.05, 0), 0.085, g.vary(Color("4f8566")), Color("9cc79a"), 0.0, 0.03)
	f.glow = -0.55
	for i in 6:
		var at: Vector3 = vine.call(0.28 + i * 0.13)
		var out := Vector3(at.x, 0.12, at.z).normalized()
		var side := out.cross(Vector3.UP).normalized()
		f.surf(12, 3, func(u: float, v: float) -> Vector3:
			var r := 0.13 * v * (1.0 + 0.10 * cos(u * TAU * 5.0))
			return at + out * (0.05 + 0.10 * v * v) + (side * cos(u * TAU) + side.cross(out) * sin(u * TAU)) * r,
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("f4f1df").lerp(Color("ffffff"), v), true, false)
	f.glow = 0.0


static func _lilly_pilly(g: MeshKit, f: MeshKit, k: float) -> void:
	g.tube([Vector3.ZERO, Vector3(0.05, 0.55, 0) * k, Vector3(0, 1.1, 0.03) * k], [0.10 * k, 0.07 * k, 0.05 * k], Color("8a6650"), 6, 5)
	g.sway = 0.025
	for i in 12:
		var a := i * 2.4
		var r := (0.06 + 0.019 * i) * k
		var c := g.vary(Color("4f8a58"), 0.05).lerp(Color("c9705a"), 0.55 * float(i % 4 == 1))
		g.ball(Vector3(cos(a) * r, (1.80 - 0.062 * i + 0.10 * sin(i * 1.7)) * k, sin(a) * r), Vector3(0.24, 0.23, 0.23) * k, c, 8, 6, 0.1)
	f.sway = 0.025
	for i in 16:
		var a := i * 2.4
		var at := Vector3(cos(a) * 0.44, 1.30 + 0.24 * sin(i * 1.3), sin(a) * 0.43)
		for j in 3:
			f.ball(at + Vector3(0.05 * cos(j * 2.1), -0.05 * j, 0.05 * sin(j * 2.1)), 0.052, Color("e2589a").lerp(Color("f4a6c6"), 0.3 * j), 6, 4)


static func _crate(g: MeshKit) -> void:
	g.box(Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7), Color("a98a66"))
	g.box(Vector3(0, 0.62, 0), Vector3(0.8, 0.06, 0.8), Color("c9b48a"))
