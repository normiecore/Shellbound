class_name PersonModel
extends Node3D
## A small person: the player, in whatever they have put on, or Bartle.

const HAT_ON := Vector3(0, 1.46, -0.02)
const HAT_OFF := Vector3(0, 0.66, 0.34)  ## On the tummy, for lying down.
const LYING := -1.36  ## Not quite flat, because the head is deeper than the heels.

var action := ""  ## "water", "pick", "sit" on a seat, "floor", "lie", "dig", "point", "hammer", "pat", "tie", "stir", "splash", "hug", "wave" or nothing.
var strike := 0.0  ## Set to 1 at the moment a hammer or a hand comes down.
var _limbs: Array[Node3D] = []
var _torso: MeshInstance3D
var _hat: MeshInstance3D
var _can: Node3D
var _mallet: Node3D
var _bowl: Node3D
var eating := 0.0  ## Set above 0 while eating, whatever else they are doing.
var gesture := ""  ## One of the ten in data/friends.json, on top of whatever else they are doing. See play().
var holding: Variant = null  ## The shoulder of whoever they hold hands with, in world space, or null.
var _gesture_t := 0.0
var _spun := 0.0
var _contact: Contact
var _time := 0.0
var _walk := 0.0


## The player, in what they start with. `dress` changes it.
func build(look: Look) -> void:
	_put_together(look, ClothesModels.torso("yellow_coat"), ClothesModels.hat("rain_hat"),
		func(s: float) -> Mesh: return ClothesModels.leg("yellow_coat", "") if s == 0.0 else ClothesModels.arm("yellow_coat", "", s))


## Bartle, who waits for a ferry in a blue coat and a flat cap.
func build_bartle(look: Look) -> void:
	var coat := Color("4f7391")
	var hair := Color("cfcac0")
	var m := MeshKit.new(9)
	m.usual = "cloth"
	ClothesModels._cone(m, 0.98, 0.36, 0.17, 0.34, coat)
	var h := MeshKit.new(9)
	m.glow = -2.62
	h.glow = -2.62
	m.ball(Vector3(0, 1.24, 0), Vector3(0.315, 0.30, 0.29), ClothesModels.SKIN, 18, 13)
	m.ball(Vector3(0, 1.30, -0.075), Vector3(0.35, 0.33, 0.30), hair, 16, 11)
	for i in 5:
		m.ball(Vector3((i - 2) * 0.115, 1.435 - 0.024 * absf(i - 2), 0.215 - 0.03 * absf(i - 2)), Vector3(0.085, 0.07, 0.06), hair, 8, 6)
	h.ball(Vector3(0, 0.07, 0), Vector3(0.37, 0.13, 0.36), Color("7a6a5c"), 14, 7)
	h.ball(Vector3(0, 0.03, 0.29), Vector3(0.22, 0.035, 0.15), Color("6a5a4e"), 10, 5)
	m.ball(Vector3(0, 1.06, 0.17), Vector3(0.22, 0.15, 0.15), Color("e8e2d6"), 10, 7, 0.06)
	ClothesModels.eyes(m)
	m.glow = 0.0
	_put_together(look, m.mesh(), h.mesh(), func(s: float) -> Mesh:
		var q := MeshKit.new(9)
		if s == 0.0:
			ClothesModels._leg(q, Color("6b5a4c"))
		else:
			ClothesModels._arm(q, coat, s, true)
		return q.mesh())


func _put_together(look: Look, torso: Mesh, hat: Mesh, limb_mesh: Callable) -> void:
	_torso = look.put_mesh(torso, self)
	_hat = look.put_mesh(hat, _torso, HAT_ON)  # It comes off to lie down. Its own middle is where the brim meets the hair.
	_contact = Contact.under(self, Vector2(0.44, 0.44), 0.62)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var limb := Node3D.new()
		add_child(limb)
		_limbs.append(limb)
		limb.position = Vector3(s * 0.12, 0.42, 0) if i < 2 else Vector3(s * 0.2, 0.9, 0)
		look.put_mesh(limb_mesh.call(0.0 if i < 2 else s), limb)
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


## Puts on what is worn: slot to {id, dye}. With `rosy` cheeks after a meal.
func dress(worn: Dictionary, rosy := false) -> void:
	var body: Dictionary = worn.get("body", {"id": "", "dye": ""})
	var parts := [ClothesModels.torso(body.id, body.dye)]
	if worn.has("neck"):
		parts.append(ClothesModels.neck(worn.neck.id, worn.neck.dye))
	if rosy:
		parts.append(ClothesModels.cheeks())
	_torso.mesh = ClothesModels.joined(parts)
	_hat.visible = worn.has("head")
	if worn.has("head"):
		_hat.mesh = ClothesModels.hat(worn.head.id, worn.head.dye)
	var leg := ClothesModels.leg(body.id, body.dye)
	if worn.has("feet"):
		leg = ClothesModels.joined([leg, ClothesModels.boot(worn.feet.id, worn.feet.dye)])
	for i in 4:
		_limbs[i].get_child(0).mesh = leg if i < 2 else ClothesModels.arm(body.id, body.dye, -1.0 if i == 2 else 1.0)


