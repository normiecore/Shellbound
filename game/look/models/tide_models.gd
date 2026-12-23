class_name TideModels
extends RefCounted
## What a tide can bring: things lying on a beach, things out at sea, and two visitors. The rules are in core/tides.gd.

const FINDS := ["bottle", "shell_hat", "sea_glass", "crate", "sandcastle", "boot", "kite", "footprints", "hatchlings", "starfish", "half_shell", "board", "umbrella", "picnic", "fleet", "jar", "wool", "clock", "drawing"]
const OTHERS := ["dolphin", "fish", "boat", "wing", "bell", "star", "bow", "butterfly", "prints"]  ## Four are only for the page in the satchel, and prints are what a visitor leaves.

static var _made := {}


## About how wide one is, for pictures.
static func width(id: String) -> float:
	return {"bottle": 0.75, "shell_hat": 0.95, "sea_glass": 0.7, "crate": 1.15, "sandcastle": 1.15, "boot": 0.85, "kite": 1.25, "footprints": 1.2, "hatchlings": 0.55, "starfish": 1.15, "half_shell": 0.8, "board": 1.2, "umbrella": 1.0, "picnic": 1.2, "fleet": 1.15, "jar": 0.6, "wool": 1.1, "clock": 0.75, "drawing": 1.4,
		"dolphin": 2.5, "fish": 0.80, "boat": 0.85, "bell": 0.85, "star": 1.0, "bow": 1.1, "butterfly": 0.34}.get(id, 1.0)


static func find(id: String) -> ArrayMesh:
	return _keep("find:" + id, 60 + FINDS.find(id), func(m: MeshKit) -> void: _find(m, id))


static func other(id: String) -> ArrayMesh:
	return _keep("other:" + id, 80 + OTHERS.find(id), func(m: MeshKit) -> void:
		if id in ["bell", "star", "bow", "butterfly", "prints"]:
			_sign(m, id)
		else:
			_other(m, id))


static func _keep(key: String, seed_value: int, draw: Callable) -> ArrayMesh:
	if not _made.has(key):
		var m := MeshKit.new(seed_value)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


static func make_all(look: Look) -> void:
	for id: String in FINDS:
		find(id)
	for id: String in OTHERS:
		other(id)
	pelican(look).queue_free()


static func _mound(m: MeshKit, at: Vector3, size: Vector3) -> void:
	m.ball(at, size, Color("e9d3a2"), 14, 6, 0.04)


