extends Pastime
## Inside the old ferry boathouse at the end of the landing stage. It is dark and very tall. A lantern hangs on a rope, and
## a finger hauls it up. On the way its light finds chalk on the wall: somebody kept count of how high a crab had grown,
## from a bucket to where the wall stops. At the top a sail hangs over the hole it left by, and somebody looks in.
## Nothing falls: the lantern stays wherever it is left.
## Kept with the home: `told`, how many of the drawings have been lit, `seen`, once the crab has looked in, and `bucket`,
## once that has gone home.

const UP := 300.0  ## It stands this far over the landing, where nothing else is, so that nothing has to be hidden.
const VIEW := {"yaw": 0.0, "pitch": 0.07, "distance": 10.6, "fov": 50.0, "lift": 0.0}
const LOW := 0.95  ## Where the lantern can hang: the middle of its flame over the floor.
const HIGH := 7.2
const MARKS := [1.2, 3.5, 5.6]  ## How high each drawing is.
const LOOKS_IN := 6.8
const ARM := 1.15  ## One haul.
const NOTES := [0, 2, 4, 7, 9, 12, 14, 16]
const EYE := Vector3(0.05, 8.05, -4.1)

var words: Dictionary
var _root: Node3D
var _boards := ShaderMaterial.new()
var _lantern: Node3D
var _flame: MeshInstance3D
var _halo: MeshInstance3D
var _rope: MeshInstance3D
var _tail: MeshInstance3D
var _bucket: Node3D
var _chicks: Array[Node3D] = []
var _eye: Node3D
var _gaze: Node3D
var _lids: Array[Node3D] = []
var _hang := LOW  ## Where the lantern is, and where it is on its way to.
var _to := LOW
var _lit := 0.0
var _burns := false
var _drawn := 0.0
var _up := 0.0  ## How far the eye has come up.
var _wants_up := 0.0
var _shut := 0.0
var _blink_in := 2.0
var _stays := 0.0
var _swing := 0.0
var _swing_t := 0.0
var _notch := 0
var _chirp := 0.0
var _idle := 0.0
var _asked := false
var _busy := false
var _leaving := false
var _day := 1.0
var _pressed := Vector2.INF
var _held := false
var _hauls := false
var _run := 0  ## Goes up each time they come or go, so that what was under way knows to stop.


func build() -> void:
	words = game.words.boathouse


func begin() -> void:
	_run += 1
	if kept().get("seen", false):  # The game was closed in here.
		count_told("told:boathouse")


func _told() -> int:
	return clampi(int(kept().get("told", 0)), 0, 3)


func _has_bucket() -> bool:
	return bool(kept().get("bucket", false))


# --- Making it --------------------------------------------------------------------------------------------------------


