class_name Landmarks
extends RefCounted
## One tall, unmistakable thing at each landing, so the places can be told apart from the crab's back, by day and by night.

const AT := Vector3(-19.0, 0.0, 15.0)  ## Beside each landing, on its own rock at the edge of the water.
const TOP := {"long_sand": 27.0, "river_mouth": 28.0, "grass_shoulder": 25.0, "sounding_caves": 23.0, "washing_cove": 34.0}


static var nodes := {}


static func build(look: Look, parent: Node3D, places: Array) -> void:
	nodes.clear()
	for place: String in places:
		var m := MeshKit.new(hash(place) % 90)
		Callable(Landmarks, "_" + place).call(m)
		var node := look.put(m, parent)
		node.transform = Island.landing(place) * Transform3D(Basis().scaled(Vector3.ONE * (1.28 if place == "washing_cove" else 1.0)), AT)
		look.set_far(node)
		nodes[place] = node


static func point(place: String, up: float) -> Vector3:
	return Island.landing(place) * (AT + Vector3(0, up, 0))


static func _mound(m: MeshKit, c: Color, top: Color, w := 9.0) -> void:
	m.ball(Vector3(0, -2.6, 0), Vector3(w, 5.0, w * 0.8), func(_u: float, _v: float, p: Vector3) -> Color:
		return c.darkened(0.25).lerp(c, smoothstep(-1.0, 1.4, p.y)).lerp(top, smoothstep(1.4, 2.2, p.y)), 18, 10, 0.12)


static func _long_sand(m: MeshKit) -> void:
	_mound(m, Color("c9a878"), Color("f0dcae"), 11.0)
	for t: Array in [[-3.0, 0.0, 6.6, 0.35], [2.5, 1.5, 8.2, -0.12], [5.0, -1.5, 5.4, -0.5]]:
		m.xf = Transform3D(Basis(Vector3.BACK, t[3]), Vector3(t[0], 1.6, t[1]))
		Scenery.palm(m, Vector3.ZERO, t[2])
	m.xf = Transform3D()


static func _river_mouth(m: MeshKit) -> void:
	_mound(m, Color("7d6a58"), Color("5c8a58"), 10.0)
	var iron := Color("3c4a55")
	m.tube([Vector3(0, 0, 0), Vector3(0.3, 10, 0), Vector3(1.0, 19, 0), Vector3(3.4, 23.4, 0), Vector3(6.4, 22.6, 0)], [0.75, 0.5, 0.42, 0.36, 0.3], iron, 8, 20)
	m.tube([Vector3(0.2, 3.0, 0), Vector3(0.22, 3.8, 0)], [1.0, 0.8], iron, 8, 1)
	m.tube([Vector3(6.4, 23.6, 0), Vector3(6.4, 21.8, 0)], [0.5, 2.1], iron, 6, 1)
	m.glow = 1.0
	m.tube([Vector3(6.4, 21.8, 0), Vector3(6.4, 18.9, 0)], [1.7, 1.1], Color("d8c59a"), 6, 1)
	m.glow = 0.0
	m.tube([Vector3(6.4, 19.0, 0), Vector3(6.4, 18.5, 0)], [1.3, 0.5], iron, 6, 1)
	for p: Array in [[-5.0, 1.0, 4.2], [5.0, -2.0, 3.4]]:
		Scenery.mangrove(m, Vector3(p[0], 0.8, p[1]), p[2])


static func _grass_shoulder(m: MeshKit) -> void:
	m.ball(Vector3(0, -1.0, 0), Vector3(15, 14.0, 10), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("cb8c60").lerp(Color("b9b277"), smoothstep(6.0, 9.5, p.y)), 20, 12, 0.1)
	m.tube([Vector3(-1, 12, 0), Vector3(-0.4, 17, 0), Vector3(2.6, 21, 0)], [0.6, 0.42, 0.25], Color("7a6150"), 6, 8)
	for i in 5:
		m.ball(Vector3(1.4 + i * 1.9, 20.4 + 0.9 * sin(i * 1.3) + i * 0.35, sin(i * 2.4)), Vector3(2.6 - i * 0.25, 1.2, 1.9), Color("6d8560"), 8, 5, 0.1)


static func _sounding_caves(m: MeshKit) -> void:
	var c := func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("a8623f").lerp(Color("e0a06c"), 0.5 + 0.5 * sin(p.y * 1.5 + sin(p.x) * 0.5)).lerp(Color("b9b277"), smoothstep(18.5, 20.5, p.y))
	m.tube([Vector3(-9, -3, 0), Vector3(-8.6, 8, 0), Vector3(-5, 16.5, 0), Vector3(1, 18.6, 0), Vector3(7, 15.5, 0), Vector3(9.4, 8, 0), Vector3(10, -3, 0)], [5.0, 3.8, 3.1, 2.8, 3.2, 3.0, 3.8], c, 9, 30)
	m.ball(Vector3(16, 0, 1), Vector3(2.6, 9, 2.4), c, 9, 7, 0.1)


static func _washing_cove(m: MeshKit) -> void:
	_mound(m, Color("8f8577"), Color("7ba05c"), 11.0)
	var y := 1.6
	for h: Array in [[0.0, 2.1, 0.1, "f3e3c8", "b8553f"], [-0.9, 1.75, -0.14, "a9c4bd", "4b6470"], [0.7, 1.45, 0.2, "f0c98f", "b8553f"]]:
		m.xf = Transform3D(Basis(Vector3.BACK, h[2] * 0.35).scaled(Vector3.ONE * h[1]), Vector3(h[0], y, 0))
		Scenery.cottage(m, Vector3.ZERO, h[2] * 2.0, Color(h[3]), Color(h[4]), 2.7, 3.0)
		y += 3.55 * h[1]
	m.xf = Transform3D()
	m.stick(Vector3(9.5, 0, 0), Vector3(10.2, 13.5, 0), 0.28, Color("7f624c"))
	m.tube([Vector3(2.6, 14.5, 0), Vector3(6.4, 12.1, 0), Vector3(10.1, 13.2, 0)], [0.09, 0.09, 0.09], Color("e2cfa4"), 4, 8)
	for i in 5:
		var x := 3.6 + i * 1.3
		var top := 13.75 - 0.0 - 1.35 * sin((x - 2.6) / 7.5 * PI)
		m.quad(Vector3(x - 0.5, top, 0), Vector3(x + 0.5, top, 0), Vector3(x + 0.45, top - 1.9, 0.2), Vector3(x - 0.45, top - 1.9, 0.2),
			[Color("fbf6e6"), Color("d9694a"), Color("fbf6e6"), Color("e9b44c"), Color("6fa0a8")][i], Vector3(x, top - 1, -4))