## A moment of brightness, as a thing has when touched.
func flash() -> void:
	for part: MeshInstance3D in [_torso, _hat]:
		part.set_instance_shader_parameter("flash", 0.8)
		create_tween().tween_method(func(v: float) -> void: part.set_instance_shader_parameter("flash", v), 0.8, 0.0, 0.6)


## A bowl to eat from, held in front with the right hand.
func hold_bowl(look: Look, dish: Mesh) -> void:
	if _bowl:
		_bowl.queue_free()
		_bowl = null
	eating = 0.0
	if dish == null:
		return
	_bowl = Node3D.new()
	_limbs[3].add_child(_bowl)
	_bowl.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.09, -0.50, 0.11))
	look.put_mesh(dish, _bowl, Vector3.ZERO, false)


const GESTURE_FOR := {"wave": 2.2, "bow": 1.7, "clap": 2.0, "cheer": 2.0, "dance": 4.4, "twirl": 1.5, "point": 2.0, "laugh": 2.0, "stretch": 2.4, "shrug": 1.5}


## Starts a gesture. It ends by itself, or when they walk off.
func play(what: String) -> void:
	_stop_gesture()
	gesture = what if GESTURE_FOR.has(what) else ""


func _stop_gesture() -> void:
	rotation.y -= _spun  # Never left facing half way round.
	_spun = 0.0
	gesture = ""
	_gesture_t = 0.0


## The arms and the body for a gesture, over what the rest of step() has set. Sitting down, only the top half joins in.
func _gesture(dt: float, walking: bool) -> void:
	if walking or action == "lie" or _gesture_t >= GESTURE_FOR[gesture]:
		_stop_gesture()
		return
	_gesture_t += dt
	var t := _gesture_t
	var last: float = GESTURE_FOR[gesture]
	var k := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(last - 0.25, last, t))
	var stands := action not in ["sit", "floor", "point"]
	var left := Vector2.ZERO  # Forwards and up is below 0 in x. In y, more is further out from the body.
	var right := Vector2.ZERO
	var bob := 0.0
	var lean := 0.0
	var roll := 0.0
	match gesture:
		"wave": right = Vector2(-2.75, 0.62 + 0.30 * sin(t * 9.0))
		"bow":
			lean = 0.34 if stands else 0.16
			left = Vector2(-0.35, -0.25)
			right = Vector2(-0.35, -0.25)
		"clap":
			var apart := 0.10 + 0.26 * absf(sin(t * 8.0))
			left = Vector2(-1.30, -0.36 + apart)
			right = left
		"cheer":
			left = Vector2(-2.75, 0.70 + 0.12 * sin(t * 12.0))
			right = left
			bob = absf(sin(t * 6.5)) * 0.13
		"dance":
			left = Vector2(-0.9 - 0.6 * sin(t * 5.6), 0.35)
			right = Vector2(-0.9 + 0.6 * sin(t * 5.6), 0.35)
			roll = 0.10 * sin(t * 5.6)
			bob = absf(sin(t * 5.6)) * 0.07
		"twirl":
			left = Vector2(0.0, 1.25)
			right = left
			bob = 0.04 * sin(clampf(t / last, 0.0, 1.0) * PI)
			if stands:
				var to := TAU * smoothstep(0.1, last - 0.2, t)
				rotation.y += to - _spun
				_spun = to
		"point": right = Vector2(-1.65, 0.05)
		"laugh":
			left = Vector2(-0.95, -0.45)
			right = left
			bob = 0.022 * absf(sin(t * 17.0))
			lean = -0.07
		"stretch":
			left = Vector2(-2.95, 0.62)
			right = left
			lean = -0.05
			bob = 0.03
		"shrug":
			left = Vector2(-0.75, 0.75)
			right = left
			bob = 0.035
	if eating <= 0.0:
		_limbs[2].rotation.x = lerpf(_limbs[2].rotation.x, left.x, k)
		_limbs[2].rotation.z = lerpf(_limbs[2].rotation.z, -left.y, k)
		_limbs[3].rotation.x = lerpf(_limbs[3].rotation.x, right.x, k)
		_limbs[3].rotation.z = lerpf(_limbs[3].rotation.z, right.y, k)
	_torso.rotation.x = lerpf(_torso.rotation.x, lean, k)
	_torso.rotation.z = roll * k if stands else 0.0
	_torso.position.z = lerpf(_torso.position.z, -0.75 * lean if lean > 0.0 else 0.0, k)
	if stands:
		_torso.position.y += bob * k
		if gesture == "dance":
			_limbs[0].rotation.x = 0.35 * maxf(0.0, sin(t * 5.6)) * -k
			_limbs[1].rotation.x = 0.35 * maxf(0.0, -sin(t * 5.6)) * -k
	else:
		_torso.position.y += minf(bob, 0.03) * k