func _make() -> void:
	_root = Node3D.new()
	_root.name = "boathouse"
	game.add_child(_root)
	var look: Look = game.look
	_boards.shader = load("res://look/shaders/boathouse.gdshader")
	_boards.set_shader_parameter("chalk", load("res://look/tex/river/wall.png"))
	_boards.set_shader_parameter("day", _day)
	var room := MeshInstance3D.new()
	room.mesh = BoathouseModels.room()
	room.material_override = _boards
	room.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(room)
	var m := MeshKit.new(173)
	BoathouseModels.things(m)
	look.put(m, _root, Vector3.ZERO, false)
	_lantern = Node3D.new()
	_root.add_child(_lantern)
	var l := MeshKit.new(174)
	BoathouseModels.lantern(l)
	look.put(l, _lantern, Vector3(0, 0.40, 0), false)
	var f := MeshKit.new(175)
	f.keep_shape = true
	f.glow = 1.0
	f.ball(Vector3.ZERO, Vector3(0.085, 0.14, 0.085), Color("ffd98a"), 10, 7)
	_flame = look.put(f, _lantern, Vector3.ZERO, false)
	_halo = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 3.4
	_halo.mesh = card
	_halo.material_override = _glow()
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lantern.add_child(_halo)
	var line := MeshKit.new(176)
	line.keep_shape = true
	line.stuff = "rope"
	line.tube([Vector3.ZERO, Vector3.DOWN], [0.020, 0.020], Color("d3b584"), 5, 1)
	var rope := line.mesh()
	_rope = look.put_mesh(rope, _root, BoathouseModels.ROPE, false)
	_tail = look.put_mesh(rope, _root, BoathouseModels.ROPE + Vector3(0.18, 0, 0), false)
	_tail.basis = Basis(Quaternion(Vector3.DOWN, (Vector3(-2.30, 1.0, -0.66) - _tail.position).normalized())) * Basis.from_scale(Vector3(1, (Vector3(-2.30, 1.0, -0.66) - _tail.position).length(), 1))
	_bucket = null
	if not _has_bucket():
		var b := MeshKit.new(177)
		BoathouseModels.bucket(b, 0.56)
		_bucket = look.put(b, _root, BoathouseModels.BUCKET, false)
		_bucket.rotation.y = -0.25
	_chicks.clear()
	var c := MeshKit.new(178)
	BoathouseModels.chick(c)
	var chick := c.mesh()
	for i in 2:
		_chicks.append(look.put_mesh(chick, _root, BoathouseModels.NEST + Vector3(-0.07 + 0.14 * i, 0.02, 0.02), false))
	_eye = Node3D.new()
	_root.add_child(_eye)
	_eye.scale = Vector3.ONE * 2.3
	look.put_mesh(CrabParts.white(), _eye, Vector3.ZERO, false)
	_gaze = Node3D.new()
	_eye.add_child(_gaze)
	look.put_mesh(CrabParts.iris(), _gaze, Vector3.ZERO, false)
	look.put_mesh(CrabParts.pupil(), _gaze, Vector3.ZERO, false)
	_lids.clear()
	for up: float in [1.0, -1.0]:
		_lids.append(look.put_mesh(CrabParts.lid(up), _eye, Vector3.ZERO, false))
	var s := MeshKit.new(179)
	s.keep_shape = true
	s.stuff = "crab_shell"
	s.tube([Vector3(0, -0.45, -0.1), Vector3(0.05, -1.6, -0.25), Vector3(0.1, -3.0, -0.3)], [0.34, 0.30, 0.42], Color("d8693f"), 14, 6)
	look.put(s, _eye, Vector3.ZERO, false)


static func _glow() -> StandardMaterial3D:
	var fades := GradientTexture2D.new()
	fades.width = 64
	fades.height = 64
	fades.fill = GradientTexture2D.FILL_RADIAL
	fades.fill_from = Vector2(0.5, 0.5)
	fades.fill_to = Vector2(1.0, 0.5)
	var to := Gradient.new()
	to.set_color(0, Color(0.85, 0.50, 0.20))
	to.set_color(1, Color.BLACK)
	to.add_point(0.16, Color(0.42, 0.21, 0.07))
	to.add_point(0.45, Color(0.10, 0.045, 0.012))
	fades.gradient = to
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	paint.albedo_texture = fades
	paint.no_depth_test = true
	paint.disable_fog = true
	return paint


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
	var first: bool = not game.sim.seen("boathouse")
	game.sim.mark_seen("boathouse")
	say(words.first if first else (words.again if _told() < 3 else words.after), 5.5)


func began() -> void:
	_day = 0.0 if game.light_now() in ["dusk", "night"] else 1.0
	_hang = LOW
	_to = LOW
	_burns = false
	_lit = 0.0
	_drawn = 1.0 if kept().get("seen", false) else 0.0
	_up = 0.0
	_wants_up = 0.0
	_shut = 0.0
	_stays = 0.0
	_swing = 0.0
	_idle = 0.0
	_asked = false
	_notch = 0
	_make()
	_root.global_transform = game.shore.global_transform.translated(Vector3(0, UP, 0))
	game.look.show_outside(false)
	game.weather.visible = false
	game.view.environment.background_color = Color("050403")
	game.person.reparent(_root, false)
	game.person.visible = true
	game.walker.enter(BoathouseModels.ENTRY, BoathouseModels.at, BoathouseModels.can_walk)
	game.person.rotation.y = -0.9
	_busy = false
	_held = false
	_pressed = Vector2.INF
	look_from = VIEW.duplicate()
	look_from.at = _middle
	_place(0.0)
	game.view.cut()


## The view goes up with the lantern.
func _middle() -> Vector3:
	return _root.global_transform * Vector3(0, maxf(2.75, _hang + 0.75), -1.0)


func back() -> void:
	if not on or _leaving:
		return
	_leaving = true
	_busy = true
	_run += 1
	var run := _run
	game.sound.play("step")
	await game._turn_page(func() -> void:
		if run == _run and on:
			leave())


