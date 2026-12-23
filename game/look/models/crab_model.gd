class_name CrabModel
extends Node3D
## The crab. Feet are planted in the world and the legs are solved to reach them, so each step is a real footfall.
## It works in its own small units and is scaled up by SIZE. The home sits on `back`, in metres.

const SIZE := 1.5
const FLOOR := -4.0 / SIZE  ## Sea floor under the crab.
const THIGH := 4.3
const SHIN := 5.2
const RED := Color("e0714f")
const PALE := Color("f3c9a0")
const DARK := Color("a8443a")
const HOMES := [Vector3(6.6, 0, 6.4), Vector3(-6.6, 0, 6.4), Vector3(7.8, 0, 1.6), Vector3(-7.8, 0, 1.6), Vector3(6.9, 0, -3.4), Vector3(-6.9, 0, -3.4)]
const HIPS := [Vector3(1.9, 2.5, 3.6), Vector3(-1.9, 2.5, 3.6), Vector3(2.2, 2.2, 2.4), Vector3(-2.2, 2.2, 2.4), Vector3(2.1, 1.9, 1.2), Vector3(-2.1, 1.9, 1.2)]
const PHASES := [0.0, 0.5, 0.67, 0.17, 0.33, 0.83]

var back := Node3D.new()
var tuck_for := 0.0  ## Seconds left hiding in the shell.
var peek := 0.0  ## 0 is eyes at rest, 1 is eyes raised over the edge of the home.
var lean := 0.0  ## Turns the body towards where it would like to go.
var sit := 0.0  ## 1 is settled low, asleep.
var drowsy := false
var settling := 0.7  ## How fast it sinks or gets up.
var slow_blink := 0.0  ## Seconds left of one long, friendly blink.
var duck: Array[float] = [0.0, 0.0]  ## Lowers an eye that would be in the way of the view.
var happy := 0.0
var stare := 0.0  ## 1 turns the whole eye, so it can look anywhere, even behind.
var rise := 0.0  ## Lifts the body, as when it has made up its mind.
var tap_claw := 0.0  ## Raises one claw and brings it down.
var tap_side := 0
var offer := 0.0  ## Lays the big claw flat beside the shore, as a step.
var offer_at := Vector3.ZERO
var lift := 0.0  ## Raises that claw level above the garden, as far as the arm reaches.
var _stare := 0.0
var _duck: Array[float] = [0.0, 0.0]
var wander := -1  ## The eye that watches something else, or -1.
var wander_at := Vector3.ZERO
var _gazes := [Vector3(0, 4, 30), Vector3(0, 4, 30)]
var _eye_yaw := [0.0, 0.0]
var _look: Look
var _body := Node3D.new()
var _head := Node3D.new()
var _eyes: Array[Node3D] = []
var _stalks: Array[MeshInstance3D] = []
var _pupils: Array[MeshInstance3D] = []
var _lids: Array[MeshInstance3D] = []
var _arms: Array = []
var _claws: Array[Node3D] = []
var _fingers: Array[Node3D] = []
var _legs: Array[Dictionary] = []
var _at := Vector3.ZERO
var _yaw := 0.0
var _speed := 0.0
var _turning := 0.0
var _clock := 0.0
var _tuck := 0.0
var _peek := 0.0
var _lean := 0.0
var _sit := 0.0
var _blink := 2.0
var _gaze := Vector3(0, 4, 30)
var _look_at := Vector3.ZERO
var _look_for := 0.0
var _time := 0.0


func build(look: Look) -> void:
	_look = look
	scale = Vector3.ONE * SIZE
	add_child(_body)
	_build_shell()
	_build_head()
	for k in 2:
		_build_claw(-1.0 if k == 0 else 1.0, 1.0 if k == 0 else 1.32)
	for i in 6:
		var thigh := _look.put(_segment(THIGH, 0.52, 0.60, 0.42, DARK, RED, true), self)
		var shin := _look.put(_segment(SHIN, 0.45, 0.40, 0.07, RED, Color("8c3a3a"), false), self)
		_legs.append({"thigh": thigh, "shin": shin, "foot": Vector3.ZERO, "from": Vector3.ZERO, "lifted": false, "age": 9.0})
	_body.add_child(back)
	back.scale = Vector3.ONE / SIZE


