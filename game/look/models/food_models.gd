class_name FoodModels
extends RefCounted
## Bowls of food, one shape for them all with its own colours, and one larger thing on top that says what it is.

const FINDS := ["s_old_shell", "s_marks", "s_sock", "s_doorway", "k_spoon", "k_key", "k_button"]  ## Finds from the headland, the cove and the gull.

static var _made := {}


static func bowl(dish: String) -> ArrayMesh:
	if not _made.has(dish):
		var m := MeshKit.new(hash(dish) % 1000)
		_bowl(m, dish, Kitchen.about(dish))
		_made[dish] = m.mesh()
	return _made[dish]


static func _bowl(m: MeshKit, dish: String, about: Dictionary) -> void:
	var food := Color(about.color)
	var bits := Color(about.bits)
	m.surf(18, 8, func(u: float, v: float) -> Vector3:
		var r: float = [0.0, 0.075, 0.085, 0.13, 0.165, 0.18, 0.165, 0.155, 0.15][roundi(v * 8)]
		var y: float = [0.0, 0.0, 0.02, 0.045, 0.085, 0.13, 0.132, 0.115, 0.11][roundi(v * 8)]
		return Vector3(cos(u * TAU) * r, y, sin(u * TAU) * r), func(_u: float, v: float, _p: Vector3) -> Color:
			return Color("f3ead6") if v > 0.55 else Color("6fa0a8"), true)
	m.ball(Vector3(0, 0.108, 0), Vector3(0.155, 0.022, 0.155), food, 14, 5)
	match dish:
		"roast_taro", "rosemary_taro":
			for p: Vector3 in [Vector3(-0.05, 0.14, 0.03), Vector3(0.06, 0.14, 0.04), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.062, 0.05, 0.055), food, 9, 6, 0.08)
				m.ball(p + Vector3(0, 0.035, 0.01), Vector3(0.036, 0.018, 0.032), bits, 7, 4)
		"berry_cakes":
			for p: Vector3 in [Vector3(-0.06, 0.145, 0.035), Vector3(0.065, 0.145, 0.03), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.066, 0.036, 0.062), food, 10, 6)
				m.ball(p + Vector3(0, 0.04, 0), 0.022, bits, 7, 5)
		"toasted_coconut":
			for i in 7:
				var a := i * 2.4
				m.tube([Vector3(cos(a) * 0.09, 0.13, sin(a) * 0.09), Vector3(cos(a + 0.5) * 0.06, 0.155, sin(a + 0.5) * 0.06), Vector3(cos(a + 1.0) * 0.02, 0.14, sin(a + 1.0) * 0.02)], [0.010, 0.016, 0.008], food if i % 3 else bits, 5, 5)
		"pandanus_sweets":
			for i in 5:
				var a := i * TAU / 5.0
				m.ball(Vector3(cos(a) * 0.075, 0.145, sin(a) * 0.075), Vector3(0.036, 0.030, 0.036), food, 8, 6)
				m.ball(Vector3(cos(a) * 0.075, 0.176, sin(a) * 0.075), 0.011, bits, 6, 4)
		"coconut_lime_pudding":
			m.ball(Vector3(0, 0.145, 0), Vector3(0.095, 0.062, 0.095), food, 14, 8)
			for i in 5:
				var a := i * TAU / 5.0
				m.ball(Vector3(cos(a) * 0.045, 0.196, sin(a) * 0.045), 0.013, bits, 6, 4)
		"banana_coconut_cakes":
			for p: Vector3 in [Vector3(-0.06, 0.145, 0.035), Vector3(0.065, 0.145, 0.03), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.066, 0.036, 0.062), food, 10, 6)
				m.ball(p + Vector3(0, 0.030, 0), Vector3(0.042, 0.014, 0.040), bits, 8, 4)
		"baked_bananas":
			for p: Vector3 in [Vector3(0, 0.14, -0.045), Vector3(0, 0.145, 0.045)]:
				m.tube([p + Vector3(-0.10, 0.025, 0), p + Vector3(0, 0, 0.02), p + Vector3(0.10, 0.025, 0)], [0.018, 0.034, 0.018], food, 7, 7)
				m.ball(p + Vector3(0, 0.032, 0.02), Vector3(0.045, 0.012, 0.018), bits, 7, 4)
		_:
			for i in 6:
				var a := i * 2.4
				m.ball(Vector3(cos(a) * 0.09 * (0.4 + 0.12 * i), 0.128, sin(a) * 0.09 * (0.4 + 0.12 * i)), Vector3(0.028, 0.016, 0.028), bits, 7, 4)
	if "sea_spinach" in about.from:
		m.blade(Vector3(0.02, 0.12, 0), Vector3(0.05, 0.10, 0.02), 0.035, Color("5f9a50"), Color("b3d56a"), 0.2, 0.0)
		m.blade(Vector3(0.0, 0.12, 0.01), Vector3(-0.05, 0.08, 0.03), 0.032, Color("5f9a50"), Color("a3ca5f"), 0.2, 0.0)