static func _find(m: MeshKit, id: String) -> void:
	var wood := Color("a98a66")
	match id:
		"bottle":  # Half in the sand, neck up, with a rolled letter showing through the shoulder.
			_mound(m, Vector3(0, -0.01, 0), Vector3(0.30, 0.055, 0.24))
			m.xf = Transform3D(Basis(Vector3.BACK, -0.95), Vector3(-0.11, 0.05, 0))
			m.surf(16, 9, func(u: float, v: float) -> Vector3:
				var r: float = [0.0, 0.085, 0.095, 0.095, 0.095, 0.085, 0.045, 0.034, 0.042, 0.038][roundi(v * 9)]
				var y: float = [0.0, 0.0, 0.04, 0.14, 0.22, 0.27, 0.33, 0.42, 0.43, 0.46][roundi(v * 9)]
				return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
					return Color("8fd0bd") if v > 0.55 else Color("5fae9c"), true)
			m.tube([Vector3(0, 0.45, 0), Vector3(0, 0.51, 0)], [0.036, 0.040], Color("b98a5c"), 9, 1)
			m.tube([Vector3(0.0, 0.06, 0.078), Vector3(0.0, 0.27, 0.072)], [0.036, 0.036], Color("fbf1d8"), 9, 2)
			m.tube([Vector3(0.0, 0.155, 0.080), Vector3(0.0, 0.185, 0.080)], [0.041, 0.041], Color("d9694a"), 9, 1)
			m.xf = Transform3D.IDENTITY
		"half_shell":
			_mound(m, Vector3(0, -0.015, 0), Vector3(0.40, 0.05, 0.30))
			SharedModels._half(m, 0.0)
		"shell_hat":
			_mound(m, Vector3(0, -0.015, 0), Vector3(0.44, 0.05, 0.40))
			m.xf = Transform3D(Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, 0.12), Vector3(0, 0.05, 0))
			ClothesModels._hat(m, "shell_hat")
			m.xf = Transform3D.IDENTITY
		"sea_glass":
			_mound(m, Vector3(0, -0.02, 0), Vector3(0.27, 0.045, 0.22))
			for i in 6:
				var a := i * 2.4
				var far := 0.05 + 0.024 * i
				m.xf = Transform3D(Basis(Vector3(cos(a), 0.3, sin(a)).normalized(), 0.5), Vector3(cos(a) * far, 0.055 - 0.004 * i, sin(a) * far * 0.8))
				m.ball(Vector3.ZERO, Vector3(0.060 - 0.004 * i, 0.026, 0.044), [Color("5fc4b4"), Color("7fb8e0"), Color("f0f4e4"), Color("8fd07f"), Color("e8a24a"), Color("5fc4b4")][i], 7, 5, 0.08)
			m.xf = Transform3D.IDENTITY
		"crate":
			_mound(m, Vector3(0.02, -0.02, 0), Vector3(0.50, 0.06, 0.42))
			m.xf = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.10), Vector3(0, 0.02, 0))
			m.box(Vector3(0, 0.19, 0), Vector3(0.50, 0.30, 0.36), wood.darkened(0.35), Vector3.ZERO, 0.0)
			for side: float in [-1.0, 1.0]:
				for i in 3:
					m.box(Vector3(0, 0.08 + i * 0.115, side * 0.195), Vector3(0.58, 0.095, 0.030), m.vary(wood, 0.10), Vector3.ZERO, 0.008)
					m.box(Vector3(side * 0.275, 0.08 + i * 0.115, 0), Vector3(0.030, 0.095, 0.38), m.vary(wood, 0.10), Vector3.ZERO, 0.008)
				for x: float in [-0.245, 0.245]:
					m.box(Vector3(x, 0.195, side * 0.220), Vector3(0.065, 0.36, 0.025), wood.darkened(0.12), Vector3.ZERO, 0.004)
			for i in 11:  # Straw over the top.
				var a := i * 2.4
				m.stick(Vector3(cos(a) * 0.19, 0.345, sin(a) * 0.11), Vector3(cos(a + 1.9) * 0.27, 0.42 + 0.02 * (i % 3), sin(a + 1.9) * 0.17), 0.012, Color("ecd48a"), 5)
			m.ball(Vector3(0.05, 0.36, 0.02), Vector3(0.22, 0.05, 0.13), Color("e2c679"), 11, 5, 0.12)
			m.ball(Vector3(-0.08, 0.43, 0.0), Vector3(0.075, 0.070, 0.075), Color("d9694a"), 12, 7)
			m.ball(Vector3(-0.08, 0.485, 0.0), Vector3(0.060, 0.020, 0.060), Color("f3ead6"), 10, 4)
			m.xf = Transform3D.IDENTITY
		"sandcastle":
			var sand := Color("e6cb93")
			_mound(m, Vector3(0, -0.01, 0), Vector3(0.52, 0.07, 0.48))
			m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.32, 0)], [0.23, 0.185], sand, 14, 3)
			m.ball(Vector3(0, 0.32, 0), Vector3(0.185, 0.02, 0.185), sand.lightened(0.10), 14, 4)
			for i in 6:
				var a := i * TAU / 6.0
				m.box(Vector3(cos(a) * 0.150, 0.355, sin(a) * 0.150), Vector3(0.075, 0.07, 0.055), sand, Vector3(0, -a, 0), 0.008)
			for i in 4:
				var a := i * TAU / 4.0 + 0.6
				var p := Vector3(cos(a) * 0.33, 0, sin(a) * 0.33)
				m.tube([p + Vector3(0, 0.0, 0), p + Vector3(0, 0.20, 0), p + Vector3(0, 0.32, 0)], [0.098, 0.080, 0.004], sand.darkened(0.03 * (i % 2)), 11, 6)
				m.ball(p + Vector3(0, 0.325, 0), 0.022, [Color("f2b8a0"), Color("fbf3e2"), Color("d98a6e"), Color("8fc4c0")][i], 7, 5)
			m.ball(Vector3(0.02, 0.09, 0.222), Vector3(0.055, 0.082, 0.020), sand.darkened(0.42), 10, 6)
			m.stick(Vector3(0, 0.32, 0), Vector3(0, 0.62, 0), 0.010, wood, 6)
			m.surf(4, 3, func(u: float, v: float) -> Vector3: return Vector3(0.01 + 0.17 * u, 0.61 - 0.055 * u - v * 0.11 * (1.0 - u), 0.018 * sin(u * 5.0)), Color("d9553c"), false, false)
		"boot":  # Laces and all, with a plant doing well in it.
			var hide := Color("7a5a48")
			_mound(m, Vector3(0.05, -0.01, 0), Vector3(0.34, 0.05, 0.24))
			m.tube([Vector3(-0.05, 0.08, 0), Vector3(-0.055, 0.22, 0), Vector3(-0.07, 0.35, 0)], [0.108, 0.105, 0.120], hide, 13, 5)
			m.ball(Vector3(0.085, 0.085, 0), Vector3(0.175, 0.090, 0.108), hide, 14, 8)
			m.ball(Vector3(0.055, 0.022, 0), Vector3(0.215, 0.028, 0.118), Color("4a3a34"), 14, 4)
			m.tube([Vector3(-0.07, 0.345, 0), Vector3(-0.072, 0.375, 0)], [0.130, 0.126], Color("9a7660"), 13, 1)
			for i in 3:
				m.stick(Vector3(0.055 - i * 0.012, 0.16 + i * 0.065, -0.055), Vector3(0.055 - i * 0.012, 0.175 + i * 0.065, 0.055), 0.011, Color("f2e6cc"), 5)
			m.ball(Vector3(-0.072, 0.365, 0), Vector3(0.105, 0.025, 0.105), Color("5a4436"), 10, 4)
			for i in 6:
				var a := i * 2.4
				m.blade(Vector3(-0.072, 0.37, 0), Vector3(cos(a) * 0.14, 0.17 + 0.02 * (i % 3), sin(a) * 0.14), 0.060, Color("5f9a50"), Color("b3d56a"), 0.35, 0.04)
			m.daisy(Vector3(-0.06, 0.58, 0.02), 0.075, Color("fbf3e2"), Color("f3c94e"), 8)
			m.stick(Vector3(-0.072, 0.37, 0), Vector3(-0.06, 0.575, 0.02), 0.010, Color("5f9a50"), 5)
		"kite":
			var red := Color("d9443c")
			m.xf = Transform3D(Basis(Vector3.RIGHT, -0.95) * Basis(Vector3.BACK, 0.35), Vector3(0, 0.15, -0.05))
			for q: Array in [[Vector3(0, 0.46, 0), Vector3(0.30, 0.08, 0), red], [Vector3(0, 0.46, 0), Vector3(-0.30, 0.08, 0), Color("f3b23c")],
					[Vector3(0, -0.46, 0), Vector3(0.30, 0.08, 0), Color("f3b23c")], [Vector3(0, -0.46, 0), Vector3(-0.30, 0.08, 0), red]]:
				m.surf(5, 5, func(u: float, v: float) -> Vector3:
					var tip: Vector3 = q[0]
					var side: Vector3 = q[1]
					var p := Vector3(0, 0.08, 0).lerp(tip, v).lerp(side, u * (1.0 - v))
					return p + Vector3(0, 0, 0.05 * sin(u * PI) * (1.0 - v)), q[2], false, false)
			m.stick(Vector3(0, -0.47, 0.012), Vector3(0, 0.47, 0.012), 0.011, wood, 6)
			m.stick(Vector3(-0.31, 0.08, 0.012), Vector3(0.31, 0.08, 0.012), 0.011, wood, 6)
			m.xf = Transform3D.IDENTITY
			m.tube([Vector3(0.16, 0.04, 0.33), Vector3(0.30, 0.03, 0.42), Vector3(0.46, 0.03, 0.34), Vector3(0.52, 0.03, 0.18)], [0.010, 0.010, 0.010, 0.010], Color("fbf3e2"), 5, 14)
			for i in 3:
				var p := Vector3([0.25, 0.41, 0.51][i], 0.05, [0.40, 0.385, 0.24][i])
				for s: float in [-1.0, 1.0]:
					m.ball(p + Vector3(s * 0.036, 0, 0.012 * s), Vector3(0.036, 0.020, 0.026), [red, Color("4f8fb8"), Color("f3b23c")][i], 7, 5)
		"footprints":  # Two rows of dots each, going round and round.
			var dent := Color("c8a873")
			for i in 34:
				var a := i / 34.0 * TAU
				for r: float in [0.36, 0.44]:
					m.ball(Vector3(cos(a + r) * r, 0.006, sin(a + r) * r), Vector3(0.022, 0.007, 0.015), dent, 6, 3)
			for i in 11:
				for s: float in [0.0, 0.08]:
					m.ball(Vector3(0.40 + s, 0.006, 0.05 + i * 0.075), Vector3(0.018, 0.007, 0.020), dent, 6, 3)
			m.ball(Vector3(0, 0.02, 0), Vector3(0.085, 0.045, 0.075), Color("f2b8a0"), 11, 6)
			m.ball(Vector3(0.02, 0.055, -0.01), Vector3(0.048, 0.030, 0.042), Color("d98a6e"), 9, 5)
		"hatchlings":  # One. The beach gets a whole row of them.
			var green := Color("5c7a5a")
			m.ball(Vector3(0, 0.055, 0), Vector3(0.105, 0.060, 0.125), func(u: float, v: float, _p: Vector3) -> Color:
				return green.lightened(0.16) if (int(u * 10.0) + int(v * 7.0)) % 2 else green, 14, 9)
			m.ball(Vector3(0, 0.035, 0), Vector3(0.115, 0.022, 0.135), Color("e2d2a0"), 13, 5)
			m.ball(Vector3(0, 0.070, 0.150), Vector3(0.044, 0.040, 0.050), Color("7f9a70"), 10, 7)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.028, 0.085, 0.175), 0.012, Color("2b2430"), 6, 5)
				m.xf = Transform3D(Basis(Vector3.UP, s * 0.7), Vector3(s * 0.12, 0.030, 0.070))
				m.ball(Vector3.ZERO, Vector3(0.075, 0.014, 0.034), Color("7f9a70"), 9, 4)
				m.xf = Transform3D(Basis(Vector3.UP, -s * 0.6), Vector3(s * 0.085, 0.026, -0.105))
				m.ball(Vector3.ZERO, Vector3(0.040, 0.012, 0.026), Color("7f9a70"), 8, 4)
				m.xf = Transform3D.IDENTITY
		"starfish":
			for i in 5:
				var size := 0.085 + 0.026 * i
				var at := Vector3([-0.46, -0.27, -0.03, 0.24, 0.50][i] * 0.92, 0.012, 0.05 * sin(i * 1.7))
				var color: Color = [Color("f3c94e"), Color("f0a24c"), Color("e87a4a"), Color("d9554c"), Color("a8487c")][i]
				for k in 5:
					var a := k * TAU / 5.0 + i * 0.5
					var out := Vector3(cos(a), 0, sin(a))
					m.tube([at + Vector3(0, 0.018, 0), at + out * size * 0.55 + Vector3(0, 0.016, 0), at + out * size + Vector3(0, 0.006, 0)], [size * 0.30, size * 0.24, size * 0.08], color, 7, 4)
				m.ball(at + Vector3(0, 0.022, 0), Vector3(size * 0.34, size * 0.22, size * 0.34), color.lightened(0.15), 8, 5)

		"board":  # Broken at one end, with a teacup painted on it.
			_mound(m, Vector3(-0.30, -0.01, 0), Vector3(0.26, 0.08, 0.26))
			m.xf = Transform3D(Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, 0.75), Vector3(0.02, 0.13, 0))
			m.box(Vector3.ZERO, Vector3(1.0, 0.045, 0.30), Color("2f6f86"), Vector3.ZERO, 0.012)
			for z: float in [-0.125, 0.125]:
				m.box(Vector3(0, 0.026, z), Vector3(0.94, 0.012, 0.022), Color("f3c94e"), Vector3.ZERO, 0.0)
			m.ball(Vector3(0.28, 0.026, 0.01), Vector3(0.085, 0.014, 0.075), Color("fbf3e2"), 12, 4)
			m.tube([Vector3(0.355, 0.028, -0.03), Vector3(0.415, 0.028, 0.0), Vector3(0.355, 0.028, 0.045)], [0.011, 0.011, 0.011], Color("fbf3e2"), 6, 8)
			for i in 5:  # Too worn to read from here.
				m.box(Vector3(0.10 - i * 0.095, 0.026, 0.0), Vector3(0.055, 0.012, 0.11 - 0.02 * (i % 2)), Color("fbf3e2"), Vector3.ZERO, 0.0)
			m.xf = Transform3D.IDENTITY
		"umbrella":
			_mound(m, Vector3(0, -0.02, 0), Vector3(0.26, 0.06, 0.26))
			m.xf = Transform3D(Basis(Vector3.BACK, 0.16), Vector3(0, 0.03, 0))
			for i in 8:
				var from := i * TAU / 8.0
				m.surf(4, 5, func(u: float, v: float) -> Vector3:
					var a := from + u * TAU / 8.0
					var r := 0.44 * sin(v * PI * 0.5) * (1.0 - 0.05 * sin(u * PI))
					return Vector3(cos(a) * r, 0.25 * (1.0 - cos(v * PI * 0.5)), sin(a) * r), Color("d9553c") if i % 2 else Color("fbf3e2"), false, false)
			m.ball(Vector3(0, 0.125, 0), Vector3(0.300, 0.008, 0.300), Color("7fc4d4"), 18, 4)
			m.stick(Vector3(0, 0, 0), Vector3(0, 0.62, 0), 0.013, wood, 7)
			m.tube([Vector3(0, 0.61, 0), Vector3(0, 0.70, 0), Vector3(0.05, 0.74, 0), Vector3(0.10, 0.69, 0)], [0.021, 0.021, 0.021, 0.018], Color("7a4e36"), 8, 8)
			m.ball(Vector3(0.14, 0.150, 0.08), Vector3(0.050, 0.034, 0.042), Color("e8845c"), 9, 6)
			for s: float in [-1.0, 1.0]:
				m.stick(Vector3(0.155 + 0.018 * s, 0.17, 0.11), Vector3(0.155 + 0.022 * s, 0.205, 0.12), 0.006, Color("e8845c"), 5)
				m.ball(Vector3(0.155 + 0.022 * s, 0.211, 0.12), 0.012, Color("22242e"), 6, 5)
			m.xf = Transform3D.IDENTITY
		"picnic":
			var check := Color("d9553c")
			for x in 6:
				for z in 5:
					m.box(Vector3(-0.40 + x * 0.16, 0.016, -0.32 + z * 0.16), Vector3(0.16, 0.020, 0.16), check if (x + z) % 2 else Color("fbf3e2"), Vector3.ZERO, 0.0)
			for p: Array in [[Vector3(-0.22, 0.03, 0.06), Color("5fa6a0")], [Vector3(0.10, 0.03, 0.17), Color("f3c94e")]]:
				m.ball(p[0] + Vector3(0, 0.004, 0), Vector3(0.088, 0.008, 0.088), Color("fbf3e2"), 14, 4)
				m.tube([p[0], p[0] + Vector3(0, 0.095, 0)], [0.038, 0.060], p[1], 13, 3)
				m.ball(p[0] + Vector3(0, 0.090, 0), Vector3(0.054, 0.008, 0.054), Color("a8683c"), 12, 4)
				m.tube([p[0] + Vector3(0.050, 0.075, 0), p[0] + Vector3(0.095, 0.055, 0), p[0] + Vector3(0.044, 0.025, 0)], [0.010, 0.010, 0.010], p[1], 6, 7)
			m.ball(Vector3(-0.05, 0.034, -0.15), Vector3(0.125, 0.010, 0.125), Color("bfe0dc"), 16, 4)
			for i in 3:
				m.box(Vector3(-0.05, 0.062 + i * 0.030, -0.15), Vector3(0.13, 0.030, 0.085), [Color("e9c07f"), Color("d9554c"), Color("e9c07f")][i], Vector3(0, 0.4, 0), 0.004)
			m.ball(Vector3(-0.05, 0.143, -0.15), Vector3(0.068, 0.016, 0.048), Color("fff7ea"), 10, 5)
			m.ball(Vector3(-0.05, 0.165, -0.15), 0.020, Color("d9443c"), 8, 6)
			m.box(Vector3(0.29, 0.030, -0.15), Vector3(0.16, 0.006, 0.11), Color("fffaf0"), Vector3(0, -0.3, 0), 0.0)
			m.ball(Vector3(0.33, 0.045, -0.17), Vector3(0.034, 0.024, 0.030), Color("9a9a9c"), 8, 5)
		"fleet":
			for i in 5:
				var at := Vector3(-0.44 + i * 0.22, 0.0, 0.07 * (i % 2) - 0.03)
				m.xf = Transform3D(Basis(Vector3.UP, 0.12 * sin(i * 2.0)), at)
				m.surf(12, 5, func(u: float, v: float) -> Vector3:
					var r := sin(v * PI * 0.5)
					return Vector3(cos(u * TAU) * r * 0.062, 0.062 * (1.0 - cos(v * PI * 0.5)) + 0.004, sin(u * TAU) * r * 0.090), Color("a8764a").darkened(0.05 * (i % 2)), true, false)
				m.ball(Vector3(0, 0.046, 0), Vector3(0.050, 0.010, 0.074), Color("ecd9ae"), 10, 4)
				m.stick(Vector3(0, 0.045, 0), Vector3(0, 0.235, 0), 0.006, Color("7a5a3c"), 5)
				var leaf: Color = [Color("5f9a50"), Color("e8a24a"), Color("8fc05a"), Color("d9694a"), Color("5f9a50")][i]
				m.surf(4, 5, func(u: float, v: float) -> Vector3:
					var w := sin(v * PI) * 0.062
					return Vector3((u - 0.5) * 2.0 * w, 0.075 + 0.15 * v, 0.022 * sin(v * PI)), leaf, false, false)
			m.xf = Transform3D.IDENTITY
		"jar":
			_mound(m, Vector3(0, -0.01, 0), Vector3(0.24, 0.05, 0.22))
			m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.05, 0), Vector3(0, 0.20, 0), Vector3(0, 0.24, 0), Vector3(0, 0.27, 0)], [0.085, 0.100, 0.100, 0.080, 0.084], Color("a9d8cf"), 16, 8)
			m.tube([Vector3(0, 0.268, 0), Vector3(0, 0.285, 0)], [0.088, 0.088], Color("d9b45a"), 16, 1)
			m.glow = 1.0
			m.ball(Vector3(0, 0.292, 0), Vector3(0.070, 0.010, 0.070), Color("ffd98a"), 12, 4)
			m.ball(Vector3(0, 0.335, 0), Vector3(0.016, 0.040, 0.016), Color("ffc46a"), 8, 7)
			m.glow = 0.0
			m.ball(Vector3(0.15, 0.02, 0.09), Vector3(0.035, 0.022, 0.028), Color("f2b8a0"), 8, 5)
			m.ball(Vector3(-0.13, 0.02, 0.12), Vector3(0.028, 0.018, 0.024), Color("fbf3e2"), 8, 5)
		"wool":
			var red := Color("d9443c")
			m.ball(Vector3(-0.26, 0.105, 0), 0.112, red.darkened(0.12), 14, 9)
			for i in 9:
				var tilt := Basis(Vector3(cos(i * 1.3), 0.4, sin(i * 1.3)).normalized(), i * 0.9)
				var ring := []
				for k in 13:
					var a := k * TAU / 12.0
					ring.append(Vector3(-0.26, 0.105, 0) + tilt * Vector3(cos(a) * 0.112, 0.0, sin(a) * 0.112))
				m.tube(ring, [0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011], red, 5, 24)
			m.tube([Vector3(-0.17, 0.05, 0.04), Vector3(-0.05, 0.014, 0.13), Vector3(0.10, 0.012, 0.02), Vector3(0.24, 0.012, 0.13), Vector3(0.38, 0.012, 0.02), Vector3(0.52, 0.012, 0.08)], [0.011, 0.011, 0.011, 0.011, 0.011, 0.011], red, 5, 40)
		"clock":
			_mound(m, Vector3(0, -0.01, -0.01), Vector3(0.32, 0.07, 0.22))
			m.xf = Transform3D(Basis(Vector3.BACK, 0.18) * Basis(Vector3.RIGHT, PI * 0.5 - 0.30), Vector3(0, 0.22, 0))
			m.tube([Vector3(0, -0.045, 0), Vector3(0, 0.030, 0)], [0.215, 0.215], Color("4fa39a"), 24, 2)
			m.ball(Vector3(0, 0.030, 0), Vector3(0.215, 0.012, 0.215), Color("4fa39a"), 24, 4)
			m.ball(Vector3(0, 0.036, 0), Vector3(0.180, 0.014, 0.180), Color("fbf3e2"), 24, 4)
			for i in 12:
				var a := i * TAU / 12.0
				m.ball(Vector3(sin(a) * 0.145, 0.050, -cos(a) * 0.145), Vector3(0.012, 0.005, 0.012), Color("3a2c30"), 6, 4)
			for hand: Array in [[(4.0 + 10.0 / 60.0) / 12.0 * TAU, 0.080, 0.012], [10.0 / 60.0 * TAU, 0.125, 0.008]]:  # Ten past four.
				m.stick(Vector3(0, 0.056, 0), Vector3(sin(hand[0]) * hand[1], 0.056, -cos(hand[0]) * hand[1]), hand[2], Color("3a2c30"), 6)
			m.ball(Vector3(0, 0.060, 0), 0.016, Color("d9553c"), 8, 5)
			m.xf = Transform3D.IDENTITY
		"drawing":  # Done with a stick, and the stick left behind.
			var dent := Color("b8946a")
			var line := func(points: Array) -> void:
				var widths := []
				for p in points.size():
					widths.append(0.017)
				m.tube(points.map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0.004, p.y)), widths, dent, 5, points.size() * 5)
			line.call([Vector2(-0.38, 0.12), Vector2(-0.30, -0.06), Vector2(0.0, -0.14), Vector2(0.30, -0.06), Vector2(0.38, 0.12), Vector2(0.20, 0.24), Vector2(0.0, 0.27), Vector2(-0.20, 0.24), Vector2(-0.38, 0.12)])
			for s: float in [-1.0, 1.0]:
				line.call([Vector2(s * 0.09, 0.20), Vector2(s * 0.10, 0.10)])
				m.ball(Vector3(s * 0.10, 0.006, 0.08), Vector3(0.032, 0.012, 0.032), dent.darkened(0.15), 9, 4)
				line.call([Vector2(s * 0.36, 0.16), Vector2(s * 0.50, 0.24), Vector2(s * 0.44, 0.36), Vector2(s * 0.33, 0.33)])
				for i in 2:
					line.call([Vector2(s * (0.33 - i * 0.12), 0.20 + i * 0.05), Vector2(s * (0.36 - i * 0.12), 0.32 + i * 0.05), Vector2(s * (0.31 - i * 0.12), 0.40 + i * 0.04)])
			line.call([Vector2(-0.13, -0.12), Vector2(-0.13, -0.29), Vector2(0.0, -0.40), Vector2(0.13, -0.29), Vector2(0.13, -0.12)])
			line.call([Vector2(0.07, -0.35), Vector2(0.08, -0.45), Vector2(0.14, -0.49), Vector2(0.10, -0.55), Vector2(0.17, -0.59)])
			m.stick(Vector3(0.42, 0.02, -0.40), Vector3(0.60, 0.035, -0.12), 0.013, wood, 6)