func _segment(length: float, r0: float, r1: float, r2: float, c0: Color, c1: Color, spines: bool) -> MeshKit:
	var m := MeshKit.new(5)
	m.stuff = "crab_shell"
	m.tube([Vector3(0, 0, -0.18), Vector3(0, 0.08, length * 0.45), Vector3(0, 0, length + 0.1)], [r0, r1, r2],
			func(_u: float, v: float, _p: Vector3) -> Color:
				var band := smoothstep(0.75, 0.95, 0.5 + 0.5 * sin(v * 17.0))
				return c0.lerp(c1, smoothstep(0.1, 0.9, v)).lerp(Color("fbe3c6"), maxf(0.3 * band, 0.85 * smoothstep(0.80, 0.93, v))), 18, 9)
	m.keep_shape = true
	m.ball(Vector3(0, 0, -0.16), Vector3(r0 * 0.99, r0 * 0.99, r0 * 0.5), c0, 18, 6)  # Rounded joints.
	if r2 > 0.2:
		m.ball(Vector3(0, 0, length + 0.08), Vector3(r2 * 0.99, r2 * 0.99, r2 * 0.6), c1.lerp(Color("fbe3c6"), 0.85), 18, 6)
	if spines:
		for i in 4:
			var z := length * (0.3 + i * 0.15)
			m.tube([Vector3(0, r1 * 0.7, z), Vector3(0, r1 * 1.7, z + 0.25)], [0.1, 0.01], PALE, 5, 1)
	return m


func _build_shell() -> void:
	var made := Sculpt.mesh("crab_shell")
	if made:
		_look.put_mesh(made, _body)
		return
	var axis := Vector3(0.74, 0.34, -0.58).normalized()
	var e1 := axis.cross(Vector3.UP).normalized()
	var e2 := e1.cross(axis)
	var turns := 5.0
	var growth := log(1.72) / TAU
	var apex := Vector3(-0.9, 3.5, -0.15) + axis * 9.2
	var m := MeshKit.new(2)
	m.stuff = "crab_shell"
	m.surf(20, 170, func(u: float, v: float) -> Vector3:
		var th := -turns * TAU * (1.0 - v)
		var k := exp(growth * th)
		var ph := u * TAU
		var rib := 1.0 + 0.035 * sin(th * 9.0) * k + 0.05 * maxf(0.0, cos(ph - 0.6)) * sin(th * 4.5)
		var out := e1 * cos(th) + e2 * sin(th)
		var p := apex - axis * 9.2 * k + out * 2.35 * k + (out * cos(ph) * 2.75 + axis * sin(ph) * 2.95) * k * rib * (1.0 - 0.60 * smoothstep(0.955, 1.0, v))  # Draws in behind the lip.
		p.y = minf(p.y, 5.6 + (p.y - 5.6) * 0.15)
		return p,
		func(u: float, v: float, p: Vector3) -> Color:
			var th := v * turns * TAU
			var ph := u * TAU
			var out := cos(ph)  # 1 on the widest part of each whorl.
			var c := Color("f3dfc0").lerp(Color("e6b58c"), 0.5 + 0.5 * sin(th * 4.5 + 0.7 * sin(ph)))
			c = c.lerp(Color("b4513f"), smoothstep(0.10, 0.22, 0.30 - absf(out - 0.45)) * (0.80 + 0.2 * sin(th * 9.0)))  # A russet band along the spiral.
			c = c.lerp(Color("4f8d8c"), smoothstep(0.06, 0.12, 0.17 - absf(out + 0.35)) * 0.85)  # And a sea green one beneath it.
			c = c.lerp(Color("5d3b46"), smoothstep(-0.80, -0.99, out) * 0.6)
			return c.lerp(Color("5f7f6c"), smoothstep(1.8, 0.4, p.y) * 0.75), true)
	# The lip is a full ring, and a dome joins it to the spiral, so the sea never shows through from any side.
	var ring := []
	var radii := []
	for i in 33:
		var t := (i - 16) / 16.0 * PI
		ring.append(Vector3(sin(t) * 3.35, 3.1 + cos(t) * 2.25, 3.05 - 0.3 * cos(t)))
		radii.append(lerpf(0.72, 0.5, smoothstep(1.9, 2.9, absf(t))))
	m.tube(ring, radii, func(u: float, _v: float, _p: Vector3) -> Color:
		return Color("fbe6d4").lerp(Color("e58f78"), smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(u * TAU))), 9, 56)
	m.surf(32, 14, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var k := v * PI * 0.5
		var r := pow(cos(k), 0.75)
		return Vector3(sin(a) * 3.55 * r + 0.35 * v, 3.1 + cos(a) * 2.4 * r + 0.2 * v, 2.95 - 0.3 * cos(a) * r - 5.2 * sin(k)),
		func(_u: float, v: float, p: Vector3) -> Color:
			var c := Color("f3dfc0").lerp(Color("e6b58c"), 0.5 + 0.5 * sin(v * 15.0))
			return c.lerp(Color("b4513f"), smoothstep(0.55, 0.25, absf(p.y - 3.9)) * 0.75).lerp(Color("5f7f6c"), smoothstep(1.8, 0.4, p.y) * 0.75), true)
	m.stuff = "smooth"
	m.ball(Vector3(0, 3.0, 2.3), Vector3(3.2, 2.1, 0.9), Color("5b3440"), 16, 8)
	for i in 34:
		var a := m.rng.randf() * TAU
		var at := Vector3(sin(a) * 4.0, m.rng.randf_range(0.9, 2.8), -0.8 + cos(a) * 3.6)
		m.ball(at, m.rng.randf_range(0.14, 0.34), m.vary(Color("dcd6c4")), 7, 5, 0.1)
	_look.put(m, _body)


