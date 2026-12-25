extends Pastime
## Inside the old shell on Grass Shoulder, behind its front door: one round room with a bed worn into a hollow, and a lamp
## on a nail that isn't lit. Somebody knocks. Behind the door it is always another evening from when a crab lived here:
## somebody small has brought it a lamp to find its way home by, then everybody is calling, and last it is the crab, which
## no longer fits through its own door. Nobody has to answer, the door can be shut and opened, and the lamp may go home.
## Kept with the home: `told`, how many of the evenings they have seen, `turn`, which comes round next after that, and
## `lamp`, once that has gone home. What the lamp does there is here too: it goes out when they leave and lights itself
## when they are back. `away` is kept from the one to the other, for when the game is closed in between.

const UP := 260.0  ## It stands this far over the grass, where nothing else is.
const VIEW := {"yaw": 0.0, "pitch": 0.05, "distance": 8.5, "fov": 50.0, "lift": 0.0}
const WIDE := 1.5  ## How far round the door goes.
const ASIDE := Vector2i(1, 1)  ## Where they stand to see who it is.
const KNOCKS := [0.0, 0.26, 0.52, 1.25]  ## Three, a gap and one. The same everywhere it is heard.
const EVENINGS := [
	{"sky": [Color("3b4377"), Color("e58f62"), Color("ffd698")], "light": Vector3(1.0, 0.66, 0.40)},
	{"sky": [Color("6fb0c4"), Color("cfe3cb"), Color("ffe9b4")], "light": Vector3(1.0, 0.88, 0.62)},
	{"sky": [Color("171c42"), Color("34487f"), Color("7d98bd")], "light": Vector3(0.52, 0.68, 1.0)},
]
const Boathouse := preload("res://play/pastimes/boathouse.gd")

var words: Dictionary
var _root: Node3D
var _walls := ShaderMaterial.new()
var _door: Node3D
var _pane: Node3D
var _lamp: Node3D
var _lamp_lit: Node3D
var _halo: MeshInstance3D
var _outside: Node3D
var _people: Array[PersonModel] = []
var _callers: Array[Node3D] = []
var _head: Node3D
var _claws: Array[Node3D] = []
var _gazes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _which := 0
var _ajar := 0.0  ## The door, from shut to as far round as it goes, and where it is on its way to.
var _to := 0.0
var _waits := false  ## Somebody is there and has knocked.
var _knock_in := -1.0
var _knocked := false
var _shake := 0.0
var _lit := 0.0
var _glad := 0.0
var _blink_in := 2.0
var _stood := 0.0  ## How long the door has been open.
var _t := 0.0
var _busy := false
var _leaving := false
var _pressed := Vector2.INF
var _held := false
var _on_door := false
var _run := 0
var _was_home := true  ## For the lamp at home.
var _light_in := -1.0


func build() -> void:
	words = game.words.house


func begin() -> void:
	_run += 1
	if told() == 3:  # The game was closed in here.
		count_told("told:shell")
	_was_home = not kept().get("away", false)
	_light_in = -1.0


func told() -> int:
	return clampi(int(kept().get("told", 0)), 0, 3)


func _has_lamp() -> bool:
	return bool(kept().get("lamp", false))


# --- Making it --------------------------------------------------------------------------------------------------------