static func _other(m: MeshKit, id: String) -> void:
	match id:
		"dolphin":  # Nose to +z, bent as it leaps. Its middle is at the origin.
			var back := Color("5d7f9c")
			var bend := func(z: float) -> float: return -0.20 * z * z
			m.surf(14, 16, func(u: float, v: float) -> Vector3:
				var z := lerpf(-1.25, 1.10, v)
				var r := 0.30 * pow(sin(PI * clampf(v * 0.93 + 0.05, 0.0, 1.0)), 0.85)
				return Vector3(cos(u * TAU) * r * 0.86, bend.call(z) + sin(u * TAU) * r, z), func(u: float, _v: float, _p: Vector3) -> Color:
					return Color("e6ebe6") if sin(u * TAU) < -0.45 else back, true)
			m.tube([Vector3(0, bend.call(0.98) - 0.04, 0.98), Vector3(0, bend.call(1.25) - 0.03, 1.30)], [0.105, 0.050], back.lightened(0.08), 9, 3)
			m.blade(Vector3(0, 0.22, -0.05), Vector3(0, 0.34, -0.26), 0.24, back, back.darkened(0.1), 0.2, 0.0)
			for s: float in [-1.0, 1.0]:
				m.xf = Transform3D(Basis(Vector3.UP, s * 0.75) * Basis(Vector3.BACK, -s * 0.5), Vector3(s * 0.30, -0.19, 0.42))
				m.ball(Vector3.ZERO, Vector3(0.22, 0.026, 0.085), back, 9, 4)
				m.xf = Transform3D(Basis(Vector3.UP, s * 0.55), Vector3(s * 0.20, bend.call(-1.25), -1.34))
				m.ball(Vector3.ZERO, Vector3(0.25, 0.026, 0.105), back, 9, 4)
				m.xf = Transform3D.IDENTITY
				m.ball(Vector3(s * 0.205, -0.07, 0.80), 0.030, Color("22242e"), 7, 5)
		"fish":  # Nose to +z, wings out.
			m.ball(Vector3.ZERO, Vector3(0.060, 0.075, 0.24), func(_u: float, _v: float, p: Vector3) -> Color: return Color("3f78b8") if p.y > 0.0 else Color("eef4f4"), 11, 9)
			m.blade(Vector3(0, 0.0, -0.20), Vector3(0, 0.13, -0.17), 0.07, Color("3f78b8"), Color("9fc8e8"), 0.1, 0.0)
			m.blade(Vector3(0, 0.0, -0.20), Vector3(0, -0.10, -0.14), 0.06, Color("3f78b8"), Color("9fc8e8"), 0.1, 0.0)
			for s: float in [-1.0, 1.0]:
				m.surf(5, 3, func(u: float, v: float) -> Vector3:
					return Vector3(s * (0.04 + 0.34 * u), 0.03 + 0.07 * u, 0.09 - 0.16 * u - v * 0.15 * (1.0 - 0.55 * u)), func(u: float, _v: float, _p: Vector3) -> Color:
						return Color("9fd0ec").lerp(Color("f4fbfb"), u), false, false)
				m.ball(Vector3(s * 0.048, 0.02, 0.165), 0.017, Color("20222c"), 6, 5)
		"boat":  # Folded from a page, with a stub of candle behind a paper shade.
			var paper := Color("fbf3e2")
			for s: float in [-1.0, 1.0]:
				m.surf(10, 4, func(u: float, v: float) -> Vector3:
					var x := (u - 0.5) * 2.0
					var out := (1.0 - x * x) * 0.17
					return Vector3(x * lerpf(0.26, 0.38, v), lerpf(-0.05, 0.11 + 0.08 * x * x, v), s * out * lerpf(0.45, 1.0, v)), paper, false, false)
			m.surf(8, 1, func(u: float, v: float) -> Vector3:
				var x := (u - 0.5) * 0.52
				return Vector3(x, 0.0, (v - 0.5) * 0.22 * (1.0 - 4.0 * x * x)), paper.darkened(0.10), false, false)
			m.glow = 1.0
			m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), Vector3(0, 0.25, 0)], [0.080, 0.105, 0.075], Color("ffc46a"), 12, 5)
			m.ball(Vector3(0, 0.25, 0), Vector3(0.074, 0.014, 0.074), Color("ffe3a0"), 10, 4)
			m.glow = 0.0
		"wing":  # One wing of a butterfly, out along +x from its middle.
			var gold := Color("f2953c")
			for w: Array in [[Vector3(0.055, 0, 0.035), Vector3(0.062, 0.006, 0.048), 0.5], [Vector3(0.042, 0, -0.045), Vector3(0.046, 0.006, 0.040), -0.4]]:
				m.xf = Transform3D(Basis(Vector3.UP, w[2]), w[0])
				m.ball(Vector3.ZERO, w[1] * Vector3(1.12, 1.0, 1.14), Color("3a2c30"), 10, 4)
				m.ball(Vector3(0, 0.001, 0), w[1] * Vector3(0.90, 1.35, 0.88), gold, 10, 4)
				m.ball(Vector3(0.02, 0.002, 0), w[1] * Vector3(0.26, 1.6, 0.30), Color("fbf3e2"), 7, 4)
			m.xf = Transform3D.IDENTITY
			m.ball(Vector3.ZERO, Vector3(0.012, 0.012, 0.062), Color("3a2c30"), 7, 5)