func _build_head() -> void:
	_body.add_child(_head)
	var m := MeshKit.new(3)
	m.stuff = "crab_shell"
	m.ball(Vector3.ZERO, Vector3(2.2, 1.25, 1.9), func(_u: float, _v: float, p: Vector3) -> Color:
		var c := RED.lerp(DARK, smoothstep(-0.1, -0.9, p.y)).lerp(Color("ec8a5f"), smoothstep(0.3, 1.2, p.y))
		return c.lerp(PALE, 0.5 * smoothstep(0.86, 0.97, sin(p.x * 7.0) * sin(p.z * 6.0 + 1.0))), 22, 14)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 1.15, 0.12, 1.42), Vector3(0.42, 0.24, 0.2), Color("f0a08a"), 10, 6)
		for i in 3:
			m.tube([Vector3(s * (0.18 + i * 0.24), -0.35, 1.7), Vector3(s * (0.22 + i * 0.27), -0.9, 2.0), Vector3(s * (0.12 + i * 0.2), -1.3, 1.85)],
					[0.15, 0.12, 0.05], DARK.lerp(PALE, i * 0.25), 6, 5)
		m.tube([Vector3(s * 1.0, 0.65, 1.3), Vector3(s * 2.5, 2.0, 2.6), Vector3(s * 4.3, 2.6, 4.0), Vector3(s * 6.2, 1.8, 5.0)],
				[0.12, 0.08, 0.05, 0.015], Color("e38a5e"), 5, 14, func(_u: float, v: float) -> float: return v * v * 0.4)
	m.tube([Vector3(-0.5, -0.08, 1.84), Vector3(0, -0.36, 1.90), Vector3(0.5, -0.08, 1.84)], [0.035, 0.05, 0.035], Color("7d2f2f"), 5, 6)
	_look.put(m, _head)
	for s: float in [-1.0, 1.0]:
		# One metre of stalk, stretched to whatever height the eye is at.
		var stalk := MeshKit.new(4)
		stalk.stuff = "crab_shell"
		stalk.tube([Vector3(0, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 1, 0)], [0.27, 0.19, 0.22],
				func(_u: float, v: float, _p: Vector3) -> Color: return RED.lerp(PALE, v * 0.7), 9, 8)
		var stalk_node := _look.put(stalk, _head, Vector3(s * 0.7, 0.6, 1.05))
		_stalks.append(stalk_node)
		var eye := Node3D.new()
		_head.add_child(eye)
		_eyes.append(eye)
		var white := MeshKit.new(4)
		white.stuff = "smooth"
		white.ball(Vector3.ZERO, 0.60, PALE, 16, 10)
		white.surf(18, 8, func(u: float, v: float) -> Vector3:  # A hood round the back, so it reads as an eye from behind too.
			var a := v * 1.75
			return Vector3(sin(a) * cos(u * TAU) * 0.655, sin(a) * sin(u * TAU) * 0.655, -cos(a) * 0.655),
			func(_u: float, v: float, p: Vector3) -> Color:
				return Color("d8693f").lerp(Color("a8443a"), smoothstep(0.80, 0.97, v)).lerp(PALE, 0.55 * smoothstep(0.80, 0.95, sin(p.x * 13.0) * sin(p.y * 12.0 + 1.0))), true)
		_look.put(white, eye)
		var pupil := MeshKit.new(4)
		pupil.stuff = "eye"
		pupil.ball(Vector3.ZERO, Vector3(0.50, 0.54, 0.40), Color("1d1b26"), 16, 10)
		pupil.ball(Vector3(-0.17, 0.2, 0.315), Vector3(0.14, 0.16, 0.07), Color(1.35, 1.35, 1.3), 8, 6)
		pupil.ball(Vector3(0.17, -0.14, 0.335), Vector3(0.07, 0.07, 0.045), Color("9fb7c9"), 6, 5)
		_pupils.append(_look.put(pupil, eye))
		var lid := MeshKit.new(4)
		lid.stuff = "crab_shell"
		lid.surf(16, 7, func(u: float, v: float) -> Vector3:
			var a := v * PI * 0.5
			return Vector3(sin(a) * cos(u * TAU) * 0.68, cos(a) * 0.68, sin(a) * sin(u * TAU) * 0.72), Color("e38a5e"), true)
		_lids.append(_look.put(lid, eye))
		_lids[-1].scale = Vector3.ONE * 1.09


