class_name BirdModels
extends RefCounted
## The birds of the headland and the cove. Each function returns a node with named parts that the scene can move.

const DARK := Color("2b2430")


static func _eye(m: MeshKit, at: Vector3, size: float, ring := Color("fbf7ee")) -> void:
	for s: float in [-1.0, 1.0]:
		var p := Vector3(at.x * s, at.y, at.z)
		m.ball(p, size * 1.35, ring, 9, 7)
		m.ball(p + Vector3(s * size * 0.55, 0, size * 0.55), size, DARK, 9, 7)
		m.ball(p + Vector3(s * size * 0.95, size * 0.5, size * 1.25), size * 0.28, Color(1.3, 1.3, 1.25), 5, 4)


static func _wings(look: Look, n: Node3D, at: Vector3, size: Vector3, color: Callable) -> void:
	for s: float in [-1.0, 1.0]:
		var w := MeshKit.new(6)
		w.surf(12, 9, func(u: float, v: float) -> Vector3:
			var a := u * TAU
			var r := sin(pow(v, 0.75) * PI)
			return Vector3(s * (0.5 + cos(a) * 0.5 * r) * size.x, -v * size.y, (sin(a) * r * 0.5 - v * 0.35) * size.z), func(_u: float, v: float, _p: Vector3) -> Color: return color.call(v), true)
		look.put(w, n, Vector3(at.x * s, at.y, at.z)).name = "wing_l" if s < 0 else "wing_r"


## A silver gull, standing, about as high as a knee.
static func gull(look: Look) -> Node3D:
	var n := Node3D.new()
	var white := Color("fbf7ee")
	var red := Color("d9553c")
	var m := MeshKit.new(31)
	m.tube([Vector3(0, 0.26, -0.30), Vector3(0, 0.27, -0.12), Vector3(0, 0.30, 0.06), Vector3(0, 0.38, 0.15)], [0.035, 0.115, 0.125, 0.07], white, 14, 14)
	for i in 3:
		m.blade(Vector3((i - 1) * 0.03, 0.27, -0.26), Vector3((i - 1) * 0.04, 0.02, -0.16), 0.035, DARK, white, 0.0, 0.0)
	for s: float in [-1.0, 1.0]:
		m.stick(Vector3(s * 0.045, 0.20, 0.0), Vector3(s * 0.05, 0.02, 0.0), 0.012, red, 6)
		for j in 3:
			m.stick(Vector3(s * 0.05, 0.012, 0.0), Vector3(s * 0.05 + (j - 1) * 0.035, 0.008, 0.075), 0.010, red, 5)
	look.put(m, n).name = "body"
	_wings(look, n, Vector3(0.085, 0.36, 0.03), Vector3(0.07, 0.17, 0.42), func(v: float) -> Color: return Color("b3bcc4") if v < 0.8 else DARK)
	for wing: String in ["wing_l", "wing_r"]:
		n.get_node(wing).rotation.x = 0.55
	var h := MeshKit.new(32)
	h.glow = -2.62
	h.ball(Vector3(0, 0.05, 0.02), Vector3(0.080, 0.078, 0.088), white, 14, 10)
	h.tube([Vector3(0, 0.040, 0.09), Vector3(0, 0.038, 0.155), Vector3(0, 0.018, 0.185)], [0.024, 0.017, 0.006], red, 8, 7)
	_eye(h, Vector3(0.055, 0.068, 0.045), 0.016, red.lightened(0.1))
	look.put(h, n, Vector3(0, 0.39, 0.16)).name = "head"
	Contact.under(n, Vector2(0.20, 0.24), 0.6).name = "ground"
	return n


## A pair on one branch, facing half towards each other. Their middle is where their feet are.
static func honeyeaters(look: Look) -> Node3D:
	var pair := Node3D.new()
	for i in 2:
		var n := Node3D.new()
		n.name = "bird_%d" % i
		var yellow := Color("f2c63d")
		var m := MeshKit.new(33 + i)
		m.ball(Vector3(0, 0.10, 0), Vector3(0.068, 0.085, 0.095), func(_u: float, _v: float, p: Vector3) -> Color:
			return Color("f3efe0").lerp(Color("37343c"), 0.75 * smoothstep(0.2, 0.7, 0.5 + 0.5 * sin(p.x * 95.0)) * smoothstep(-0.02, 0.03, p.z)) if p.z > -0.02 else Color("4a453f"), 14, 10)
		for j in 3:
			m.blade(Vector3((j - 1) * 0.012, 0.075, -0.07), Vector3((j - 1) * 0.02, -0.06, -0.16), 0.022, Color("37343c"), yellow, 0.0, 0.0)
		for s: float in [-1.0, 1.0]:
			m.stick(Vector3(s * 0.022, 0.035, 0.0), Vector3(s * 0.024, 0.0, 0.01), 0.007, DARK, 5)
		look.put(m, n).name = "body"
		_wings(look, n, Vector3(0.050, 0.150, 0.01), Vector3(0.035, 0.10, 0.17), func(v: float) -> Color: return yellow if v > 0.35 and v < 0.8 else Color("37343c"))
		for wing: String in ["wing_l", "wing_r"]:
			n.get_node(wing).rotation.x = 0.45
		var h := MeshKit.new(35)
		h.glow = -2.62
		h.ball(Vector3(0, 0.03, 0.01), Vector3(0.055, 0.052, 0.058), Color("37343c"), 13, 9)
		for s: float in [-1.0, 1.0]:
			h.ball(Vector3(s * 0.044, 0.018, 0.012), Vector3(0.016, 0.018, 0.026), Color("f3efe0"), 8, 6)
		h.tube([Vector3(0, 0.026, 0.055), Vector3(0, 0.026, 0.11), Vector3(0, 0.008, 0.155)], [0.012, 0.009, 0.003], DARK, 7, 7)
		_eye(h, Vector3(0.036, 0.046, 0.036), 0.010)
		look.put(h, n, Vector3(0, 0.185, 0.045)).name = "head"
		n.position.x = -0.17 + 0.34 * i
		n.rotation.y = 0.5 - 1.0 * i
		pair.add_child(n)
	return pair


