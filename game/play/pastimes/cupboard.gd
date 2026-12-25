extends Pastime
## The cupboard under Nell's stairs. There is a round box in it, bigger than any hat, with a picture on the front. A touch, or
## a finger that lifts the lid, and there is another inside, and another in that: every home the crab had, going back, until
## the last is the size of a cup. Nothing is put away again by anybody but Nell.
## Kept with the home: `open`, how many of the boxes have been opened, and `cup`, once that has gone out to her.

const UP := 380.0  ## It stands this far over the cove, where nothing else is.
const NOTES := [16, 14, 12, 9, 7, 4, 0]
const SECONDS := 1.9
const COUNT := 6
const LANTERN := Vector3(-1.12, 2.36, 0.0)

var words: Dictionary
var _root: Node3D
var _paint := ShaderMaterial.new()
var _pictured := ShaderMaterial.new()
var _boxes: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _tissue: Node3D
var _cup: Node3D
var _flame: MeshInstance3D
var _opened := 0
var _t := -1.0  ## Seconds into opening the one on top, or below 0.
var _peek := 0.0  ## How far a finger has lifted its lid.
var _peeks := 0.0
var _shine := 0.0
var _close := 0.0
var _time := 0.0
var _idle := 0.0
var _asked := false
var _busy := false
var _leaving := false
var _looks_in := false
var _day := 1.0
var _pressed := Vector2.INF
var _run := 0


func build() -> void:
	words = game.words.cupboard


func begin() -> void:
	_run += 1


func _has_cup() -> bool:
	return bool(kept().get("cup", false))


# --- Making it ------------------------------------------------------------------------------------------------------------


func _put(m: MeshKit, parent: Node3D) -> MeshInstance3D:
	return _put_mesh(m.mesh(), parent, _paint)


func _put_mesh(mesh: Mesh, parent: Node3D, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _make() -> void:
	_root = Node3D.new()
	_root.name = "cupboard"
	game.add_child(_root)
	for paint: ShaderMaterial in [_paint, _pictured]:
		paint.shader = load("res://look/shaders/cupboard.gdshader")
		paint.set_shader_parameter("day", _day)
		paint.set_shader_parameter("lantern", LANTERN)
	_pictured.set_shader_parameter("pictures", load("res://look/tex/cove/boxes.png"))
	_pictured.set_shader_parameter("pictured", 1.0)
	var room := MeshKit.new(191)
	CupboardModels.room(room)
	_put(room, _root)
	var f := MeshKit.new(192)
	f.keep_shape = true
	f.glow = 1.0
	f.ball(Vector3.ZERO, Vector3(0.075, 0.12, 0.075), Color("ffd98a"), 10, 7)
	_flame = game.look.put(f, _root, LANTERN, false)
	_boxes.clear()
	_lids.clear()
	for i in COUNT:
		var node := Node3D.new()
		_root.add_child(node)
		var b := MeshKit.new(193)
		CupboardModels.box(b, i)
		_put(b, node)
		_put_mesh(CupboardModels.picture(i), node, _pictured)
		_boxes.append(node)
		var l := MeshKit.new(194)
		CupboardModels.lid(l, i)
		_lids.append(_put(l, _root))
	_tissue = Node3D.new()
	_root.add_child(_tissue)
	var p := MeshKit.new(195)
	CupboardModels.tissue(p)
	_put(p, _tissue)
	var c := MeshKit.new(196)
	CupboardModels.cup(c, CupboardModels.CUP)
	_cup = _put(c, _root)


# --- In and out -------------------------------------------------------------------------------------------------------------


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
		if run == _run and game.shore == shore and not on:
			start())
	if run != _run or not on:
		if run == _run and game.mode == game.Mode.MOVING:
			game.set_mode(game.Mode.SHORE if game.shore else game.Mode.HOME)
		return
	game.sim.mark_seen("cupboard")
	say(words.first if _opened == 0 else (words.again if not _has_cup() else words.after), 5.5)


