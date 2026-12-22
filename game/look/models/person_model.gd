class_name PersonModel
extends Node3D
## A small person. The player wears a yellow coat; Bartle wears blue and a flat cap.

var action := ""  ## "water", "pick", "sit", "lie", "dig" or nothing.
var _limbs: Array[Node3D] = []
var _torso: MeshInstance3D
var _can: Node3D
var _time := 0.0
var _walk := 0.0


func build(look: Look, coat := Color("f2b632"), trousers := Color("3f5672"), hat := "rain", hair := Color("5a3b33")) -> void:
	var skin := Color("d9a07c")
	var m := MeshKit.new(9)
	m.surf(14, 9, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.17, 0.34, pow(v, 0.8))
		return Vector3(cos(u * TAU) * r, 0.98 - v * 0.62, sin(u * TAU) * r * 0.85), coat, true)
	m.ball(Vector3(0, 1.17, 0), Vector3(0.225, 0.235, 0.215), skin, 12, 9)
	m.ball(Vector3(0, 1.24, -0.055), Vector3(0.262, 0.252, 0.235), hair, 12, 9)
	if hat == "rain":
		for s: float in [-1.0, 1.0]:  # Bobbed hair under the brim.
			m.ball(Vector3(s * 0.20, 1.10, 0.02), Vector3(0.085, 0.17, 0.14), hair, 9, 7)
		m.ball(Vector3(0, 1.02, 0.02), Vector3(0.2, 0.06, 0.18), Color("d9694a"), 10, 5)
		m.ball(Vector3(0, 1.33, -0.02), Vector3(0.27, 0.17, 0.26), coat, 14, 7)
		m.surf(16, 2, func(u: float, v: float) -> Vector3:
			var r := 0.24 + v * 0.17
			return Vector3(cos(u * TAU) * r, 1.345 - v * 0.06, sin(u * TAU) * r), coat, true, false)
	else:
		m.ball(Vector3(0, 1.39, -0.01), Vector3(0.27, 0.10, 0.27), Color("7a6a5c"), 12, 6)
		m.ball(Vector3(0, 1.35, 0.2), Vector3(0.16, 0.03, 0.12), Color("6a5a4e"), 9, 5)
		m.ball(Vector3(0, 1.04, 0.13), Vector3(0.16, 0.12, 0.11), Color("e8e2d6"), 9, 6, 0.06)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.085, 1.16, 0.205), Vector3(0.028, 0.038, 0.02), Color("2b2430"), 6, 5)
		m.ball(Vector3(s * 0.14, 1.10, 0.18), Vector3(0.04, 0.025, 0.02), Color("e58a72"), 6, 4)
	_torso = look.put(m, self)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var limb := Node3D.new()
		add_child(limb)
		_limbs.append(limb)
		var q := MeshKit.new(9)
		if i < 2:
			limb.position = Vector3(s * 0.12, 0.42, 0)
			q.tube([Vector3.ZERO, Vector3(0, -0.3, 0)], [0.085, 0.08], trousers, 7, 1)
			q.ball(Vector3(0, -0.35, 0.05), Vector3(0.1, 0.075, 0.15), Color("d9694a"), 8, 5)
		else:
			limb.position = Vector3(s * 0.2, 0.9, 0)
			q.tube([Vector3.ZERO, Vector3(s * 0.1, -0.2, 0.0), Vector3(s * 0.11, -0.36, 0.03)], [0.085, 0.08, 0.075], coat, 7, 3)
			q.ball(Vector3(s * 0.11, -0.41, 0.03), 0.065, skin, 7, 5)
		look.put(q, limb)
		if i == 3:
			var can := MeshKit.new(2)
			can.tube([Vector3(0.12, -0.66, 0.05), Vector3(0.12, -0.44, 0.05)], [0.12, 0.1], Color("6fa0a8"), 9, 1)
			can.tube([Vector3(0.12, -0.6, 0.12), Vector3(0.12, -0.44, 0.36)], [0.035, 0.03], Color("6fa0a8"), 5, 1)
			_can = look.put(can, limb)
			_can.visible = false


func step(dt: float, walking: bool) -> void:
	_time += dt
	_walk = move_toward(_walk, float(walking), dt * 6.0)
	var swing := sin(_time * 10.5) * 0.65 * _walk
	var ease_in := 1.0 - exp(-dt * 10.0)
	var legs := -1.35 if action == "sit" else (-0.05 if action == "lie" else 0.0)
	_limbs[0].rotation.x = lerpf(_limbs[0].rotation.x, legs + swing, ease_in * 2.0)
	_limbs[1].rotation.x = lerpf(_limbs[1].rotation.x, legs - swing, ease_in * 2.0)
	var reach := 0.0
	match action:
		"water": reach = -1.15
		"pick", "dig": reach = -1.0 + 0.35 * sin(_time * 9.0)
	_limbs[2].rotation.x = lerpf(_limbs[2].rotation.x, (reach if action != "water" else 0.0) - swing * 0.8, ease_in)
	_limbs[3].rotation.x = lerpf(_limbs[3].rotation.x, reach + swing * 0.6, ease_in)
	_can.visible = action == "water"
	var crouch := 0.12 if action in ["pick", "dig"] else 0.0
	_torso.position.y = absf(sin(_time * 10.5)) * 0.05 * _walk + 0.008 * sin(_time * 2.0) - crouch
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.4 if crouch else 0.0, ease_in)
	rotation.x = lerp_angle(rotation.x, -PI * 0.5 if action == "lie" else 0.0, ease_in)