# --- Keepsakes --------------------------------------------------------------------------------------------------------


## What the sea brings that is only for keeping.
static func keepsake(id: String) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		match id:
			"s_teapot":
				Thumbs.teapot(m)
			"s_steps":
				Thumbs.worn_tile(m)
			"s_hook":
				Thumbs.lamp_glass(m)
			"s_old_shell":
				m.surf(16, 7, func(u: float, v: float) -> Vector3:
					var r: float = [0.0, 0.095, 0.11, 0.145, 0.17, 0.19, 0.165, 0.15][roundi(v * 7)]
					return Vector3(cos(u * TAU) * r, [0.0, 0.0, 0.03, 0.14, 0.24, 0.27, 0.28, 0.22][roundi(v * 7)], sin(u * TAU) * r), Color("c4694a"), true)
				m.ball(Vector3(0, 0.225, 0), Vector3(0.15, 0.02, 0.15), Color("5a4436"), 12, 4)
				m.ball(Vector3(0, 0.12, 0.142), Vector3(0.040, 0.024, 0.012), Color("f0dfc0"), 9, 5)
				m.box(Vector3(0, 0.155, 0.152), Vector3(0.032, 0.030, 0.012), Color("f0dfc0"))
				for x: float in [-1.0, 1.0]:
					m.stick(Vector3(x * 0.03, 0.115, 0.146), Vector3(x * 0.062, 0.095, 0.138), 0.006, Color("f0dfc0"), 5)
			"s_marks":
				m.ball(Vector3(0, 0.13, 0), Vector3(0.10, 0.13, 0.055), Color("6e6a78"), 7, 5, 0.12)
				m.stick(Vector3(0, 0.20, 0), Vector3(0.05, 0.36, 0), 0.035, Color("8b8796"), 6)
			"s_sock":
				m.stick(Vector3(-0.11, 0.03, 0), Vector3(0.13, 0.34, 0), 0.011, Color("d9dde2"), 7)
				m.ball(Vector3(0, 0.10, 0.02), Vector3(0.10, 0.085, 0.08), Color("d9694a"), 12, 8)
				m.tube([Vector3(0.13, 0.33, 0), Vector3(0.18, 0.20, 0.03), Vector3(0.09, 0.12, 0.06)], [0.008, 0.008, 0.008], Color("d9694a"), 5, 10)
			"s_doorway":
				m.ball(Vector3(0, 0.23, 0), Vector3(0.125, 0.115, 0.125), Color("d9a94e"), 16, 10)
				m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.12, 0)], [0.055, 0.045], Color("b98a3c"), 12, 1)
				m.ball(Vector3(0, 0.02, 0), Vector3(0.12, 0.022, 0.12), Color("c99a44"), 14, 4)
			"k_spoon":
				m.stick(Vector3(-0.02, 0.02, 0), Vector3(0.02, 0.25, 0), 0.013, Color("d3d8de"), 7)
				m.ball(Vector3(0.028, 0.31, 0), Vector3(0.055, 0.075, 0.018), Color("e6eaee"), 11, 7)
			"k_key":
				m.stick(Vector3(0, 0.02, 0), Vector3(0, 0.24, 0), 0.016, Color("b98a3c"), 7)
				m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(cos(i * TAU / 12.0) * 0.06, 0.30 + sin(i * TAU / 12.0) * 0.06, 0)),
					range(13).map(func(_i: int) -> float: return 0.016), Color("d9a94e"), 6, 24)
				for y: float in [0.04, 0.09]:
					m.box(Vector3(0.04, y, 0), Vector3(0.07, 0.024, 0.022), Color("b98a3c"))
			"k_button":
				m.ball(Vector3(0, 0.16, 0), Vector3(0.155, 0.155, 0.035), Color("3f74b0"), 18, 8)
				m.ball(Vector3(0, 0.16, 0.018), Vector3(0.105, 0.105, 0.026), Color("5f97cf"), 16, 6)
				for a: float in [0.785, 2.356, 3.927, 5.498]:
					m.ball(Vector3(cos(a) * 0.036, 0.16 + sin(a) * 0.036, 0.042), Vector3(0.013, 0.013, 0.006), Color("1f3a5c"), 6, 4)
			"k_glass_float":
				m.ball(Vector3(0, 0.17, 0), 0.165, Color("5fb3a6"), 16, 11)
				for k in 3:
					var turn := Basis(Vector3.UP, k * PI / 3.0)
					m.tube(range(13).map(func(i: int) -> Vector3: return Vector3(0, 0.17, 0) + turn * Vector3(cos(i * TAU / 12.0), sin(i * TAU / 12.0), 0) * 0.17),
						range(13).map(func(_i: int) -> float: return 0.010), Color("e2cfa4"), 5, 24)
				m.ball(Vector3(0, 0.345, 0), Vector3(0.035, 0.025, 0.035), Color("e2cfa4"), 7, 5)
			"k_ice_bell":
				m.surf(16, 6, func(u: float, v: float) -> Vector3:
					var r: float = [0.03, 0.09, 0.115, 0.125, 0.14, 0.18, 0.165][roundi(v * 6)]
					return Vector3(cos(u * TAU) * r, [0.33, 0.31, 0.24, 0.16, 0.09, 0.04, 0.035][roundi(v * 6)], sin(u * TAU) * r), Color("d9a94e"), true)
				m.ball(Vector3(0, 0.035, 0), 0.045, Color("7f624c"), 8, 6)
				m.tube([Vector3(-0.045, 0.33, 0), Vector3(0, 0.40, 0), Vector3(0.045, 0.33, 0)], [0.014, 0.014, 0.014], Color("c9543f"), 5, 8)
			"k_blue_feather":
				m.surf(4, 12, func(u: float, v: float) -> Vector3:
					var w := 0.085 * sin(PI * pow(v, 0.7)) + 0.004
					return Vector3((u - 0.5) * 2.0 * w - 0.12 * v * v + 0.05, 0.05 + 0.34 * v, 0.05 * sin(v * 2.0) - 0.03 * absf(u - 0.5)),
					func(u: float, v: float, _p: Vector3) -> Color: return Color("f2ead8") if absf(u - 0.5) < 0.1 else Color("4f86b8").lerp(Color("22406a"), v), false, false)
				m.ball(Vector3(0.05, 0.03, 0), Vector3(0.09, 0.035, 0.07), Color("b8b2a6"), 9, 5)
			"k_old_mitten":
				m.ball(Vector3(0, 0.20, 0), Vector3(0.11, 0.14, 0.06), Color("7a5cae"), 12, 9)
				m.ball(Vector3(0.115, 0.17, 0.005), Vector3(0.045, 0.075, 0.045), Color("7a5cae"), 9, 7)
				m.tube([Vector3(0, 0.02, 0), Vector3(0, 0.10, 0)], [0.085, 0.088], Color("f2e4c6"), 12, 1)
				m.ball(Vector3(0, 0.22, 0.055), Vector3(0.032, 0.032, 0.014), Color("f6d36b"), 8, 5)
			_:
				m.ball(Vector3(0, 0.12, 0), 0.12, Color("d8cdb0"), 10, 7, 0.08)
		_made[id] = m.mesh()
	return _made[id]
