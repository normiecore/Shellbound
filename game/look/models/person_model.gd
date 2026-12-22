class_name PersonModel
extends Node3D
## A small person. The player wears a yellow coat; Bartle wears blue and a flat cap.

const HAT_ON := Vector3(0, 1.46, -0.02)
const HAT_OFF := Vector3(0, 0.66, 0.34)  ## On the tummy, for lying down.
const LYING := -1.36  ## Not quite flat, because the head is deeper than the heels.

var action := ""  ## "water", "pick", "sit" on a seat, "floor", "lie", "dig", "point", "hammer", "pat", "tie" or nothing.
var strike := 0.0  ## Set to 1 at the moment a hammer or a hand comes down.
var _limbs: Array[Node3D] = []
var _torso: MeshInstance3D
var _hat: MeshInstance3D
var _can: Node3D
var _mallet: Node3D
var _contact: Contact
var _time := 0.0
var _walk := 0.0


func build(look: Look, coat := Color("f2b632"), trousers := Color("3f5672"), hat := "rain", hair := Color("5a3b33")) -> void:
	var skin := Color("ecbd98")
	var m := MeshKit.new(9)
	m.surf(14, 9, func(u: float, v: float) -> Vector3:
		var r := lerpf(0.17, 0.34, pow(v, 0.8))
		return Vector3(cos(u * TAU) * r, 0.98 - v * 0.62, sin(u * TAU) * r * 0.85), coat, true)
	# The head is bigger than life, so the face still reads on a phone. The glow value keeps it out of deep shade.
	var h := MeshKit.new(9)  # The hat comes off to lie down. Its own middle is where the brim meets the hair.
	m.glow = -2.62
	h.glow = -2.62
	m.ball(Vector3(0, 1.24, 0), Vector3(0.315, 0.30, 0.29), skin, 18, 13)
	m.ball(Vector3(0, 1.30, -0.075), Vector3(0.35, 0.33, 0.30), hair, 16, 11)
	for i in 5:
		m.ball(Vector3((i - 2) * 0.115, 1.435 - 0.024 * absf(i - 2), 0.215 - 0.03 * absf(i - 2)), Vector3(0.085, 0.07, 0.06), hair, 8, 6)
	if hat == "rain":
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.30, 1.13, 0.0), Vector3(0.09, 0.15, 0.09), hair, 8, 6)
		h.ball(Vector3(0, 0.03, -0.01), Vector3(0.36, 0.20, 0.34), coat, 18, 9)
		h.surf(24, 3, func(u: float, v: float) -> Vector3:
			var r := 0.33 + v * 0.155
			return Vector3(cos(u * TAU) * r, 0.04 - v * 0.05 + 0.02 * sin(u * TAU * 3.0) * v, sin(u * TAU) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return coat.darkened(0.10 * v), true, false)
		h.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * 0.352, 0.05 + v * 0.055, -0.005 + sin(u * TAU) * 0.335), Color("c9543f"), true, false)
	else:
		h.ball(Vector3(0, 0.07, 0), Vector3(0.37, 0.13, 0.36), Color("7a6a5c"), 14, 7)
		h.ball(Vector3(0, 0.03, 0.29), Vector3(0.22, 0.035, 0.15), Color("6a5a4e"), 10, 5)
		m.ball(Vector3(0, 1.06, 0.17), Vector3(0.22, 0.15, 0.15), Color("e8e2d6"), 10, 7, 0.06)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.115, 1.25, 0.272), Vector3(0.036, 0.052, 0.022), Color("2b2430"), 9, 7)
		m.ball(Vector3(s * 0.115 - 0.012, 1.272, 0.292), 0.012, Color(1.3, 1.3, 1.25), 5, 4)
		m.ball(Vector3(s * 0.19, 1.165, 0.225), Vector3(0.05, 0.030, 0.02), Color("ea8c74"), 8, 5)
	if hat == "rain":
		m.tube([Vector3(-0.045, 1.155, 0.285), Vector3(0, 1.137, 0.293), Vector3(0.045, 1.155, 0.285)], [0.009, 0.012, 0.009], Color("8f3f38"), 5, 5)
	m.glow = 0.0
	if hat == "rain":
		m.tube([Vector3(-0.2, 0.98, 0.09), Vector3(0, 0.955, 0.2), Vector3(0.2, 0.98, 0.09)], [0.06, 0.07, 0.06], Color("c9543f"), 7, 8)
	_torso = look.put(m, self)
	_hat = look.put(h, _torso, HAT_ON)
	_contact = Contact.under(self, Vector2(0.44, 0.44), 0.62)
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
			var mallet := MeshKit.new(2)
			mallet.stick(Vector3(0.11, -0.41, -0.06), Vector3(0.11, -0.41, 0.36), 0.026, Color("a98a66"), 6)
			mallet.tube([Vector3(0.11, -0.56, 0.36), Vector3(0.11, -0.26, 0.36)], [0.085, 0.085], Color("7f624c"), 9, 1)
			_mallet = look.put(mallet, limb)
			_mallet.visible = false