## A little penguin, knee high, slate blue with a white front. `chick` is rounder, grey and fluffy.
static func penguin(look: Look, chick := false) -> Node3D:
	var n := Node3D.new()
	var blue := Color("8d8f98") if chick else Color("456a92")
	var front := Color("d8d6d2") if chick else Color("fbf7ee")
	var m := MeshKit.new(36)
	m.surf(20, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := (0.155 if chick else 0.135) * pow(sin(PI * clampf(lerpf(0.07, 0.86, v), 0, 1)), 0.6)
		return Vector3(cos(a) * r, 0.36 - v * 0.33, sin(a) * r * 0.92 - 0.01),
		func(u: float, v: float, _p: Vector3) -> Color: return front.lerp(blue, smoothstep(0.50, 0.30, sin(u * TAU) + 0.12 * sin(v * PI))), true)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.06, 0.018, 0.05), Vector3(0.045, 0.018, 0.070), Color("e9b7a0"), 9, 5)
	m.ball(Vector3(0, 0.05, -0.12), Vector3(0.05, 0.03, 0.06), blue, 8, 5)
	look.put(m, n).name = "body"
	_wings(look, n, Vector3(0.105, 0.30, 0), Vector3(0.030, 0.21, 0.085), func(v: float) -> Color: return blue.darkened(0.1) if v < 0.86 else front)
	n.get_node("wing_l").rotation.z = -0.22
	n.get_node("wing_r").rotation.z = 0.22
	var h := MeshKit.new(37)
	h.glow = -2.62
	h.ball(Vector3(0, 0.07, 0), Vector3(0.105, 0.098, 0.105), func(_u: float, _v: float, p: Vector3) -> Color:
		return blue.lerp(front, smoothstep(0.055, 0.035, p.y) * smoothstep(-0.02, 0.03, p.z)), 18, 12)
	h.tube([Vector3(0, 0.062, 0.085), Vector3(0, 0.060, 0.140), Vector3(0, 0.046, 0.158)], [0.026, 0.018, 0.006], Color("3b3f4c"), 8, 7)
	_eye(h, Vector3(0.064, 0.086, 0.062), 0.017)
	look.put(h, n, Vector3(0, 0.33, 0)).name = "head"
	Contact.under(n, Vector2(0.21, 0.19), 0.62).name = "ground"
	return n


## Looks about, tips its head and shuffles its wings. `awake` 0 is asleep, with its head sunk between its shoulders.
static func idle(bird: Node3D, time: float, awake := true, base := 0.33) -> void:
	var head: Node3D = bird.get_node("head")
	var look_ := signf(sin(time * 0.7)) * smoothstep(0.2, 0.5, absf(sin(time * 0.7))) if awake else 0.0
	head.rotation.y = lerpf(head.rotation.y, look_ * 0.7, 0.12)
	head.rotation.z = lerpf(head.rotation.z, 0.22 * signf(sin(time * 0.31)) if awake else 0.0, 0.08)
	head.position.y = lerpf(head.position.y, base if awake else base - 0.05, 0.08)
	head.rotation.x = lerpf(head.rotation.x, 0.0 if awake else 0.5, 0.08)


## Beak up, wings out and a good shake: a penguin with something to say. `loud` is 0 to 1.
static func complain(bird: Node3D, time: float, loud: float) -> void:
	bird.get_node("head").rotation.x = -0.75 * loud + 0.08 * sin(time * 22.0) * loud
	bird.get_node("wing_l").rotation.z = -0.22 - loud * (0.7 + 0.25 * sin(time * 19.0))
	bird.get_node("wing_r").rotation.z = 0.22 + loud * (0.7 + 0.25 * sin(time * 19.0))
