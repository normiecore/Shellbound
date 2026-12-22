class_name FoodModels
extends RefCounted
## Bowls of food, one shape for them all with its own colours, and one larger thing on top that says what it is.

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
		"roast_taro":
			for p: Vector3 in [Vector3(-0.05, 0.14, 0.03), Vector3(0.06, 0.14, 0.04), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.062, 0.05, 0.055), food, 9, 6, 0.08)
				m.ball(p + Vector3(0, 0.035, 0.01), Vector3(0.036, 0.018, 0.032), bits, 7, 4)
		"berry_cakes":
			for p: Vector3 in [Vector3(-0.06, 0.145, 0.035), Vector3(0.065, 0.145, 0.03), Vector3(0, 0.15, -0.06)]:
				m.ball(p, Vector3(0.066, 0.036, 0.062), food, 10, 6)
				m.ball(p + Vector3(0, 0.04, 0), 0.022, bits, 7, 5)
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