func began() -> void:
	_day = 0.0 if game.light_now() in ["dusk", "night"] else 1.0
	_opened = clampi(int(kept().get("open", 0)), 0, COUNT)
	_t = -1.0
	_peek = 0.0
	_peeks = 0.0
	_shine = float(_opened == COUNT and not _has_cup())
	_idle = 0.0
	_asked = false
	_busy = false
	_looks_in = false
	_pressed = Vector2.INF
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	for paint: ShaderMaterial in [_paint, _pictured]:
		paint.set_shader_parameter("to_room", _root.global_transform.affine_inverse())
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("050403")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(CupboardModels.ENTRY, CupboardModels.at, CupboardModels.can_walk)
	game.person.rotation.y = -2.0
	_look_at_all()
	_place()
	game.view.cut()


func back() -> void:
	if not on or _leaving:
		return
	_leaving = true
	_busy = true
	_run += 1
	var run := _run
	game.hud.close()
	game.sound.play("step")
	await game._turn_page(func() -> void:
		if run == _run and on:
			leave())
	if not on and _has_cup() and Cove.is_waiting(game.sim):
		game.nipper.later(game.words.nipper.cup_found)


func ended() -> void:
	_run += 1
	_busy = false
	_leaving = false
	game.walker.stop()
	game.person.action = ""
	var shore: Shore = game.shore
	game.person.reparent(shore if shore else game.home, false)
	if shore:
		game.walker.enter(shore.spot("cupboard"), shore.at, shore.can_walk)
		game.person.rotation.y = PI
	game.look.show_outside(true)
	game.weather.visible = true
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_boxes.clear()
	_lids.clear()
	game.view.cut()


# --- The view -----------------------------------------------------------------------------------------------------------------


func _look_at_all() -> void:
	look_from = {"at": func() -> Vector3: return _root.global_transform * Vector3(-0.02, 1.12 + 0.36 * _top(_opened) / 2.2, 0.0), "yaw": 0.0, "pitch": 0.13, "distance": 6.3, "fov": 46.0, "lift": 0.0}


func _look_at_cup() -> void:
	look_from = {"at": func() -> Vector3: return _root.global_transform * (_cup.position + Vector3(0, 0.06, 0)), "yaw": 0.12, "pitch": 1.02, "distance": 1.15, "fov": 40.0, "lift": 0.0}


# --- Every frame ----------------------------------------------------------------------------------------------------------------


## How high the tower is with this many opened: each stands on the lid of the one it came out of.
func _top(opened: int) -> float:
	var y := 0.0
	for i in opened:
		y += CupboardModels.BOXES[i].y + 0.02
	return y


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	_time += dt
	_idle += dt
	_peek = lerpf(_peek, _peeks, 1.0 - exp(-dt * 12.0))
	if _t >= 0.0:
		_t += dt / (0.35 if game.view.still else 1.0)
		if _t >= SECONDS:
			_is_open()
	_close = move_toward(_close, float(_looks_in), dt)
	_shine = move_toward(_shine, float(_opened == COUNT and not _has_cup()), dt / 1.6)
	if _opened == 0 and _idle > 8.0 and not _asked and not _busy:
		_asked = true
		say(words.lift, 5.0)
	_place()