## The arm nearest somebody else's hand reaches for it.
func _reach(dt: float) -> void:
	var to: Vector3 = global_transform.affine_inverse() * (holding as Vector3)
	var i := 2 if to.x < 0.0 else 3
	var from := _limbs[i].position
	var d := to - from
	var flat := maxf(0.05, Vector2(d.x, d.z).length() * 0.5)
	var arm := 0.46
	var dir := Vector3(d.x, 0, d.z).normalized() * minf(flat, arm * 0.96)
	dir.y = -sqrt(maxf(0.01, arm * arm - flat * flat)) if flat < arm else -0.12
	var q := Quaternion(Vector3.DOWN, dir.normalized())
	_limbs[i].quaternion = _limbs[i].quaternion.slerp(q, 1.0 - exp(-dt * 12.0))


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
		"stir": reach = -1.0 + 0.12 * sin(_time * 5.0)
		"splash": reach = -1.0 - 0.9 * maxf(0.0, sin(_time * 6.0))
		"wave": reach = -2.75
		"hug": reach = -1.15 + 0.03 * sin(_time * 30.0)
	var quick := 1.0 - exp(-dt * 26.0) if action in ["hammer", "pat", "tie"] else ease_in
	_limbs[2].rotation.x = lerpf(_limbs[2].rotation.x, (reach if action not in ["water", "point", "hammer", "wave"] else 0.0) - swing * 0.8, quick)
	_limbs[3].rotation.x = lerpf(_limbs[3].rotation.x, reach + swing * 0.6, quick)
	var across: float = {"hug": 0.75, "splash": 0.35, "stir": 0.25 * cos(_time * 5.0)}.get(action, 0.0)
	_limbs[2].rotation.z = lerpf(_limbs[2].rotation.z, across, ease_in)
	_limbs[3].rotation.z = lerpf(_limbs[3].rotation.z, 0.55 if action == "hammer" else (0.62 + 0.30 * sin(_time * 9.0) if action == "wave" else (-across if action != "stir" else across)), ease_in)  # Clear of the hat.
	if eating > 0.0:  # One hand holds the bowl and the other goes back and forth.
		_limbs[3].rotation.x = lerpf(_limbs[3].rotation.x, -1.42, ease_in)
		_limbs[2].rotation.x = lerpf(_limbs[2].rotation.x, -1.45 - 0.45 * maxf(0.0, sin(_time * 7.0)), ease_in)
		_limbs[2].rotation.z = lerpf(_limbs[2].rotation.z, 0.45, ease_in)
	_torso.rotation.z = 0.0
	_can.visible = action == "water"
	_mallet.visible = action == "hammer"
	# Bending down, they lean back as much as forward, so the hat stays on their own side of what they are doing.
	var low := action in ["pick", "dig", "pat", "splash"]
	var crouch := 0.17 if low else (0.05 * hit if action == "hammer" else 0.0)
	_torso.position.y = absf(sin(_time * 10.5)) * 0.05 * _walk + 0.008 * sin(_time * 2.0) - crouch + (0.012 * sin(_time * 34.0) if action == "hug" else 0.0)
	_torso.rotation.x = lerpf(_torso.rotation.x, 0.22 if low else (0.03 + 0.09 * hit if action == "hammer" else 0.0), ease_in)
	_torso.position.z = lerpf(_torso.position.z, -0.20 if low else (-0.05 if action == "hammer" else 0.0), ease_in)
	var off := float(action == "lie")
	_hat.position = _hat.position.lerp(HAT_OFF if off else HAT_ON, ease_in)
	_hat.rotation.x = lerpf(_hat.rotation.x, PI * 0.5 * off, ease_in)
	rotation.x = lerp_angle(rotation.x, LYING if action == "lie" else 0.0, ease_in)
	if gesture != "":
		_gesture(dt, walking)
	if holding != null and is_inside_tree() and eating <= 0.0 and action != "lie":
		_reach(dt)
	_contact.visible = rotation.x > -0.4  # It would stand on edge when the person lies down.
