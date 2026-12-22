class_name CreatureModels
extends RefCounted
## The small animals. Each function returns a node with named parts that the scene can move.


static func crablet(look: Look) -> Node3D:
	var n := Node3D.new()
	var m := MeshKit.new(3)
	m.ball(Vector3(0, 0.12, 0), Vector3(0.15, 0.09, 0.12), Color("f1dcc0"), 10, 7)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.05, 0.17, 0.08), Vector3(s * 0.06, 0.29, 0.10), 0.014, Color("f1dcc0"), 5)
		m.ball(Vector3(s * 0.06, 0.31, 0.10), 0.035, Color("2b2430"), 7, 5)
		for i in 3:
			m.tube([Vector3(s * 0.12, 0.11, -0.06 + i * 0.05), Vector3(s * 0.24, 0.16, -0.09 + i * 0.08), Vector3(s * 0.28, 0.0, -0.10 + i * 0.10)],
					[0.02, 0.016, 0.006], Color("e6c3a0"), 4, 4)
	look.put(m, n)
	for s: float in [-1.0, 1.0]:
		var claw := MeshKit.new(4)
		claw.tube([Vector3.ZERO, Vector3(s * 0.06, 0.02, 0.08)], [0.02, 0.02], Color("e6c3a0"), 5, 1)
		claw.ball(Vector3(s * 0.07, 0.03, 0.13), Vector3(0.05, 0.04, 0.07), Color("f7e8d2"), 7, 5)
		var part := look.put(claw, n, Vector3(s * 0.12, 0.12, 0.07))
		part.name = "claw_l" if s < 0 else "claw_r"
	Contact.under(n, Vector2(0.24, 0.20), 0.6)
	return n


## Nipper: a small blue crab who wears a chipped teacup for a hat. Bigger and brighter than the crablets, so nobody
## mixes them up, and blue so nobody takes him for the giant crab either.
static func nipper(look: Look) -> Node3D:
	var n := Node3D.new()
	var blue := Color("3f8fb5")
	var pale := Color("f3e6cf")
	var m := MeshKit.new(3)
	m.ball(Vector3(0, 0.25, 0), Vector3(0.32, 0.19, 0.25), func(_u: float, _v: float, p: Vector3) -> Color:
		return blue.lerp(pale, smoothstep(0.20, 0.12, p.y)), 20, 13)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			m.tube([Vector3(s * 0.25, 0.22, -0.13 + i * 0.10), Vector3(s * 0.39, 0.25, -0.17 + i * 0.15), Vector3(s * 0.44, 0.02, -0.18 + i * 0.17)],
					[0.062, 0.056, 0.036], blue.darkened(0.12), 7, 8)
	m.glow = -2.62  # Keeps the face out of deep shade, as on people.
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.105, 0.36, 0.17), Vector3(s * 0.125, 0.52, 0.21), 0.032, blue, 8)
		m.ball(Vector3(s * 0.125, 0.58, 0.215), 0.092, Color("fdf8ec"), 14, 10)
		m.ball(Vector3(s * 0.118, 0.583, 0.272), Vector3(0.050, 0.060, 0.045), Color("2b2430"), 12, 9)
		m.ball(Vector3(s * 0.118 - 0.018, 0.607, 0.310), 0.014, Color(1.3, 1.3, 1.25), 6, 5)
		m.ball(Vector3(s * 0.17, 0.235, 0.205), Vector3(0.045, 0.028, 0.02), Color("ea8c74"), 8, 5)
	m.tube([Vector3(-0.06, 0.245, 0.245), Vector3(0, 0.222, 0.256), Vector3(0.06, 0.245, 0.245)], [0.011, 0.014, 0.011], Color("25465e"), 6, 7)
	m.glow = 0.0
	look.put(m, n).name = "body"
	# The cup, upside down and a little crooked, with a handle and a chip out of its rim.
	var cup := MeshKit.new(5)
	cup.surf(28, 10, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var chip := 0.05 * smoothstep(0.90, 1.0, cos(a - 0.9)) * smoothstep(0.8, 1.0, v)
		var r := lerpf(0.0, 0.10, v / 0.25) if v < 0.25 else lerpf(0.10, 0.185, pow((v - 0.25) / 0.75, 0.6))
		return Vector3(cos(a) * r, 0.20 - (0.0 if v < 0.25 else (v - 0.25) / 0.75 * 0.20) + chip, sin(a) * r),
		func(_u: float, v: float, _p: Vector3) -> Color: return Color("4f93a3") if v > 0.55 and v < 0.78 else Color("fbf3e2"), true)
	cup.tube([Vector3(-0.15, 0.15, 0), Vector3(-0.27, 0.15, 0), Vector3(-0.27, 0.05, 0), Vector3(-0.17, 0.04, 0)], [0.02, 0.022, 0.022, 0.02], Color("fbf3e2"), 7, 12)
	var hat := look.put(cup, n, Vector3(0.0, 0.40, -0.03))
	hat.name = "hat"
	hat.rotation = Vector3(-0.16, 0.3, 0.14)
	for s: float in [-1.0, 1.0]:
		var claw := MeshKit.new(4)
		claw.tube([Vector3.ZERO, Vector3(s * 0.12, 0.03, 0.10)], [0.045, 0.045], blue.darkened(0.08), 7, 3)
		claw.ball(Vector3(s * 0.15, 0.06, 0.20), Vector3(0.095, 0.075, 0.13), pale, 13, 9)
		claw.blade(Vector3(s * 0.12, 0.10, 0.28), Vector3(s * -0.02, 0.05, 0.13), 0.06, pale, Color("e8a58c"), 0.0, 0.0)
		look.put(claw, n, Vector3(s * 0.24, 0.24, 0.13)).name = "claw_l" if s < 0 else "claw_r"
	Contact.under(n, Vector2(0.5, 0.42), 0.62).name = "ground"
	return n