## The sights that have no model of their own, for their pictures.
static func _sign(m: MeshKit, id: String) -> void:
	match id:
		"bell":
			m.ball(Vector3(0, 0.44, 0), Vector3(0.24, 0.21, 0.24), func(_u: float, _v: float, p: Vector3) -> Color:
				return Color("bfeef8").lerp(Color("7fb8ec"), smoothstep(0.55, 0.30, p.y)), 16, 10)
			for i in 10:
				var a := i * TAU / 10.0
				m.ball(Vector3(cos(a) * 0.20, 0.335, sin(a) * 0.20), 0.052, Color("e8b4f0"), 8, 5)
			for i in 7:
				var a := i * 2.4
				var p := Vector3(cos(a), 0, sin(a)) * 0.10
				m.tube([p + Vector3(0, 0.34, 0), p * 1.5 + Vector3(0.03, 0.20, 0), p * 1.1 + Vector3(-0.03, 0.03, 0)], [0.022, 0.018, 0.006], Color("a9d8f4"), 6, 9)
		"star":
			for i in 5:
				var a := PI * 0.5 + i * TAU / 5.0
				m.tube([Vector3(0.16, 0.26, 0), Vector3(0.16 + cos(a) * 0.12, 0.26 + sin(a) * 0.12, 0), Vector3(0.16 + cos(a) * 0.22, 0.26 + sin(a) * 0.22, 0)], [0.095, 0.060, 0.012], Color("ffe08a"), 9, 5)
			for i in 3:
				m.tube([Vector3(0.02 - i * 0.02, 0.36 + (i - 1) * 0.085, -0.02), Vector3(-0.38 + 0.05 * absf(i - 1.0), 0.62 + (i - 1) * 0.085, -0.02)], [0.030, 0.004], Color("fff3cf"), 7, 3)
		"prints":  # A small crab went this way: two rows of dots, and the line its shell drew between them.
			var dent := Color("7d6047")
			for i in 9:
				var z := -0.36 + i * 0.09
				var x := 0.05 * sin(i * 0.7)
				m.ball(Vector3(x, 0.012, z), Vector3(0.012, 0.005, 0.036), dent.lightened(0.12), 6, 3)
				for s: float in [-1.0, 1.0]:
					for k in 2:
						m.ball(Vector3(x + s * (0.085 + 0.045 * k), 0.012, z + 0.03 * k + 0.02 * s), Vector3(0.018, 0.006, 0.024), dent, 6, 3)
		"bow":
			var bands := [Color("d9554c"), Color("f0a24c"), Color("f3dc6a"), Color("7fc47a"), Color("5fa6d9"), Color("8a6fc4")]
			for i in bands.size():
				var line := []
				for k in 9:
					var a := PI * k / 8.0
					line.append(Vector3(cos(a), sin(a), 0) * (0.47 - 0.050 * i) + Vector3(0, 0.10, 0))
				m.tube(line, [0.027, 0.027, 0.027, 0.027, 0.027, 0.027, 0.027, 0.027, 0.027], bands[i], 8, 26)
			for s: float in [-1.0, 1.0]:
				for i in 3:
					m.ball(Vector3(s * 0.34 + (i - 1) * 0.10, 0.10, 0.03), Vector3(0.095, 0.075 + 0.02 * (i % 2), 0.075), Color("fbf7ee"), 10, 7)
		"butterfly":
			for s: float in [-1.0, 1.0]:
				var side := Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.BACK, s * 0.30)
				for w: Array in [[Vector3(0.055, 0, -0.035), Vector3(0.062, 0.006, 0.048), 0.5], [Vector3(0.042, 0, 0.045), Vector3(0.046, 0.006, 0.040), -0.4]]:
					var at: Vector3 = w[0]
					m.xf = Transform3D(side * Basis(Vector3.UP, s * w[2]), Vector3(0, 0.12, 0) + side * Vector3(s * at.x, 0, at.z))
					m.ball(Vector3.ZERO, w[1] * Vector3(1.12, 1.0, 1.14), Color("3a2c30"), 12, 4)
					m.ball(Vector3(0, 0.003, 0), w[1] * Vector3(0.90, 1.35, 0.88), Color("f2953c"), 12, 4)
					m.ball(Vector3(s * 0.02, 0.006, 0), w[1] * Vector3(0.26, 1.6, 0.30), Color("fbf3e2"), 7, 4)
			m.xf = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0, 0.12, 0))
			m.ball(Vector3(0, 0.005, 0), Vector3(0.012, 0.014, 0.070), Color("3a2c30"), 8, 5)
			m.xf = Transform3D.IDENTITY


