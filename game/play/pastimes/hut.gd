extends Pastime
## Inside the hut under the sand on Long Sand. Somebody has left a candle, a sheet on the wall, and three things made of
## shells and driftwood hanging from a rail. A finger turns the one before the flame. From one side only, its shadow is a
## picture: how somebody small kept a crab in a teapot, and what came of it. It stays as it is left, and no side is wrong.
## Kept with the home: `told`, how many of the pictures have been seen, and `pot`, once the big teapot has gone home.

const UP := 340.0  ## It stands this far over the landing, where nothing else is, so that nothing has to be hidden.
const VIEW := {"yaw": 0.0, "pitch": 0.075, "distance": 6.5, "fov": 50.0, "lift": 0.0}
const STEP := TAU / 12.0  ## What a touch turns it.
const BEGINS := [5.0, -4.0, 3.0]  ## How far round each hangs at first, in those.
const NEAR := 0.17  ## This near to right, it comes the rest of the way by itself.
const HIGH := 2.02  ## How far up the ones that wait hang.
const ASIDE := [-0.62, 0.05, 0.70]
const NOTES := [0, 4, 7, 12, 16]

var words: Dictionary
var _root: Node3D
var _walls := ShaderMaterial.new()
var _hung: Array[Node3D] = []
var _moves: Array[Node3D] = []
var _shade: Array[ShaderMaterial] = []
var _pot: Node3D
var _flame: MeshInstance3D
var _halo: MeshInstance3D
var _which := 0
var _turn := 0.0
var _to := 0.0
var _speed := 0.0
var _low := 1.0  ## How far down the one before the flame has come.
var _swaps := -1
var _right := false
var _since := 0.0  ## Since it came right.
var _click := 0
var _t := 0.0
var _idle := 0.0
var _day := 1.0
var _busy := false
var _leaving := false
var _pressed := Vector2.INF
var _held := false
var _run := 0


func build() -> void:
	words = game.words.hut


func begin() -> void:
	_run += 1


func told() -> int:
	return clampi(int(kept().get("told", 0)), 0, 3)


func _has_pot() -> bool:
	return bool(kept().get("pot", false))


# --- Making it --------------------------------------------------------------------------------------------------------


func _make() -> void:
	_root = Node3D.new()
	_root.name = "hut"
	game.add_child(_root)
	var look: Look = game.look
	_walls.shader = load("res://look/shaders/hut.gdshader")
	_walls.set_shader_parameter("day", _day)
	_walls.set_shader_parameter("flame", HutModels.LAMP)
	_bare(HutModels.room(), _walls)
	var m := MeshKit.new(181)
	HutModels.things(m)
	look.put(m, _root, Vector3.ZERO, false)
	_pot = Node3D.new()
	_pot.position = HutModels.POT
	_pot.rotation.y = -0.45
	_root.add_child(_pot)
	if not _has_pot():
		var p := MeshKit.new(182)
		HutModels.big_pot(p)
		look.put(p, _pot, Vector3.ZERO, false)
	var f := MeshKit.new(183)
	f.keep_shape = true
	f.glow = 1.0
	f.ball(Vector3.ZERO, Vector3(0.026, 0.062, 0.026), Color("ffdc92"), 9, 7)
	_flame = look.put(f, _root, HutModels.LAMP, false)
	_halo = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 1.3
	_halo.mesh = card
	_halo.material_override = (load("res://play/pastimes/boathouse.gd") as GDScript)._glow()
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.position = HutModels.LAMP
	_root.add_child(_halo)
	_hung.clear()
	_moves.clear()
	_shade.clear()
	for i in 3:
		var node := Node3D.new()
		_root.add_child(node)
		look.put_mesh(HutModels.threads(i), node, Vector3.ZERO, false)
		look.put_mesh(HutModels.hanging(i, "body"), node, Vector3.ZERO, false)
		var part := look.put_mesh(HutModels.hanging(i, "moves"), node, HutModels.hangs(HutModels.PICTURES[i].at, 0.0), false)
		_hung.append(node)
		_moves.append(part)
	for what: String in ["body", "moves"]:
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/hut_shadow.gdshader")
		paint.set_shader_parameter("flame", HutModels.LAMP)
		paint.set_shader_parameter("wall", HutModels.BACK + 0.09)
		var shadow := _bare(HutModels.hanging(_which, what), paint)
		shadow.name = "shadow_" + what
		shadow.custom_aabb = AABB(Vector3(-4, -1, -3), Vector3(8, 8, 6))
		_shade.append(paint)