func _build_claw(s: float, size: float) -> void:
	_arms.append([_look.put(_segment(2.5, 0.52, 0.62, 0.46, DARK, RED, true), self), _look.put(_segment(1.9, 0.46, 0.5, 0.42, RED, RED, false), self)])
	var claw := Node3D.new()
	add_child(claw)
	claw.scale = Vector3.ONE * size
	_claws.append(claw)
	var tip_color := func(_u: float, v: float, _p: Vector3) -> Color: return RED.lerp(Color("fbe8d0"), smoothstep(0.2, 0.7, v))
	var palm := MeshKit.new(6)
	palm.stuff = "crab_shell"
	palm.ball(Vector3(0, 0, 1.0), Vector3(0.78, 0.66, 1.25), func(_u: float, _v: float, p: Vector3) -> Color:
		return RED.lerp(Color("f0a274"), smoothstep(0.0, 0.7, p.y)).lerp(PALE, smoothstep(1.4, 2.4, p.z)), 14, 10, 0.03)
	palm.tube([Vector3(-s * 0.35, -0.12, 1.7), Vector3(-s * 0.55, -0.1, 2.6), Vector3(-s * 0.1, 0, 3.4)], [0.42, 0.33, 0.05], tip_color, 9, 8)
	for i in 5:
		palm.ball(Vector3(s * (0.2 - i * 0.12), 0.58, 0.5 + i * 0.3), 0.1, PALE, 6, 4)
	_look.put(palm, claw)
	var finger := Node3D.new()
	finger.position = Vector3(s * 0.42, 0.05, 1.7)
	claw.add_child(finger)
	_fingers.append(finger)
	var f := MeshKit.new(6)
	f.stuff = "crab_shell"
	f.tube([Vector3.ZERO, Vector3(s * 0.22, 0.05, 0.9), Vector3(-s * 0.3, 0, 1.75)], [0.36, 0.3, 0.05], tip_color, 9, 8)
	_look.put(f, finger)