func _make() -> void:
	_root = Node3D.new()
	_root.name = "old_house"
	game.add_child(_root)
	var look: Look = game.look
	_walls.shader = load("res://look/shaders/old_house.gdshader")
	var room := MeshInstance3D.new()
	room.mesh = OldHouseModels.room()
	room.material_override = _walls
	room.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(room)
	var m := MeshKit.new(201)
	OldHouseModels.things(m)
	look.put(m, _root, Vector3.ZERO, false)
	_door = Node3D.new()
	_door.position = OldHouseModels.HINGE
	_root.add_child(_door)
	var d := MeshKit.new(202)
	OldHouseModels.door(d)
	look.put(d, _door, Vector3.ZERO, false)
	var p := MeshKit.new(203)
	OldHouseModels.pane(p)
	_pane = look.put(p, _door, Vector3(OldHouseModels.R, 0.60, 0.04), false)
	_lamp = null
	_lamp_lit = null
	_halo = null
	if not _has_lamp():
		_lamp = Node3D.new()
		_lamp.position = OldHouseModels.NAIL
		_root.add_child(_lamp)
		var a := MeshKit.new(204)
		OldHouseModels.lamp(a, false)
		look.put(a, _lamp, Vector3.ZERO, false)
		var b := MeshKit.new(205)
		OldHouseModels.lamp(b, true)
		_lamp_lit = look.put(b, _lamp, Vector3.ZERO, false)
		_halo = _shine(2.4)
		_halo.position = Vector3(0, -0.41, 0)
		_lamp.add_child(_halo)


