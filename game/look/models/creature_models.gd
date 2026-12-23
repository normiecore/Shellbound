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
		var part := look.put(claw, n, Vector3(s * 0.12, 0.12, 0.07), false)  # Too small for anyone to miss its shadow.
		part.name = "claw_l" if s < 0 else "claw_r"
	Contact.under(n, Vector2(0.24, 0.20), 0.6)
	return n


## Nipper, who has a file of his own.
static func nipper(look: Look) -> NipperModel:
	return NipperModel.make(look)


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