func ended() -> void:
	_run += 1
	if kept().get("seen", false):
		count_told("told:boathouse", game.words.nipper.boathouse)
	_busy = false
	_leaving = false
	_held = false
	game.walker.stop()
	game.person.action = ""
	var shore: Shore = game.shore
	game.person.reparent(shore if shore else game.home, false)
	if shore:
		game.pastimes.named("lamps").out_of_the_door()
	game.look.show_outside(true)
	game.weather.visible = true
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_bucket = null
	_chicks.clear()
	_lids.clear()
	game.view.cut()


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not on or not is_instance_valid(_root):
		return
	var was := _hang
	_hang = lerpf(_hang, _to, 1.0 - exp(-dt * (14.0 if _held else 4.5)))
	_hauls = absf(_hang - was) > 0.12 * dt
	_lit = move_toward(_lit, float(_burns), dt / 0.5)
	if _hauls:
		_swing = minf(0.09, _swing + dt * 0.10)
		_idle = 0.0
	else:
		_swing = move_toward(_swing, 0.012, dt * 0.03)
		_idle += dt
	var notch := floori(_hang / 0.42)
	if notch != _notch:  # The wheel clicks round, a note higher each time.
		_notch = notch
		sound("rope", 0.42, randf_range(0.95, 1.1))
		game.sound.effect("note", pow(2.0, (NOTES[clampi(notch / 2 - 1, 0, 7)] - 5) / 12.0), 0.07)
		game.buzz(0.08)
	_place(dt)
	_finds(dt)
	if _burns and _hang < LOW + 0.3 and _idle > 7.0 and not _asked and not _busy:
		_asked = true
		say(words.haul, 5.5)
	if game.walker.tile == BoathouseModels.BY_ROPE and not game.walker.is_walking() and not _busy:
		game.person.rotation.y = lerp_angle(game.person.rotation.y, PI * 0.96, 1.0 - exp(-dt * 6.0))
		game.person.action = "pat" if _hauls else ""


func _place(dt: float) -> void:
	_swing_t += dt
	_lantern.position = Vector3(BoathouseModels.ROPE.x, _hang, BoathouseModels.ROPE.z)
	_lantern.rotation.z = _swing * sin(_swing_t * 2.3)
	_flame.visible = _lit > 0.0
	_flame.scale = Vector3.ONE * _lit * (1.0 + 0.07 * sin(_swing_t * 9.0 + sin(_swing_t * 13.0)))
	_halo.visible = _lit > 0.0
	_halo.scale = Vector3.ONE * maxf(0.01, _lit)
	_rope.scale = Vector3(1, BoathouseModels.ROPE.y - _hang - 0.38, 1)
	_boards.set_shader_parameter("lantern", _lantern.position)
	_boards.set_shader_parameter("lit", _lit)
	_boards.set_shader_parameter("drawn", _drawn)
	# The young swallows come up when it gets light, and want to know who it is.
	_chirp -= dt
	var near := _lit * smoothstep(1.7, 0.9, absf(_hang - BoathouseModels.NEST.y))
	for i in 2:
		var out := smoothstep(0.15 + 0.3 * i, 0.7 + 0.3 * i, near)
		_chicks[i].position.y = BoathouseModels.NEST.y + lerpf(0.05, 0.135, out) + 0.012 * sin(_swing_t * (7.0 + i)) * out
		_chicks[i].visible = out > 0.02
		_chicks[i].rotation.y = lerpf(0.0, -0.75, out) + 0.25 * sin(_swing_t * 1.3 + i * 2.0) * out
	if near > 0.75 and _chirp <= 0.0:
		_chirp = randf_range(2.2, 5.0)
		sound("chirp_bird", 0.35, randf_range(1.25, 1.45))
	# And the eye.
	_up = move_toward(_up, _wants_up, dt / 2.6)
	_eye.visible = _up > 0.0 or _drawn > 0.0
	_eye.position = EYE + Vector3(0.06 * sin(_swing_t * 0.6), -4.6 * (1.0 - smoothstep(0.0, 1.0, _up)), 0)
	_blink_in -= dt
	if _blink_in < 0.0:
		_blink_in = randf_range(2.6, 5.5)
	var blink := maxf(_shut, smoothstep(0.16, 0.0, absf(_blink_in - 0.16)))
	var at: Vector3 = _lantern.position - _eye.position
	_gaze.rotation = Vector3(clampf(-atan2(at.y, 5.0), -0.4, 0.55), clampf(atan2(at.x, 5.0), -0.5, 0.5), 0)
	_lids[0].rotation.x = lerpf(-0.85, 0.42, blink)
	_lids[1].rotation.x = lerpf(0.95, 0.42, blink)