static func frog(look: Look) -> Node3D:
	var n := Node3D.new()
	var green := Color("6fbf4a")
	var m := MeshKit.new(5)
	m.ball(Vector3(0, 0.12, 0), Vector3(0.14, 0.11, 0.17), func(_u: float, _v: float, p: Vector3) -> Color:
		return green.lerp(Color("f4efcf"), smoothstep(0.10, 0.04, p.y)), 12, 8)
	m.ball(Vector3(0, 0.17, 0.12), Vector3(0.13, 0.08, 0.10), green, 10, 7)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.08, 0.24, 0.14), 0.045, green.lightened(0.1), 8, 6)
		m.ball(Vector3(s * 0.10, 0.245, 0.16), 0.03, Color("2b2430"), 7, 5)
		m.tube([Vector3(s * 0.10, 0.08, -0.10), Vector3(s * 0.24, 0.13, -0.02), Vector3(s * 0.20, 0.01, 0.08)], [0.05, 0.035, 0.02], green.darkened(0.1), 6, 5)
		m.tube([Vector3(s * 0.09, 0.09, 0.10), Vector3(s * 0.14, 0.01, 0.20)], [0.025, 0.015], green, 5, 2)
	look.put(m, n)
	var throat := MeshKit.new(6)
	throat.ball(Vector3.ZERO, Vector3(0.085, 0.06, 0.06), Color("f7f1c9"), 9, 6)
	look.put(throat, n, Vector3(0, 0.11, 0.19)).name = "throat"
	return n


static func moth(look: Look) -> Node3D:
	var n := Node3D.new()
	var m := MeshKit.new(7)
	m.ball(Vector3.ZERO, Vector3(0.03, 0.03, 0.10), Color("c9a98a"), 7, 5)
	look.put(m, n, Vector3.ZERO, false)
	for s: float in [-1.0, 1.0]:
		var wing := MeshKit.new(8)
		wing.surf(5, 4, func(u: float, v: float) -> Vector3:
			return Vector3(s * u * 0.20, 0, (v - 0.5) * 0.16 * (1.0 - u * 0.5) + 0.05 * u), func(u: float, v: float, _p: Vector3) -> Color:
				return Color("a88468").lerp(Color("f0c9b0"), smoothstep(0.35, 0.15, absf(v - 0.5)) * smoothstep(0.2, 0.8, u)), false, false)
		var part := look.put(wing, n, Vector3(s * 0.02, 0, 0), false)
		part.name = "wing_l" if s < 0 else "wing_r"
	return n