## White, large and unhurried. Its middle is where its feet are, and it faces +z.
static func pelican(look: Look) -> Node3D:
	var n := Node3D.new()
	var white := Color("fbf7ee")
	var dark := Color("37343c")
	var m := MeshKit.new(88)
	m.surf(16, 12, func(u: float, v: float) -> Vector3:
		var z := lerpf(-0.42, 0.30, v)
		var r := 0.235 * pow(sin(PI * clampf(v * 0.92 + 0.06, 0.0, 1.0)), 0.8)
		return Vector3(cos(u * TAU) * r * 0.92, 0.46 + 0.10 * v + sin(u * TAU) * r, z), white, true)
	m.tube([Vector3(0, 0.60, 0.20), Vector3(0, 0.80, 0.30), Vector3(0, 0.98, 0.20), Vector3(0, 1.10, 0.20)], [0.105, 0.070, 0.062, 0.070], white, 11, 14)
	for i in 3:
		m.blade(Vector3((i - 1) * 0.05, 0.47, -0.36), Vector3((i - 1) * 0.06, 0.0, -0.17), 0.075, white.darkened(0.08), white, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.085, 0.34, -0.02), Vector3(s * 0.090, 0.02, 0.0), 0.022, Color("e0a24c"), 7)
		for j in 3:
			m.stick(Vector3(s * 0.090, 0.016, 0.0), Vector3(s * 0.090 + (j - 1) * 0.055, 0.012, 0.115), 0.016, Color("e0a24c"), 5)
	look.put(m, n).name = "body"
	BirdModels._wings(look, n, Vector3(0.175, 0.62, 0.08), Vector3(0.10, 0.30, 0.62), func(v: float) -> Color: return white.darkened(0.05) if v < 0.84 else dark)
	for wing: String in ["wing_l", "wing_r"]:
		n.get_node(wing).rotation.x = 0.45
	var h := MeshKit.new(89)
	h.glow = -2.62
	h.ball(Vector3(0, 0.0, 0.02), Vector3(0.092, 0.092, 0.105), white, 13, 9)
	h.ball(Vector3(0, 0.075, -0.075), Vector3(0.022, 0.050, 0.055), Color("f0dca0"), 7, 5)
	h.surf(10, 12, func(u: float, v: float) -> Vector3:  # The pouch.
		var a := (u - 0.5) * PI
		var deep := 0.135 * sin(PI * pow(v, 0.7))
		return Vector3(sin(a) * 0.050 * (1.0 - 0.72 * v), -0.040 - cos(a) * deep - 0.05 * v, 0.09 + 0.46 * v), Color("f0a65c"), false, false)
	h.tube([Vector3(0, -0.015, 0.09), Vector3(0, -0.045, 0.34), Vector3(0, -0.085, 0.565)], [0.048, 0.034, 0.018], Color("f3c37c"), 9, 9)
	h.ball(Vector3(0, -0.100, 0.572), Vector3(0.018, 0.028, 0.018), Color("d9694a"), 7, 5)
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(s * 0.076, 0.022, 0.060), Vector3(0.020, 0.026, 0.026), Color("f3d078"), 8, 6)
		h.ball(Vector3(s * 0.089, 0.022, 0.066), Vector3(0.010, 0.015, 0.015), Color("20222c"), 7, 5)
	look.put(h, n, Vector3(0, 1.15, 0.22)).name = "head"
	Contact.under(n, Vector2(0.34, 0.42), 0.65).name = "ground"
	return n


## A bow of colours without any of the game's light on it, to be seen through. As tall as 1, both feet at y = 0.
static func rainbow() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands := [Color("d9554c"), Color("f0a24c"), Color("f3dc6a"), Color("7fc47a"), Color("5fa6d9"), Color("8a6fc4")]
	var row := bands.size() + 2
	for i in 49:
		var a := PI * i / 48.0
		for j in row:
			var r := 1.0 - 0.020 * j
			var c: Color = bands[clampi(j - 1, 0, bands.size() - 1)]
			c.a = (0.0 if j in [0, row - 1] else 0.62) * smoothstep(0.0, 0.35, sin(a))
			st.set_color(c)
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, 0))
	for i in 48:
		for j in row - 1:
			var k := i * row + j
			for t: int in [k, k + 1, k + row, k + 1, k + row + 1, k + row]:
				st.add_index(t)
	return st.commit()