func _place() -> void:
	var tower: Vector3 = CupboardModels.TOWER
	_flame.scale = Vector3.ONE * (1.0 + 0.06 * sin(_time * 9.0 + sin(_time * 13.0)))
	var opening := _t >= 0.0
	var up := smoothstep(0.25, 1.05, _t) if opening else 0.0  # What is inside comes up,
	var aside := smoothstep(0.0, 0.55, _t) * (1.0 - smoothstep(0.95, 1.45, _t)) if opening else 0.0  # and the lid makes way for it.
	var down := smoothstep(1.30, 1.75, _t) if opening else 0.0
	for i in COUNT:
		var base := _top(i)
		var shown := i <= _opened or opening and i == _opened + 1
		_boxes[i].visible = shown
		_lids[i].visible = shown
		var foot := tower + Vector3(0, base, 0)
		var turn := 0.10 * sin(i * 2.1)
		if opening and i == _opened + 1:
			foot.y = _top(_opened) + 0.03 + (base + 0.34 - _top(_opened) - 0.03) * up - 0.34 * down
			turn += (1.0 - up) * 0.9
		_boxes[i].position = foot
		_boxes[i].rotation.y = turn
		var lid := foot + Vector3(0, CupboardModels.BOXES[i].y, 0)
		var lean := 0.0
		if i == _opened:
			var r: float = CupboardModels.BOXES[i].x
			lid += Vector3(-(r * 1.7 + 0.15) * aside, 0.42 * sin(PI * clampf(_t / 1.45, 0.0, 1.0)) if opening else 0.0, 0.25 * aside)
			lean = 0.7 * aside
			if not opening:
				lid += Vector3(0, 0.10 * _peek, 0)
				lean = -0.42 * _peek
		_lids[i].position = lid
		_lids[i].rotation = Vector3(lean * 0.6, turn, lean)
	# The last has only paper in it, and a cup.
	var top := _top(COUNT)
	var inside := _top(COUNT - 1) + 0.03
	var last := opening and _opened == COUNT - 1
	_tissue.visible = _opened == COUNT or last
	_cup.visible = (_opened == COUNT or last) and not _has_cup()
	var k := up if last else 1.0
	var settle := down if last else 1.0
	_tissue.position = tower + Vector3(0, lerpf(inside, top + 0.24, k) - 0.24 * settle * k, 0)
	_tissue.scale = Vector3.ONE * lerpf(0.7, 1.15, k)
	_cup.position = _tissue.position + Vector3(0, 0.035, 0)
	_cup.rotation.y = -0.5 + (1.0 - k) * 1.4
	var at := _cup.position + Vector3(0.10, 0.35, 0.25)
	for paint: ShaderMaterial in [_paint, _pictured]:
		paint.set_shader_parameter("shine", Vector4(at.x, at.y, at.z, _shine * lerpf(1.0, 0.0, _close) * (0.92 + 0.08 * sin(_time * 1.7))))


func hour() -> float:
	return 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		for p: Vector4 in [Vector4(LANTERN.x, LANTERN.y, LANTERN.z + 0.5, 1.1), Vector4(1.5, 1.1, 1.3, 0.75)]:
			var at := _root.global_transform * Vector3(p.x, p.y, p.z)
			out.append(Vector4(at.x, at.y, at.z, p.w))
	return out


# --- Touches ----------------------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	return step_of("lift", _open_next, {"after": 1.0}) if _can_open() else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _pressed.is_finite() and _can_open():
			_peeks = clampf((_pressed.y - event.position.y - 10.0) / 90.0, 0.0, 1.0)
		return
	if event.pressed:
		_pressed = event.position
		return
	var was := _pressed
	_pressed = Vector2.INF
	var lifted := _peeks
	_peeks = 0.0
	if event.canceled or not was.is_finite() or _busy or _t >= 0.0:
		return
	if lifted > 0.45:
		_open_next()
	elif was.distance_to(event.position) <= game.TAP_SLIP:
		_tap_at(event.position)


func _can_open() -> bool:
	return _opened < COUNT and _t < 0.0 and not _busy