## What the light has come to.
func _finds(dt: float) -> void:
	if _busy or not _burns or _lit < 1.0:
		return
	var told := _told()
	if told < 3 and absf(_hang - MARKS[told]) < 0.95:
		_stays += dt * (0.35 if _hauls else 1.0)
		if _stays > 0.7:
			_stays = 0.0
			kept().told = told + 1
			game.sim.dirty = true
			game.sound.play("found")
			game.buzz(0.25)
			say(words.pictures[told], 7.5)
	else:
		_stays = 0.0
	if _hang > LOOKS_IN and _wants_up == 0.0 and _told() == 3:
		_looks_in()


## It is never pulled past a drawing before that has been seen.
func _as_far_as() -> float:
	return HIGH if _told() == 3 else MARKS[_told()] + 0.8


## By lantern, whatever the hour.
func hour() -> float:
	return 0.5


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if is_instance_valid(_root):
		var on_ := _root.global_transform
		var at := on_ * (_lantern.position + Vector3(0.25, 0.0, 0.35))
		out.append(Vector4(at.x, at.y, at.z, 1.25 * _lit))
		at = on_ * (BoathouseModels.EXIT + Vector3(-0.5, 0.6, 0.3))
		out.append(Vector4(at.x, at.y, at.z, 0.75))
		at = on_ * Vector3(0.3, 8.2, -1.6)
		out.append(Vector4(at.x, at.y, at.z, 1.3 * _drawn))
	return out


# --- Somebody looks in ----------------------------------------------------------------------------------------------------


func _looks_in() -> void:
	_busy = true
	_held = false
	var run := _run
	var first: bool = not kept().get("seen", false)
	_to = HIGH
	_wants_up = 0.001
	game.hud.hush()
	if _drawn < 1.0:
		await pause(0.7)
		if run != _run:
			return
		sound("cloth", 0.8, 0.7)
		sound("rope", 0.6, 0.8)
		game.buzz(0.3)
		var pulls := create_tween()
		pulls.tween_property(self, "_drawn", 1.0, 0.6 if game.view.still else 2.4)
		await pause(2.6)
		if run != _run:
			return
	_shut = 0.0
	_blink_in = 4.4
	_wants_up = 1.0
	sound("rumble", 0.35, 0.7)
	game.buzz(0.35)
	await pause(3.0)
	if run != _run:
		return
	game.sound.play("crab")
	game.buzz(0.5)
	kept().seen = true
	game.sim.dirty = true
	say((words.looks if first else words.looks_again) % game.sentence_name(), 7.0)
	if first:
		game.save()
	await pause(1.3)
	if run != _run:
		return
	for i in 5:
		game.sound.effect("note", pow(2.0, ([0, 4, 7, 12, 16][i] - 5) / 12.0), 0.20)
		await pause(0.22)
		if run != _run:
			return
	_busy = false
	if first:
		await pause(6.5)
		if run == _run and not _busy:
			say(words.done, 5.5)


# --- Touches ----------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if _busy or _told() >= MARKS.size():
		return {}
	return step_of("haul", Callable(), {"after": 2.0}) if _burns else step_of("light", Callable(), {"after": 5.0})


func touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if _pressed.is_finite() and not _held and event.position.distance_to(_pressed) > 14.0:
			_held = true
		if _held and _burns and not _busy:
			var metres: float = 2.0 * 9.4 * tan(deg_to_rad(VIEW.fov) * 0.5) / game.view.get_viewport().get_visible_rect().size.y
			_to = clampf(_to - event.relative.y * metres * 1.25, LOW, _as_far_as())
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
		if not _burns and not event.canceled and not _busy:  # They would haul it up in the dark.
			_to_the_rope(_light)
		return
	if event.canceled or not was.is_finite():
		return
	_tap_at(event.position)