static func whale(look: Look) -> MeshInstance3D:
	var m := MeshKit.new(7)
	var top := Color("4c6480")
	var belly := Color("e4e2d8")
	var girth := func(v: float) -> float: return 3.6 * pow(sin(PI * pow(clampf(v, 0, 1), 0.62)), 0.75) + 0.12
	m.surf(22, 34, func(u: float, v: float) -> Vector3:
		var r: float = girth.call(v)
		var a := u * TAU
		return Vector3(cos(a) * r, sin(a) * r * (0.92 if sin(a) > 0 else 1.05) - 0.6 * smoothstep(0.3, 0.0, v), lerpf(15.0, -15.0, v)),
		func(u: float, v: float, _p: Vector3) -> Color:
			var groove := (0.5 + 0.5 * sin(cos(u * TAU) * 40.0)) * smoothstep(0.55, 0.4, v)
			return top.lerp(belly.darkened(0.16 * groove), smoothstep(0.05, -0.25, sin(u * TAU)) * smoothstep(0.85, 0.6, v)), true)
	for s: float in [-1.0, 1.0]:
		m.surf(8, 14, func(u: float, v: float) -> Vector3:
			var c := Vector3(s * (2.6 + v * 8.0), -1.6 - v * 1.4 + 0.3 * sin(v * 3.0), 6.5 - v * v * 6.5)
			var w := 1.25 * pow(1.0 - v, 0.45) + 0.1 * sin(v * 24.0) * (1.0 - v)
			return c + Vector3(0, sin(u * TAU) * 0.28 * (1.0 - v * 0.7), cos(u * TAU) * w),
			func(u: float, v: float, _p: Vector3) -> Color: return belly.lerp(top, smoothstep(0.0, 0.5, sin(u * TAU)) * (1.0 - v * 0.4)), true)
		m.surf(8, 10, func(u: float, v: float) -> Vector3:
			var c := Vector3(s * v * 4.6, 0.1 * v, -14.6 - 1.9 * v * v - 0.3 * v)
			return c + Vector3(0, sin(u * TAU) * 0.16, cos(u * TAU) * (1.25 * pow(1.0 - v, 0.6) + 0.02)), top, true, true,
			func(_u: float, v: float) -> float: return 0.15 + v * 0.1)
		m.ball(Vector3(s * 3.05, -0.7, 8.6), 0.22, Color("17161e"), 8, 6)
	m.glow = 0.9
	for i in 34:
		var a := m.rng.randf_range(1.15, 1.85) * PI
		var v := m.rng.randf_range(0.12, 0.8)
		var r: float = girth.call(v)
		m.ball(Vector3(cos(a) * r, sin(a) * r * 1.05, lerpf(15.0, -15.0, v)), m.rng.randf_range(0.05, 0.13), Color("f4efd8"), 5, 4)
	var node := MeshInstance3D.new()
	node.mesh = m.mesh()
	node.material_override = look.whale_paint()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 12
	return node


static func gull(look: Look) -> Node3D:
	var n := Node3D.new()
	var white := Color("fbf7ee")
	var m := MeshKit.new(9)
	m.ball(Vector3.ZERO, Vector3(0.12, 0.12, 0.36), white, 6, 5)
	for s: float in [-1.0, 1.0]:
		m.surf(5, 2, func(u: float, v: float) -> Vector3:
			return Vector3(s * u * 1.5, 0.42 * sin(u * 2.5), (v - 0.5) * 0.55 * (1.0 - u * 0.85) - u * u * 0.12), white, false, false,
			func(u: float, _v: float) -> float: return u * 0.22)
	look.put(m, n, Vector3.ZERO, false)
	return n