func _bare(mesh: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	return node


# --- In and out ---------------------------------------------------------------------------------------------------------


func enter(shore: Shore) -> void:
	if on or not may_begin(shore):
		return
	_run += 1
	var run := _run
	game.hud.close()
	game.hud.hush()
	sound("wood", 0.6, 0.8)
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
	await _wait(0.9)
	if run != _run:
		return
	var first: bool = not game.sim.seen("hut")
	game.sim.mark_seen("hut")
	say(words.first if first else (words.again if told() < 3 else words.after), 6.0)


func began() -> void:
	_day = 0.0 if game.light_now() in ["dusk", "night"] else 1.0
	_which = told() % 3
	_low = 1.0
	_swaps = -1
	_begin_turn()
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("050403")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(HutModels.ENTRY, HutModels.at, HutModels.can_walk)
	game.person.rotation.y = 0.9
	_busy = false
	_held = false
	_pressed = Vector2.INF
	look_from = VIEW.duplicate()
	look_from.at = func() -> Vector3: return _root.global_transform * Vector3(0, 1.62, -1.0)
	_place()
	game.view.cut()


func _begin_turn() -> void:
	_turn = BEGINS[_which] * STEP
	_to = _turn
	_speed = 0.0
	_right = false
	_since = 0.0
	_idle = 0.0
	_click = roundi(_turn / STEP)


func back() -> void:
	if not on or _leaving:
		return
	_leaving = true
	_busy = true
	_run += 1
	var run := _run
	sound("wood", 0.6, 0.9)
	await game._turn_page(func() -> void:
		if run == _run and on:
			leave())
	if not on and told() == 3 and not game.sim.seen("told:hut"):
		game.sim.mark_seen("told:hut")
		game.nipper.later(game.words.nipper.hut)


func ended() -> void:
	_run += 1
	_busy = false
	_leaving = false
	_held = false
	game.walker.stop()
	game.person.action = ""
	var shore: Shore = game.shore
	game.person.reparent(shore if shore else game.home, false)
	if shore:
		game.pastimes.named("prints").out_of_the_hatch()
	game.look.show_outside(true)
	game.weather.visible = true
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_hung.clear()
	_moves.clear()
	_shade.clear()
	game.view.cut()


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	_t += dt
	_idle += dt
	if _swaps >= 0:
		_change(dt)
	elif _right:
		_since += dt
		_turn = lerp_angle(_turn, 0.0, 1.0 - exp(-dt * 5.0))
	elif not _busy:
		_turns(dt)
	_place()
	if game.walker.tile == HutModels.BY_LAMP and not game.walker.is_walking() and not _busy:
		game.person.rotation.y = lerp_angle(game.person.rotation.y, PI - 0.75, 1.0 - exp(-dt * 6.0))


func _turns(dt: float) -> void:
	var was := _turn
	if _held:
		_turn = lerpf(_turn, _to, 1.0 - exp(-dt * 16.0))
		_speed = clampf((_turn - was) / maxf(dt, 0.001), -5.0, 5.0)
	else:
		if absf(_to - _turn) > 0.002:
			_turn = lerpf(_turn, _to, 1.0 - exp(-dt * 5.0))
	var click := roundi(_turn / STEP)
	if click != _click:
		_click = click
		sound("clink", 0.16, randf_range(1.2, 1.6))
		game.buzz(0.07)
	# Right from one side only. It is let go of there, so that nobody has to be exact.
	if absf(angle_difference(_turn, 0.0)) < NEAR and (not _held or absf(_speed) < 1.6):
		_comes_right()


func _place() -> void:
	for i in 3:
		var low := _low if i == _which else 0.0
		var k := smoothstep(0.0, 1.0, low)
		_hung[i].position = HutModels.HANGS + Vector3(ASIDE[i] * (1.0 - k), HIGH * (1.0 - k), 0)
		_hung[i].scale = Vector3.ONE * lerpf(0.52, 1.0, k)
		_hung[i].rotation = Vector3(0, _turn if i == _which else BEGINS[i] * STEP + 0.12 * sin(_t * 0.5 + i * 2.0), 0)
		_moves[i].rotation.z = 0.0
	var moves: float = 0.0 if game.view.still or not _right else HutModels.PICTURES[_which].by * smoothstep(0.4, 1.4, _since)
	_moves[_which].rotation.z = moves * sin(_since * (7.0 if _which == 1 else 3.6))
	_shade[0].set_shader_parameter("hung", _hung[_which].transform)
	_shade[1].set_shader_parameter("hung", _hung[_which].transform * _moves[_which].transform)
	for paint in _shade:
		paint.set_shader_parameter("shown", float(_low > 0.6))
	_flame.scale = Vector3(1, 1.0 + 0.08 * sin(_t * 9.0 + sin(_t * 13.0)), 1)


func _comes_right() -> void:
	_right = true
	_since = 0.0
	_idle = 0.0
	_held = false
	_turn = angle_difference(0.0, _turn)
	var first := _which >= told()
	if first:
		kept().told = _which + 1
		game.sim.dirty = true
		game.sound.play("found")
	game.sound.effect("note", pow(2.0, (NOTES[_which] - 5) / 12.0), 0.30)
	game.sound.effect("note", pow(2.0, (NOTES[_which + 1] - 5) / 12.0), 0.20)
	game.buzz(0.35)
	say(words.pictures[_which], 8.0)
	if first and _which == 2:
		game.save()
		var run := _run
		await _wait(8.5)
		if run == _run and _right and not game.hud.is_open():
			say(words.done, 7.0)


## Up goes this one, and the next comes down.
func _next() -> void:
	if _swaps >= 0:
		return
	_swaps = (_which + 1) % 3
	game.hud.hush()
	sound("rope", 0.45, 1.1)


func _change(dt: float) -> void:
	var fast := 9.0 if game.view.still else 1.5
	if _swaps != _which:
		_low = move_toward(_low, 0.0, dt * fast)
		if _low <= 0.0:
			_which = _swaps
			_begin_turn()
			for what: String in ["body", "moves"]:
				(_root.get_node("shadow_" + what) as MeshInstance3D).mesh = HutModels.hanging(_which, what)
	else:
		_low = move_toward(_low, 1.0, dt * fast)
		if _low >= 1.0:
			_swaps = -1
			sound("clink", 0.3, 1.1)


## By candle, whatever the hour.
func hour() -> float:
	return 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		var on_ := _root.global_transform
		for l: Array in [[HutModels.LAMP + Vector3(0.02, 0.25, -0.15), 0.95], [Vector3(0.1, 1.5, -0.9), 0.55], [HutModels.EXIT + Vector3(0.2, 0.9, 0.2), 0.8 if _day > 0.5 else 0.4]]:
			var at: Vector3 = on_ * (l[0] as Vector3)
			out.append(Vector4(at.x, at.y, at.z, l[1]))
	return out


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- Touches ----------------------------------------------------------------------------------------------------------


## Sideways, across what hangs there.
func trail() -> Dictionary:
	if _busy or _right or _swaps >= 0 or _idle < 1.0:
		return {}
	var middle: Vector2 = game.view.unproject_position(_root.global_transform * HutModels.HANGS)
	return {"id": "hut", "path": PackedVector2Array([middle + Vector2(-90, 0), middle + Vector2(90, 0)]), "any": true}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _pressed.is_finite() and not _held and event.position.distance_to(_pressed) > 12.0:
			_held = true
			if _right and _since > 0.7:
				_next()
		if _held and not _busy and _swaps < 0 and not _right:
			if game.walker.tile == HutModels.BY_POT and not game.walker.is_walking():
				game.walker.go([HutModels.BY_LAMP] as Array[Vector2i], false)
			_to += event.relative.x * 0.0125
			_idle = 0.0
		return
	if event.pressed:
		_pressed = event.position
		_held = false
		return
	var was := _pressed
	_pressed = Vector2.INF
	if _held:
		_held = false
		if not _right and _swaps < 0:  # It swings on a little, and hangs still.
			_to = _turn + clampf(_speed, -2.0, 2.0) * 0.12
		return
	if event.canceled or not was.is_finite():
		return
	_tap_at(event.position)


func _gap(p: Vector3, at: Vector2) -> float:
	return game.screen_gap(_root.global_transform * p, at)


func _tap_at(at: Vector2) -> void:
	if _busy:
		return
	_idle = 0.0
	if not _has_pot() and _gap(HutModels.POT + Vector3(0, 0.45, 0), at) < game.REACH * 1.3:
		game.walker.go([HutModels.BY_POT] as Array[Vector2i], false, _touch_pot)
		return
	if _gap(HutModels.EXIT, at) < game.REACH * 1.3 or _gap(HutModels.EXIT + Vector3(0, 1.0, 0), at) < game.REACH:
		game.walker.go([HutModels.ENTRY] as Array[Vector2i], false, back)
		return
	if _gap(game.person.position + Vector3(0, 0.7, 0), at) < 26.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	var middle := game.view.unproject_position(_root.global_transform * HutModels.HANGS) as Vector2
	if at.y > middle.y + 130.0:  # The floor.
		game.sound.play("step")
		game.walker.go([HutModels.BY_LAMP if at.x < middle.x else HutModels.BY_POT] as Array[Vector2i], false)
		return
	if _swaps >= 0:
		return
	if _right:
		if _since > 0.7:
			_next()
		return
	_to = roundf(_to / STEP) * STEP - STEP * signf(BEGINS[_which])


# --- The big teapot -----------------------------------------------------------------------------------------------------


func _touch_pot() -> void:
	if not on or _busy or _has_pot():
		return
	game.person.rotation.y = PI
	sound("place_clay", 0.5, 1.2)
	if told() < 3:
		say(words.pot, 6.0)
		_steps_back()
		return
	game.hud.open_choice(words.ask, [[words.take, _take], [words.leave, game.hud.close]])


func _take() -> void:
	game.hud.close()
	if not on or _has_pot():
		return
	kept().pot = true
	game.sim.state.bag.stored_items.append({"id": "big_teapot", "from_place": "long_sand", "skin": null})
	game.sim.dirty = true
	game.save()
	sound("place_clay", 0.7, 0.9)
	var pot := _pot
	game.into_satchel(pot, pot.hide)
	game.hud.got(words.got)
	var run := _run
	await _wait(1.2)
	if run == _run:
		say(words.taken, 7.0)
		_steps_back()


## Out of the way of the picture again.
func _steps_back() -> void:
	var run := _run
	await _wait(1.6)
	if run == _run and not _busy and not game.hud.is_open() and not game.walker.is_walking():
		game.walker.go([HutModels.BY_LAMP] as Array[Vector2i], false)