## Put it somewhere at once, standing square.
func jump_to(at: Vector3, yaw: float) -> void:
	_at = at / SIZE
	_yaw = yaw
	_lean = lean
	_sit = sit
	_peek = peek
	_place_root()
	for i in 6:
		_legs[i].foot = transform_here() * HOMES[i]
		_legs[i].foot.y = FLOOR
		_legs[i].lifted = false


func transform_here() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _yaw), _at)


func _place_root() -> void:
	transform = Transform3D(Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * SIZE), _at * SIZE)


func look_at_point(world: Vector3, seconds := 4.0) -> void:
	_look_at = world / SIZE
	_look_for = seconds


func eyes_position() -> Vector3:
	return (_eyes[0].global_position + _eyes[1].global_position) * 0.5


## The middle of its face.
func face() -> Vector3:
	return _head.global_transform * Vector3(0, -0.2, 1.9)


## Where one eye is, 0 or 1.
func eye(i: int) -> Vector3:
	return _eyes[i].global_position


## Everything that hangs out over the ground: arms, claws and legs.
func limbs() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for arm: Array in _arms:
		out.append_array(arm)
	for claw in _claws:
		out.append_array(claw.find_children("*", "MeshInstance3D", true, false))
	for leg in _legs:
		out.append_array([leg.thigh, leg.shin])
	return out


## A point on the smaller claw, in its own space. The player rides down on it.
func on_claw(at: Vector3) -> Vector3:
	return _claws[0].global_transform * at


func yaw() -> float:
	return _yaw


## Feet for the water rings: x, z, seconds since each last touched, and whether it is in the water.
func feet() -> PackedVector4Array:
	var out := PackedVector4Array()
	for leg in _legs:
		out.append(Vector4(leg.foot.x * SIZE, leg.foot.z * SIZE, leg.age, float(leg.foot.y < 0.0)))
	return out


func step(dt: float, to: Vector3, yaw_to: float) -> void:
	_time += dt
	var target_at := to / SIZE
	var moved := target_at - _at
	var turn := wrapf(yaw_to - _yaw, -PI, PI)
	_at = target_at
	_yaw = yaw_to
	_place_root()
	var here := transform_here()
	var ease_to := func(rate: float) -> float: return 1.0 - exp(-dt * rate)
	var forward := Vector3(sin(_yaw), 0, cos(_yaw))
	_speed = lerpf(_speed, moved.dot(forward) / maxf(dt, 0.001), ease_to.call(4.0))
	_turning = lerpf(_turning, turn / maxf(dt, 0.001), ease_to.call(3.0))
	tuck_for = maxf(0.0, tuck_for - dt)
	happy = maxf(0.0, happy - dt)
	slow_blink = maxf(0.0, slow_blink - dt)
	for i in 2:
		_duck[i] = lerpf(_duck[i], duck[i], ease_to.call(3.0))
	_look_for = maxf(0.0, _look_for - dt)
	var hiding := tuck_for > 1.0
	_tuck = lerpf(_tuck, float(hiding), ease_to.call(9.0 if hiding else 2.2))
	_peek = lerpf(_peek, peek * (1.0 - _tuck), ease_to.call(2.4))
	_lean = lerpf(_lean, lean, ease_to.call(0.8))
	_sit = lerpf(_sit, sit, ease_to.call(settling))
	_move_legs(dt, here, forward)
	_pose_body(ease_to)
	_pose_eyes(dt, here, ease_to)
	_pose_limbs(here)


var _lift := 0.0
var _roll := 0.0
var _pitch := 0.0