## Which box is under a finger, or -1.
func _box_at(at: Vector2) -> int:
	var found := -1
	var best: float = game.REACH * 0.7
	for i in mini(_opened, COUNT - 1) + 1:
		var size: Vector2 = CupboardModels.BOXES[i]
		var middle := CupboardModels.TOWER + Vector3(0, _top(i) + size.y * 0.5, size.x)
		var half: Vector2 = game.view.unproject_position(_root.global_transform * (middle + Vector3(size.x, -size.y * 0.5, 0))) - game.view.unproject_position(_root.global_transform * middle)
		var off: Vector2 = (at - game.view.unproject_position(_root.global_transform * middle)).abs() - half.abs()
		var gap := Vector2(maxf(off.x, 0.0), maxf(off.y, 0.0)).length()
		if gap < best:
			best = gap
			found = i
	return found


func _tap_at(at: Vector2) -> void:
	_idle = 0.0
	if _opened == COUNT and not _has_cup() and gap_in(_root, _cup.position + Vector3(0, 0.1, 0), at) < game.REACH * 1.4:
		_touch_cup()
		return
	var box := _box_at(at)
	if box >= 0:
		if box == _opened:
			_open_next()
		else:  # One that is open already says again what is on it.
			sound("lid", 0.4, 1.0 + 0.08 * box)
			say(words.pictures[box], 6.0)
		return
	if gap_in(_root, CupboardModels.EXIT, at) < game.REACH * 1.3:
		back()
		return
	if gap_in(_root, game.person.position + Vector3(0, 0.7, 0), at) < 34.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	if gap_in(_root, Vector3(1.10, 1.5, -1.16), at) < game.REACH:
		sound("cloth", 0.5, 1.1)
		say(words.sock, 4.5)


## The person steps up to the boxes the first time.
func _open_next() -> void:
	if not _can_open():
		return
	if game.walker.tile != CupboardModels.BY_BOXES:
		_busy = true
		var run := _run
		game.walker.go([CupboardModels.BY_BOXES] as Array[Vector2i], false, func() -> void:
			if run == _run and on:
				_busy = false
				_open_next())
		return
	game.person.rotation.y = -1.5
	_t = 0.0
	_idle = 0.0
	sound("lid", 0.7, 0.8 + 0.09 * _opened)
	sound("creak", 0.18, 1.6)
	game.buzz(0.15)
	game.hud.hush()


func _is_open() -> void:
	_t = -1.0
	_opened += 1
	kept().open = _opened
	game.sim.dirty = true
	sound("place_clay" if _opened == COUNT else "lid", 0.6, 1.15)
	game.sound.effect("note", pow(2.0, (NOTES[COUNT - _opened] - 5) / 12.0), 0.30)
	game.buzz(0.22)
	if _opened < COUNT:
		say(words.pictures[_opened], 7.0)
		return
	_finds_it()


func _finds_it() -> void:
	_busy = true
	var run := _run
	game.save()
	for n: int in [0, 4, 7, 12, 16]:
		game.sound.effect("note", pow(2.0, (n - 5) / 12.0), 0.20)
		await get_tree().create_timer(0.24).timeout
		if run != _run:
			return
	game.sound.play("found")
	say(words.cup, 5.5)
	_busy = false


## Close to, from above, where the scratches in the bottom can be seen.
func _touch_cup() -> void:
	_busy = true
	var run := _run
	sound("cup", 0.6, 1.1)
	game.buzz(0.12)
	_look_at_cup()
	say(words.scratch, 6.5)
	await get_tree().create_timer(3.6).timeout
	if run != _run:
		return
	_busy = false
	game.hud.open_choice(words.ask, [[words.take, _take], [words.leave, _not_yet]], _not_yet)


func _not_yet() -> void:
	game.hud.close()
	if on:
		_look_at_all()


func _take() -> void:
	game.hud.close()
	if not on or _has_cup() or not is_instance_valid(_cup):
		return
	kept().cup = true
	game.sim.mark_seen("cup_found")
	Cove.stand_nell(game.shore, game.sim)
	game.save()
	sound("cup", 0.6, 0.9)
	_look_at_all()
	_busy = true
	var run := _run
	await get_tree().create_timer(1.2).timeout
	if run == _run and on:
		_busy = false
		back()