func _shine(size: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * size
	node.mesh = card
	node.material_override = Boathouse._glow()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Whoever is there, on the evening that they came. It is only made while the door is about to open.
func _make_outside(which: int) -> void:
	if is_instance_valid(_outside):
		_outside.queue_free()
	_people.clear()
	_callers.clear()
	_claws.clear()
	_gazes.clear()
	_lids.clear()
	_head = null
	_which = which
	_outside = Node3D.new()
	_root.add_child(_outside)
	var look: Look = game.look
	var sky := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(7.0, 5.0)
	sky.mesh = card
	sky.position = Vector3(0.45, 1.6, -9.0)
	sky.material_override = OldHouseModels.sky(EVENINGS[which].sky)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outside.add_child(sky)
	var g := MeshKit.new(206)
	OldHouseModels.outside(g)
	if which == 2:
		g.glow = 1.0
		g.ball(Vector3(1.35, 2.75, -8.6), Vector3(0.34, 0.34, 0.05), Color("fff3d6"), 16, 8)
		for i in 14:
			g.ball(Vector3(-1.6 + 3.6 * fposmod(i * 0.618, 1.0), 1.6 + 1.9 * fposmod(i * 0.387, 1.0), -8.7), Vector3(0.018, 0.018, 0.01), Color("dfe8ff"), 5, 3)
		g.glow = 0.0
	look.put(g, _outside, Vector3.ZERO, false)
	var hangs := MeshKit.new(207)
	OldHouseModels.lamp(hangs, true, 0.85)
	look.put(hangs, _outside, OldHouseModels.HOOK, false)
	var shine := _shine(1.9)
	shine.position = OldHouseModels.HOOK + Vector3(0, -0.35, 0.1)
	_outside.add_child(shine)
	match which:
		0:
			var b := MeshKit.new(208)
			OldHouseModels.box(b)
			look.put(b, _outside, Vector3(0.24, 0.04, -2.98), false)
			_somebody(0.56, Vector3(0.24, 0.38, -2.98), 0.35)
		1:
			_somebody(0.78, Vector3(-0.22, 0.04, -3.05), 0.25)
			for i in 5:
				var kind: String = ["button", "reed", "moss", "berry", "button"][i]
				var at := [Vector3(0.42, 0.04, -2.72), Vector3(0.80, 0.04, -3.05), Vector3(0.30, -0.06, -3.55), Vector3(1.02, -0.06, -3.75), Vector3(0.62, -0.10, -4.35)][i] as Vector3
				var caller: Node3D = look.put_mesh(SmallCrabModels.get_mesh(kind, "little"), _outside, at, false)
				caller.scale = Vector3.ONE * SmallCrabModels.size_of("little") * 1.25
				caller.rotation.y = -0.15 - 0.12 * i + 0.2
				caller.set_meta("at", at)
				_callers.append(caller)
		2:
			_somebody(0.78, Vector3(-0.32, 0.04, -2.86), 0.45)
			_the_crab()


func _somebody(tall: float, at: Vector3, turned: float) -> void:
	var p := FolkModels.young_nell(game.look, tall)
	_outside.add_child(p)
	p.position = at
	p.rotation.y = turned
	_people.append(p)


## Far too big, and doing its best to look as if it weren't.
func _the_crab() -> void:
	var look: Look = game.look
	_head = Node3D.new()
	_outside.add_child(_head)
	_head.scale = Vector3.ONE * 0.44
	look.put_mesh(CrabParts.head(), _head, Vector3.ZERO, false)
	for s: float in [-1.0, 1.0]:
		var eye := Vector3(s * 0.80, 2.45, 1.12)
		look.put_mesh(CrabParts.stalk(s, eye), _head, Vector3.ZERO, false)
		var ball := Node3D.new()
		ball.position = eye
		_head.add_child(ball)
		look.put_mesh(CrabParts.white(), ball, Vector3.ZERO, false)
		var gaze := Node3D.new()
		ball.add_child(gaze)
		look.put_mesh(CrabParts.iris(), gaze, Vector3.ZERO, false)
		look.put_mesh(CrabParts.pupil(), gaze, Vector3.ZERO, false)
		_gazes.append(gaze)
		for up: float in [1.0, -1.0]:
			_lids.append(look.put_mesh(CrabParts.lid(up), ball, Vector3.ZERO, false))
		look.put_mesh(CrabParts.lip(s, true), _head, Vector3.ZERO, false)
		look.put_mesh(CrabParts.lip(s, false), _head, Vector3.ZERO, false)
	var claw := Node3D.new()  # The one it knocks with.
	_outside.add_child(claw)
	claw.scale = Vector3.ONE * 0.34
	look.put_mesh(CrabParts.palm(1.0), claw, Vector3.ZERO, false)
	look.put_mesh(CrabParts.finger(1.0), claw, Vector3(0.45, 0.05, 1.55), false)
	_claws.append(claw)
	var m := MeshKit.new(209)  # And what it has begun to carry instead: too big a shell to see all of.
	m.keep_shape = true
	m.stuff = "spiral_shell"
	m.surf(22, 12, func(u: float, v: float) -> Vector3:
		var a := v * PI * 0.5
		return Vector3(0.45 + cos(u * TAU) * 2.0 * cos(a), 0.2 + 2.35 * sin(a) + 0.05 * sin(v * 26.0), -5.6 + sin(u * TAU) * 1.0 * cos(a)), func(_u: float, v: float, _p: Vector3) -> Color: return Color("8d6f84") if roundi(v * 12.0) % 3 else Color("c9a5a0"), true)
	look.put(m, _outside, Vector3.ZERO, false)


# --- In and out ---------------------------------------------------------------------------------------------------------


func enter(shore: Shore) -> void:
	if on or not may_begin(shore):
		return
	_run += 1
	var run := _run
	game.hud.close()
	game.hud.hush()
	game.sound.play("step")
	game.set_mode(game.Mode.MOVING)
	await game._turn_page(func() -> void:
		if run == _run and game.mode == game.Mode.MOVING and game.shore == shore:
			start())
	if run != _run:
		return
	if not on:
		if game.mode == game.Mode.MOVING and game.shore == shore:
			game.set_mode(game.Mode.SHORE)
		return
	await pause(0.9)
	if run != _run:
		return
	var first: bool = not game.sim.seen("old_house")
	game.sim.mark_seen("old_house")
	say(words.first if first else (words.again if told() < 3 else words.after), 5.0)
	_knock_in = 5.2 if first else (3.0 if told() < 3 else 9.0)


func began() -> void:
	_ajar = 0.0
	_to = 0.0
	_waits = false
	_knocked = false
	_knock_in = -1.0
	_shake = 0.0
	_lit = float(told() > 0)
	_stood = 0.0
	_busy = false
	_held = false
	_on_door = false
	_pressed = Vector2.INF
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("050403")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(OldHouseModels.ENTRY, OldHouseModels.at, OldHouseModels.can_walk)
	game.person.rotation.y = 0.3
	look_from = VIEW.duplicate()
	look_from.at = func() -> Vector3: return _root.global_transform * Vector3(0.14, 1.72, -1.0)
	_place(0.0)
	game.view.cut()


func back() -> void:
	if not on or _leaving:
		return
	_leaving = true
	_busy = true
	_run += 1
	var run := _run
	game.sound.play("step")
	sound("door", 0.4, 0.9)
	await game._turn_page(func() -> void:
		if run == _run and on:
			leave())


func ended() -> void:
	_run += 1
	if told() == 3:
		count_told("told:shell", game.words.nipper.old_house)
	_busy = false
	_leaving = false
	_held = false
	game.walker.stop()
	game.person.action = ""
	var shore: Shore = game.shore
	game.person.reparent(shore if shore else game.home, false)
	if shore:
		game.pastimes.named("vanes").out_of_the_door()
	game.look.show_outside(true)
	game.weather.visible = true
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_outside = null
	_lamp = null
	_lamp_lit = null
	_halo = null
	_head = null
	_people.clear()
	_callers.clear()
	_claws.clear()
	_gazes.clear()
	_lids.clear()
	game.view.cut()


func hour() -> float:
	return 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		var to := _root.global_transform
		var put := func(at: Vector3, bright: float) -> void:
			at = to * at
			out.append(Vector4(at.x, at.y, at.z, bright))
		put.call(Vector3(0.2, 2.6, 2.4), 0.75)
		put.call(OldHouseModels.NAIL + Vector3(0.15, -0.3, 0.5), 1.15 * _lit * float(_lamp != null))
		put.call(Vector3(0.3, 1.5, -2.3), 1.0 * _ajar)
		put.call(OldHouseModels.HOOK + Vector3(-0.2, -0.2, 0.35), 0.9 * _ajar)
		put.call(Vector3(0.0, 1.9, -4.6), 0.8 * _ajar)
	return out


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_at_home(dt)
	if not on or not is_instance_valid(_root):
		return
	_t += dt
	if _knock_in >= 0.0 and _to == 0.0 and _ajar < 0.02:
		_knock_in -= dt
		if _knock_in < 0.0:
			_knock()
	var was := _ajar
	_ajar = lerpf(_ajar, _to, 1.0 - exp(-dt * (14.0 if _held else 3.2)))
	if _to == 0.0 and _ajar < 0.012 and was >= 0.012:
		_ajar = 0.0
		sound("door", 0.45, 0.9)
		game.buzz(0.15)
		if is_instance_valid(_outside):
			_outside.queue_free()
			_outside = null
			_people.clear()
			_callers.clear()
			_claws.clear()
			_gazes.clear()
			_lids.clear()
			_head = null
		_knock_in = 2.4 if told() < 3 else 16.0
	_lit = move_toward(_lit, float(told() > 0 and _to == 0.0 or _lit > 0.0), dt / 0.7)
	if _to > 0.5:  # It swings to by itself when it has been looked at.
		_stood += dt
		if _stood > 16.0 and not _busy and not _held:
			shut()
	_place(dt)


func _place(dt: float) -> void:
	_shake = move_toward(_shake, 0.0, dt * 4.0)
	_glad = maxf(0.0, _glad - dt)
	_door.rotation.y = -WIDE * _ajar - 0.022 * _shake * absf(sin(_t * 60.0))
	var evening: Vector3 = EVENINGS[_which].light if is_instance_valid(_outside) else EVENINGS[_next()].light
	_pane.visible = _waits or _ajar > 0.02
	_walls.set_shader_parameter("open", smoothstep(0.0, 0.85, _ajar))
	_walls.set_shader_parameter("evening", evening)
	_walls.set_shader_parameter("seam", (0.65 + 0.35 * _shake) if _waits else 0.0)
	_walls.set_shader_parameter("lamp", Vector4(OldHouseModels.NAIL.x, OldHouseModels.NAIL.y - 0.40, OldHouseModels.NAIL.z + 0.1, (0.35 + _lit) if _lamp else 0.55))
	if _lamp:
		_lamp.rotation.z = 0.035 * sin(_t * 1.7) + 0.05 * _shake * sin(_t * 23.0)
		_lamp_lit.visible = _lit > 0.05
		_halo.visible = _lit > 0.0
		_halo.scale = Vector3.ONE * maxf(0.01, _lit * (1.0 + 0.04 * sin(_t * 8.0 + sin(_t * 12.0))))
	for p in _people:
		p.step(dt, false)
	for i in _callers.size():
		var at: Vector3 = _callers[i].get_meta("at")
		var hop := absf(sin(_t * 7.0 + i * 1.3)) * 0.10 * minf(1.0, _glad) * smoothstep(0.0, 0.3, _glad)
		_callers[i].position = at + Vector3(0.02 * sin(_t * 1.1 + i * 2.0), hop, 0)
		_callers[i].rotation.z = 0.05 * sin(_t * 1.6 + i * 1.7)
	if _head:
		var sway := 0.0 if game.view.still else 0.03 * sin(_t * 0.8)
		_head.position = Vector3(0.44 + sway, 0.50 + 0.02 * sin(_t * 1.2), -4.15)
		_claws[0].position = Vector3(1.0, 0.36 + 0.05 * sin(_t * 1.2 + 1.0) + 0.16 * smoothstep(0.0, 0.5, _glad) * absf(sin(_t * 5.0)), -3.75)
		_claws[0].rotation = Vector3(-0.95, -0.35, 0.15)
		_blink_in -= dt
		if _blink_in < -0.30:
			_blink_in = randf_range(2.6, 5.0)
		var to: Vector3 = _root.global_transform.affine_inverse() * game.person.face() - _head.position
		for i in 2:
			var shut_ := smoothstep(0.15, 0.0, absf(_blink_in - 0.15 + 0.22 * i))
			_gazes[i].rotation = Vector3(clampf(-atan2(to.y - 1.1, 4.0), -0.4, 0.5), clampf(atan2(to.x, 3.0), -0.5, 0.5), 0)
			_lids[i * 2].rotation.x = lerpf(-0.85, 0.42, shut_)
			_lids[i * 2 + 1].rotation.x = lerpf(0.95, 0.42, shut_)


# --- Who is there ----------------------------------------------------------------------------------------------------------


func _next() -> int:
	return told() if told() < 3 else int(kept().get("turn", 0)) % 3


## Three, a gap and one. It can be seen too: the door shakes, and there is light behind its window. Whoever it is waits
## as long as it takes, and knocks again now and then.
func _knock() -> void:
	var run := _run
	var again := _waits
	_waits = true
	if not _knocked:
		say(words.knock, 5.5)
	elif not again:
		say(words.knock_again, 3.5)
	_knocked = true
	_knock_in = 9.0
	if not game.walker.is_walking():
		game.person.look_at_point(_root.global_transform * OldHouseModels.DOOR, 3.0)
	var before := 0.0
	for t: float in KNOCKS:
		if t > before:
			await pause(t - before)
		before = t
		if run != _run or _to > 0.0:
			return
		_shake = 1.0
		sound("knock_door", 0.7 if not again else 0.45, 1.0)
		game.buzz(0.3)


func answer() -> void:
	if _busy or _to > 0.0:
		return
	var run := _run
	if game.walker.tile != ASIDE or game.walker.is_walking():
		game.walker.go([ASIDE] as Array[Vector2i], false, func() -> void:
			if run == _run and on and not _busy and _to == 0.0:
				_open())
	else:
		_open()


func _open() -> void:
	if not is_instance_valid(_outside):
		_make_outside(_next())
	_to = 1.0
	_stood = 0.0
	_waits = false
	_knock_in = -1.0
	_glad = 0.0
	game.hud.hush()
	sound("creak", 0.7, 0.8)
	game.buzz(0.2)
	_meet()


func _meet() -> void:
	_busy = true
	var run := _run
	var which := _which
	var first := told() == which and told() < 3
	game.person.rotation.y = PI * 1.12
	game.person.look_at_point(_root.global_transform * (OldHouseModels.DOOR + Vector3(0, 0, -1.0)), 8.0)
	if first:
		kept().told = which + 1
	else:
		kept().turn = (which + 1) % 3
	game.sim.dirty = true
	await pause(1.1)
	if run != _run:
		return
	for p in _people:
		p.look_at_point(game.person.face(), 12.0)
		p.play("wave")
		p.be_glad(3.0)
	_glad = 1.6
	_blink_in = 0.9
	game.person.be_glad(3.0)
	if which == 2:
		sound("crab", 0.7, 0.95)
		game.buzz(0.45)
	say(words.pictures[which], 8.0)
	if first:
		game.sound.play("found")
		game.save()
	await pause(1.6)
	if run != _run:
		return
	_busy = false
	if first and which == 2:
		await pause(6.8)
		if run == _run and not _busy:
			say(words.done, 8.0)
			_stood = minf(_stood, 4.0)


func shut() -> void:
	if _busy or _to == 0.0:
		return
	_to = 0.0
	sound("creak", 0.45, 1.0)
	if told() > 0 and _lit == 0.0 and _lamp:
		_lights()


## The first one brought a lamp. This is the same one, and it still knows what it is for.
func _lights() -> void:
	var run := _run
	await pause(1.0)
	if run != _run or _lamp == null:
		return
	_lit = 0.01
	sound("lamp_on", 0.7, 0.9)
	game.buzz(0.2)


# --- Touches ----------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	return step_of("open", answer, {"after": 2.0}) if _waits and not _busy and not _held else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _pressed.is_finite() and not _held and event.position.distance_to(_pressed) > 14.0:
			_held = _on_door and not _busy and (_waits or is_instance_valid(_outside))
			if _held and not is_instance_valid(_outside):
				_make_outside(_next())
				sound("creak", 0.4, 1.1)
			elif not _held:
				_pressed = Vector2.INF
		if _held:
			_to = clampf(_to - event.relative.x * 0.0065, 0.0, 1.0)
			_waits = _waits and _to < 0.4
		return
	if event.pressed:
		_pressed = event.position
		_held = false
		_on_door = gap_in(_root, OldHouseModels.DOOR, event.position) < 95.0 or gap_in(_root, _edge(), event.position) < 60.0
		return
	var was := _pressed
	_pressed = Vector2.INF
	if _held:
		_held = false
		if _to > 0.35:
			if _knock_in >= 0.0 or not _people.is_empty() and _stood == 0.0:
				_open()
			else:
				_to = 1.0
		else:
			_to = 0.0
			_stood = 0.0
		return
	if event.canceled or not was.is_finite():
		return
	_tap_at(event.position)


## Where the free side of the door is now.
func _edge() -> Vector3:
	return OldHouseModels.HINGE + Basis(Vector3.UP, -WIDE * _ajar) * Vector3(OldHouseModels.R * 1.8, 0, 0)


func _tap_at(at: Vector2) -> void:
	if _busy:
		return
	if gap_in(_root, game.person.position + Vector3(0, 0.7, 0), at) < 26.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	if _lamp and gap_in(_root, OldHouseModels.NAIL + Vector3(0, -0.35, 0), at) < game.REACH * 1.2:
		game.walker.go([Vector2i(-1, -1)] as Array[Vector2i], false, _touch_lamp)
		return
	if _to > 0.5:
		if gap_in(_root, _edge(), at) < 34.0 and gap_in(_root, OldHouseModels.DOOR, at) > 60.0:
			shut()
			return
		if gap_in(_root, OldHouseModels.DOOR, at) < 85.0:
			_wave_back()
			return
	elif gap_in(_root, OldHouseModels.DOOR, at) < 85.0:
		if told() < 3 and not _waits:  # Somebody was just about to.
			_knock_in = 0.0
		elif _waits:
			answer()
		else:
			game.walker.go([OldHouseModels.ENTRY] as Array[Vector2i], false, back)
		return
	if gap_in(_root, OldHouseModels.BED + Vector3(0, 0.2, 0), at) < game.REACH * 1.6:
		sound("cloth", 0.5, 0.9)
		say(words.bed, 5.0)
		return
	if gap_in(_root, OldHouseModels.POTS + Vector3(0.1, 0.4, 0), at) < game.REACH * 1.6:
		sound("knock", 0.35, 1.4)
		say(words.pots, 5.0)
		return
	if _to > 0.5:
		shut()
		return
	var inv := _root.global_transform.affine_inverse()
	var from: Vector3 = inv * game.view.project_ray_origin(at)
	var ray: Vector3 = inv.basis * game.view.project_ray_normal(at)
	if ray.y > -0.005:
		return
	var hit := from + ray * (-from.y / ray.y)
	var best := Vector2i(99, 0)
	var least := 1.4
	for x in range(-2, 3):
		for y in range(-1, 3):
			var t := Vector2i(x, y)
			if OldHouseModels.can_walk(t) and hit.distance_to(OldHouseModels.at(t)) < least:
				least = hit.distance_to(OldHouseModels.at(t))
				best = t
	if best.x < 99:
		game.sound.play("step")
		game.walker.go([best] as Array[Vector2i], false)


func _wave_back() -> void:
	_stood = 0.0
	_glad = 1.6
	game.person.play("wave")
	for p in _people:
		p.play(["wave", "cheer"][randi() % 2])
		p.be_glad(2.0)
	if _which == 2:
		_blink_in = 0.3
		sound("crab", 0.6, 1.0)
	else:
		game.sound.play("tap")
	game.buzz(0.2)
	say(words.wave[_which], 4.5)


# --- The lamp ------------------------------------------------------------------------------------------------------------


func _touch_lamp() -> void:
	if not on or _busy or _lamp == null:
		return
	game.person.rotation.y = PI * 1.1
	sound("place_metal", 0.35, 1.4)
	if told() < 3:
		say(words.lamp if _lit < 0.5 else words.lamp_lit, 5.0)
		return
	game.hud.open_choice(words.ask, [[words.take, _take], [words.leave, game.hud.close]])


func _take() -> void:
	game.hud.close()
	if not on or _lamp == null or _has_lamp():
		return
	kept().lamp = true
	game.sim.state.bag.stored_items.append({"id": "door_lamp", "from_place": "grass_shoulder", "skin": null})
	game.sim.dirty = true
	game.save()
	sound("place_metal", 0.6, 0.9)
	var lamp := _lamp
	_lamp = null
	game.into_satchel(lamp, lamp.hide)
	game.hud.got(words.got)
	var run := _run
	await pause(1.2)
	if run == _run:
		say(words.taken, 6.5)


## At home it goes out when they do, and lights itself when it hears them on the steps.
func _at_home(dt: float) -> void:
	if not _has_lamp():
		return
	var ashore: bool = game.shore != null
	if ashore:
		if _was_home:
			_was_home = false
			kept().away = true
			game.sim.dirty = true
			_light_in = -1.0
			for lamp: Dictionary in _home_lamps():
				if game.sim.is_on(lamp):
					game.sim.switch(lamp)
		return
	if not _was_home and game.mode == game.Mode.HOME:
		_was_home = true
		_light_in = 1.6
	if _light_in >= 0.0 and game.mode == game.Mode.HOME and not game.hud.is_open():
		_light_in -= dt
		if _light_in < 0.0:
			_welcome()


func _home_lamps() -> Array:
	return game.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "door_lamp")


func _welcome() -> void:
	kept().erase("away")
	game.sim.dirty = true
	for lamp: Dictionary in _home_lamps():
		if game.sim.is_on(lamp):
			continue
		game.sim.switch(lamp)
		game.home.refresh()
		sound("lamp_on", 0.8, 0.9)
		game.buzz(0.25)
		var said := int(kept().get("said", 0))
		if said < 2 and game.hud.toast_text() == "":
			kept().said = said + 1
			say(words.home[said] % game.sentence_name() if "%s" in words.home[said] else words.home[said], 5.5)
		return