func _move_legs(dt: float, here: Transform3D, forward: Vector3) -> void:
	var stride := 3.4
	var pace := absf(_speed) + absf(_turning) * 5.0
	_clock = fposmod(_clock + dt * pace / stride * 0.72, 1.0)
	_lift = 0.0
	_roll = 0.0
	_pitch = 0.0
	for i in 6:
		var leg := _legs[i]
		var phase := fposmod(_clock + PHASES[i], 1.0)
		leg.age += dt
		var target: Vector3 = here * HOMES[i] + forward * stride * 0.5 * clampf(_speed, -1.2, 1.2)
		target.y = FLOOR
		if phase < 0.28 and pace > 0.05:
			if not leg.lifted:
				leg.lifted = true
				leg.from = leg.foot
				leg.age = 0.0
			var t := smoothstep(0.0, 1.0, phase / 0.28)
			var height := sin(PI * pow(t, 0.8)) * 2.6
			leg.foot = leg.from.lerp(target, t)
			leg.foot.y = FLOOR + height
			_lift += height
			_roll += signf(HOMES[i].x) * height
			_pitch += signf(HOMES[i].z - 1.0) * height
		elif leg.lifted:
			leg.lifted = false
			leg.foot.y = FLOOR
			leg.age = 0.0
		if leg.foot.distance_to(target) > 7.0:
			leg.foot = target


func _pose_body(ease_to: Callable) -> void:
	var breath := sin(_time * (0.6 if drowsy else 0.9)) * 0.06
	_body.position = _body.position.lerp(Vector3(sin(_clock * TAU * 2.0) * 0.07 * _speed,
			breath + 0.035 * _lift - 0.7 * _tuck - 1.6 * _sit + 0.55 * rise, 0), ease_to.call(4.0))
	_body.rotation = _body.rotation.lerp(Vector3(-_pitch * 0.004 + 0.006 * sin(_time * 0.7), _lean, _roll * 0.005 - _turning * 0.08), ease_to.call(3.0))
	_head.position = Vector3(0, 2.7 - _tuck * 0.6 + sin(_time * 1.1) * 0.04, 3.7 - _tuck * 2.0)


func _pose_eyes(dt: float, here: Transform3D, ease_to: Callable) -> void:
	var idle := here * Vector3(sin(_time * 0.31) * 9.0, 4.0 + sin(_time * 0.23) * 2.0, 22)
	_gaze = _gaze.lerp(_look_at if _look_for > 0.0 else idle, ease_to.call(3.0 + 4.0 * stare))
	_stare = lerpf(_stare, stare, ease_to.call(4.0))
	_blink -= dt
	if _blink < -0.16:
		_blink = randf_range(1.6, 5.0)
	var head := here * _body.transform * _head.transform
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var height := lerpf(1.35, 3.9, _peek) * (1.0 - 0.75 * _tuck) - _duck[i] + 0.08 * sin(_time * 0.9 + i * 1.7)
		var at := Vector3(s * (0.75 + 0.35 * _peek), 0.6 + height, 1.05 + 0.2 * _peek)
		_eyes[i].position = at
		var root := _stalks[i].position
		var up := (at - root)
		_stalks[i].basis = Basis(Quaternion(Vector3.UP, up.normalized())) * Basis.from_scale(Vector3(1, up.length(), 1))
		_gazes[i] = _gazes[i].lerp(wander_at / SIZE if wander == i else _gaze, ease_to.call(7.0))
		var q: Vector3 = (head.affine_inverse() * _gazes[i] - at).normalized()
		_eye_yaw[i] = wrapf(lerp_angle(_eye_yaw[i], atan2(q.x, q.z), ease_to.call(6.0 - i)), -PI, PI)
		var turned: float = _eye_yaw[i] * _stare
		_eyes[i].rotation.y = turned
		q = Basis(Vector3.UP, -turned) * q
		_pupils[i].position = Vector3(clampf(q.x, -0.8, 0.8), clampf(q.y, -0.7, 0.7), maxf(q.z, 0.25)).normalized() * 0.27
		_pupils[i].rotation = Vector3(-asin(clampf(q.y, -0.7, 0.7)), asin(clampf(q.x, -0.8, 0.8)), 0)
		var shut := 1.0 if _blink < 0.0 or _tuck > 0.5 else (0.5 if happy > 0.0 else (0.42 if drowsy and i != wander else 0.0))
		if slow_blink > 0.0:
			shut = maxf(shut, smoothstep(0.0, 0.45, slow_blink) * smoothstep(1.5, 1.05, slow_blink))
		_lids[i].visible = shut > 0.0
		_pupils[i].visible = shut < 0.93
		_lids[i].rotation.x = lerpf(-0.9, 1.15, shut)