func step(dt: float, walking: bool) -> void:
	_time += dt
	_walk = move_toward(_walk, float(walking), dt * 6.0)
	var swing := sin(_time * 10.5) * 0.65 * _walk
	var ease_in := 1.0 - exp(-dt * 10.0)
	var legs: float = {"sit": -1.35, "point": -1.35, "floor": -1.5, "lie": -0.05}.get(action, 0.0)
	_limbs[0].rotation.x = lerpf(_limbs[0].rotation.x, legs + swing, ease_in * 2.0)
	_limbs[1].rotation.x = lerpf(_limbs[1].rotation.x, legs - swing, ease_in * 2.0)
	strike = move_toward(strike, 0.0, dt * 3.4)
	var hit := smoothstep(0.1, 0.8, strike)
	var reach := 0.0
	match action:
		"hammer": reach = lerpf(-2.05, -0.7, hit)
		"pat": reach = lerpf(-1.35, -0.7, hit)
		"tie": reach = -1.35 + 0.25 * sin(_time * 13.0)
		"water": reach = -1.15
		"pick", "dig": reach = -1.0 + 0.35 * sin(_time * 9.0)
		"point": reach = -1.75
	var quick := 1.0 - exp(-dt * 26.0) if action in ["hammer", "pat", "tie"] else ease_in
	_limbs[2].rotation.x = lerpf(_limbs[2].rotation.x, (reach if action not in ["water", "point", "hammer"] else 0.0) - swing * 0.8, quick)
	_limbs[3].rotation.x = lerpf(_limbs[3].rotation.x, reach + swing * 0.6, quick)
	_limbs[3].rotation.z = lerpf(_limbs[3].rotation.z, 0.55 if action == "hammer" else 0.0, ease_in)  # Clear of the hat.
	_can.visible = action == "water"
	_mallet.visible = action == "hammer"
	# Bending down, they lean back as much as forward, so the hat stays on their own side of what they are doing.
	var low := action in ["pick", "dig", "pat"]
	var crouch := 0.17 if low else (0.05 * hit if action == "hammer" else 0.0)
	_torso.position.y = absf(sin(_time * 10.5)) * 0.05 * _walk + 0.008 * sin(_time * 2.0) - crouch
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.22 if low else (0.03 + 0.09 * hit if action == "hammer" else 0.0), ease_in)
	_torso.position.z = lerpf(_torso.position.z, -0.20 if low else (-0.05 if action == "hammer" else 0.0), ease_in)
	var off := float(action == "lie")
	_hat.position = _hat.position.lerp(HAT_OFF if off else HAT_ON, ease_in)
	_hat.rotation.x = lerpf(_hat.rotation.x, PI * 0.5 * off, ease_in)
	rotation.x = lerp_angle(rotation.x, LYING if action == "lie" else 0.0, ease_in)
	_contact.visible = rotation.x > -0.4  # It would stand on edge when the person lies down.