func _tap_at(at: Vector2) -> void:
	if _busy:
		return
	_idle = 0.0
	if _wants_up >= 1.0 and gap_in(_root, _eye.position, at) < 90.0:
		_blink_in = 0.32
		game.sound.play("crab")
		game.buzz(0.3)
		return
	if gap_in(_root, _lantern.position, at) < game.REACH * 1.4:
		_to_the_rope(_haul if _burns else _light)
		return
	if _bucket and gap_in(_root, BoathouseModels.BUCKET + Vector3(0, 0.3, 0), at) < game.REACH * 1.3:
		game.walker.go([BoathouseModels.BY_BUCKET] as Array[Vector2i], false, _touch_bucket)
		return
	if gap_in(_root, BoathouseModels.EXIT, at) < game.REACH * 1.3:
		game.walker.go([BoathouseModels.ENTRY] as Array[Vector2i], false, back)
		return
	if gap_in(_root, game.person.position + Vector3(0, 0.7, 0), at) < 26.0:
		game.sound.play("tap")
		game.person.play("wave")
		return
	if gap_in(_root, BoathouseModels.NEST + Vector3(0, 0.1, 0), at) < game.REACH and _lit * smoothstep(1.7, 0.9, absf(_hang - BoathouseModels.NEST.y)) > 0.5:
		sound("chirp_bird", 0.5, 1.35)
		say(words.nest, 5.0)
		return
	var hit := _on_wall(at)
	if hit.y > 1.9 or hit.y > 0.3 and absf(hit.x) < 1.3:
		if _burns:
			for i in _told():
				if absf(hit.y - MARKS[i]) < 1.1 and absf(_hang - MARKS[i]) < 1.8:
					say(words.pictures[i], 7.5)
					sound("knock", 0.3, 1.1)
					return
			_to_the_rope(_haul)
		else:
			sound("knock", 0.4, 0.8)
			say(words.dark, 5.0)
		return
	var on_floor := _under(at)
	if on_floor.is_finite():
		var best := Vector2i(99, 0)
		var least := 1.4
		for x in range(-2, 3):
			for y in range(-1, 3):
				var t := Vector2i(x, y)
				var gap := on_floor.distance_to(BoathouseModels.at(t))
				if gap < least and BoathouseModels.can_walk(t):
					least = gap
					best = t
		if best.x < 99:
			game.sound.play("step")
			game.walker.go([best] as Array[Vector2i], false)


func _ray(at: Vector2) -> Array:
	var inv := _root.global_transform.affine_inverse()
	return [inv * game.view.project_ray_origin(at), inv.basis * game.view.project_ray_normal(at)]


func _on_wall(at: Vector2) -> Vector3:
	var ray := _ray(at)
	return ray[0] + ray[1] * ((BoathouseModels.BACK - ray[0].z) / minf(ray[1].z, -0.01))


func _under(at: Vector2) -> Vector3:
	var ray := _ray(at)
	if ray[1].y > -0.005:
		return Vector3.INF
	return ray[0] + ray[1] * (-ray[0].y / ray[1].y)


func _to_the_rope(then: Callable) -> void:
	var run := _run
	if game.walker.tile == BoathouseModels.BY_ROPE and not game.walker.is_walking():
		then.call()
		return
	game.walker.go([BoathouseModels.BY_ROPE] as Array[Vector2i], false, func() -> void:
		if run == _run and on and not _busy:
			then.call())


func _light() -> void:
	if _burns:
		return
	_burns = true
	_swing = 0.05
	sound("match", 0.6, 1.0)
	sound("lamp_on", 0.7, 0.9)
	game.buzz(0.2)


## A touch on it does as well as a drag: one arm's length, and from the very top all the way down again.
func _haul() -> void:
	_to = LOW if _to > HIGH - 0.2 else minf(_as_far_as(), _to + ARM)


# --- The bucket ----------------------------------------------------------------------------------------------------------


func _touch_bucket() -> void:
	if not on or _busy or _bucket == null:
		return
	game.person.rotation.y = 2.5
	sound("knock", 0.4, 1.3)
	if _told() < 3:
		say(words.bucket, 5.0)
		return
	game.hud.open_choice(words.ask, [[words.take, _take], [words.leave, game.hud.close]])


func _take() -> void:
	game.hud.close()
	if not on or _bucket == null or _has_bucket():
		return
	kept().bucket = true
	game.sim.state.bag.stored_items.append({"id": "ferry_bucket", "from_place": "river_mouth", "skin": null})
	game.sim.dirty = true
	game.save()
	sound("place", 0.6, 0.9)
	var bucket := _bucket
	_bucket = null
	game.into_satchel(bucket, bucket.hide)
	game.hud.got(words.got)
	var run := _run
	await pause(1.2)
	if run == _run:
		say(words.taken, 6.0)