func _pose_limbs(here: Transform3D) -> void:
	var body := here * _body.transform
	var to_local := here.affine_inverse()
	var side := body.basis.x
	for i in 6:
		var s := signf(HOMES[i].x)
		var hip: Vector3 = body * (HIPS[i] + Vector3(0, 0, -1.2 * _tuck))
		var foot: Vector3 = _legs[i].foot
		var knee: Vector3 = _knee(hip, foot, THIGH, SHIN, (side * s * 0.55 + Vector3.UP).normalized())
		_aim(_legs[i].thigh, to_local, hip, knee, Vector3.UP + side * 0.01)
		_aim(_legs[i].shin, to_local, knee, foot, side * s + Vector3.UP * 0.2)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var swing := sin(_clock * TAU + i * PI) * 0.35 * _speed
		var shoulder := body * Vector3(s * 1.75, 2.45, 4.1 - _tuck * 1.4)
		var wrist := body * Vector3(s * (2.8 - 1.5 * _tuck), 1.7 + 0.3 * i + sin(_time * 0.8 + i * 1.7) * 0.16, 6.7 + swing - _tuck * 1.6)
		var tip := body * Vector3(s * (1.7 - _tuck), 1.5 + 0.2 * sin(_time * 0.8 + i), 10.0)
		if i == tap_side and tap_claw > 0.0:
			wrist += Vector3(0, 5.6, -1.4) * tap_claw
			tip += Vector3(0, 10.2, -3.4) * tap_claw
		if i == 0 and offer > 0.0:
			wrist = wrist.lerp(offer_at + (shoulder - offer_at).normalized() * 3.6 + Vector3(0, 0.9, 0), offer)
			tip = tip.lerp(offer_at, offer)
			wrist = wrist.lerp(body * Vector3(-3.7, 6.2, 4.4), lift)
			tip = tip.lerp(body * Vector3(-4.5, 6.35, 7.9), lift)
		var elbow := _knee(shoulder, wrist, 2.5, 1.9, (side * s + Vector3.UP * 0.35).normalized())
		_aim(_arms[i][0], to_local, shoulder, elbow, Vector3.UP)
		_aim(_arms[i][1], to_local, elbow, wrist, Vector3.UP)
		var size := _claws[i].scale
		_aim(_claws[i], to_local, wrist, tip, Vector3.UP)
		_claws[i].scale = size
		_fingers[i].rotation.y = s * (0.14 + 0.16 * maxf(0.0, sin(_time * 1.1 + i * 2.4)) - 0.3 * _tuck)


static func _aim(node: Node3D, to_local: Transform3D, a: Vector3, b: Vector3, up: Vector3) -> void:
	var z := (b - a).normalized()
	var x := up.cross(z).normalized()
	node.transform = to_local * Transform3D(Basis(x, z.cross(x), z), a)


static func _knee(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := b - a
	var length := clampf(d.length(), 0.5, (l1 + l2) * 0.995)
	var u := d.normalized()
	var c := clampf((l1 * l1 + length * length - l2 * l2) / (2.0 * l1 * length), -1, 1)
	return a + u * l1 * c + (pole - u * pole.dot(u)).normalized() * l1 * sqrt(1.0 - c * c)
