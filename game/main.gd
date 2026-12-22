extends Node3D
## Runs the game: loads or starts a home, keeps the scene matching the rules, and turns touches into actions.
## The rules are in core/sim.gd. How things look is in look/ and world/. Menus are in ui/hud.gd.

const TAP_TIME := 450  ## Milliseconds.
const TAP_SLIP := 14.0  ## Points a finger may slide and still be a tap.
const REACH := 32.0  ## How near a tap must be to a thing, in points.

enum Mode { LOADING, WAKING, HOME, CRAB, LOOKING, PLACING, SHORE, MOVING }

var clock := GameClock.new()
var content := Content.new()
var sim := Sim.new(content)
var save_file := SaveFile.new()
var words: Dictionary
var mode := Mode.LOADING
var look := Look.new()
var view := View.new()
var island := Island.new()
var crab := CrabModel.new()
var home := Home.new()
var shore: Shore
var person := PersonModel.new()
var walker := Walker.new(person)
var hud := Hud.new()
var sound := Sound.new()

var light_override := ""  ## Set by the hammock, for looks only, until the game is closed.
var _time := 0.0
var _tick_in := 0.0
var _save_in := 0.0
var _touch_from := Vector2.ZERO
var _touch_at := 0
var _touches := {}
var _slid := 0.0
var _pair := []  ## Where two fingers last were: middle, distance apart, angle.
var _pair_moved := false
var _twisted := 0.0
var _pinched := 0.0
var _placing := {}
var _page := 1.0
var _page_to := 0.0
var _approach := 0.0  ## Metres left of the first walk in to Long Sand.
var _whale: MeshInstance3D
var _whale_t := -1.0
var _whale_yaw := 0.0
var _glint: MeshInstance3D
var _drops: Array[MeshInstance3D] = []
var _drop_t := -1.0
var _drop_to := Vector3.ZERO
var _idle := 0.0
var _woken := false  ## The first tap has been made.
var _shake := 0.0
var _bridge: JavaScriptObject
var _bridge_calls := []


func _ready() -> void:
	words = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	add_child(look)
	look.stage.add_child(view)
	view.environment = Look.environment()
	view.near = 0.5
	view.far = 1200.0
	add_child(hud)
	add_child(sound)
	hud.show_bar("none")
	hud.pressed.connect(_on_hud)
	sim.happened.connect(_on_happened)
	_connect_page()
	await _build()
	_start()


func _build() -> void:
	look.light_scene(12.0, view, 30.0, 0.0)
	hud.thumbs = await Thumbs.make(look, content, self)
	add_child(island)
	island.build(look)
	await get_tree().process_frame
	add_child(crab)
	crab.build(look)
	_whale = CreatureModels.whale(look)
	_whale.visible = false
	look.set_far(_whale)
	add_child(_whale)
	person.build(look)
	person.scale = Vector3.ONE * 0.95
	var star := MeshKit.new(1)
	for i in 4:
		var a := i * PI * 0.5
		star.quad(Vector3(cos(a), sin(a), 0) * 0.17, Vector3(cos(a + 0.785), sin(a + 0.785), 0) * 0.045, Vector3.ZERO, Vector3(cos(a - 0.785), sin(a - 0.785), 0) * 0.045, Color(1.3, 1.25, 1.0), Vector3(0, 0, -5))
	_glint = look.put(star, self, Vector3.ZERO, false)
	var bright := StandardMaterial3D.new()
	bright.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bright.albedo_color = Color(1.0, 0.98, 0.82)
	bright.cull_mode = BaseMaterial3D.CULL_DISABLED
	bright.no_depth_test = true
	_glint.material_override = bright
	_glint.visible = false
	for i in 10:
		var drop := MeshKit.new(i)
		drop.ball(Vector3.ZERO, 0.05, Color("cdeef4"), 6, 4)
		_drops.append(look.put(drop, self, Vector3.ZERO, false))
		_drops[-1].visible = false
	await get_tree().process_frame


func _start() -> void:
	var now := clock.now()
	var saved := save_file.read()
	var news := ""
	if saved.is_empty():
		sim.start_new(now)
	else:
		news = _news_since(saved, func() -> void: sim.resume(saved, now))
	_build_home()
	var pose := _crab_pose()
	crab.jump_to(pose[0], pose[1])
	view.cut()
	if not sim.seen("water"):
		_wake_up()
	else:
		_set_mode(Mode.HOME)
		if news != "":
			hud.say(news, 6.0)
	_page_to = 0.0
	if _bridge:
		_bridge.shellboundReady()


func _build_home() -> void:
	person.get_parent().remove_child(person) if person.get_parent() else null
	for old in crab.back.get_children():
		old.free()
	home = Home.new()
	crab.back.add_child(home)
	home.build(look, sim)
	home.show_animals()
	home.add_child(person)
	walker.enter(_free_tile_near(Vector2i(5, 5)), home.tile_middle, _open_at_home)


func _wake_up() -> void:
	_woken = false
	mode = Mode.WAKING
	_approach = 30.0
	crab.sit = 1.0
	crab.drowsy = true
	var pose := _crab_pose()
	crab.jump_to(pose[0], pose[1])
	walker.enter(Vector2i(4, 3), home.tile_middle, _open_at_home)
	person.rotation.y = 0.9
	person.action = "lie"
	person.position.y += 0.18
	view.shot = "wake"
	view.cut()
	hud.show_bar("none")


## What changed while the player was away. One thing only, however long it was.
func _news_since(before: Dictionary, bring_up_to_date: Callable) -> String:
	var place: String = before.crab.place
	var steps := {}
	for id: String in before.creatures:
		steps[id] = before.creatures[id].step
	var grown := 0
	for plant: Dictionary in before.home.plants:
		grown += int(sim.content.plants.has(plant.id) and int(plant.stage) >= 2)
	bring_up_to_date.call()
	for id: String in sim.state.creatures:
		if content.creatures.has(id) and sim.state.creatures[id].step != steps.get(id, ""):
			return words.creatures_home[id][sim.state.creatures[id].step]
	if sim.is_walking():
		return "%s is walking to %s." % [_crab_name(), content.name_of(sim.state.crab.next_place)]
	if sim.state.crab.place != place:
		return "%s has brought you to %s." % [_crab_name(), content.name_of(sim.state.crab.place)]
	var grown_now := 0
	for plant: Dictionary in sim.state.home.plants:
		grown_now += int(sim.is_grown(plant))
	if grown_now > grown:
		return "Something has come up while you were out."
	return ""


func _crab_name() -> String:
	return sim.state.crab.name if sim.state.crab.name != "" else "The crab"


func version_text() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version")
	# The build scripts write build.txt. It is absent when running from the editor.
	var build := FileAccess.get_file_as_string("res://build.txt").strip_edges() if FileAccess.file_exists("res://build.txt") else "dev"
	return "Version %s (%s)" % [version, build]


# --- Every frame ----------------------------------------------------------------------------------------------


func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_time += dt
	if _pair_moved:
		_pair_moved = false
		if _touches.size() == 2 and mode not in [Mode.LOADING, Mode.MOVING]:
			_two_fingers()
	_page = move_toward(_page, _page_to, dt * 1.7)
	look.set_page(_page)
	if mode == Mode.LOADING:
		return
	_tick_in -= dt
	_save_in -= dt
	if _tick_in <= 0.0:
		_tick_in = 1.0
		_tick()
	if sim.dirty and _save_in <= 0.0:
		save()
	_move_crab(dt)
	walker.step(dt)
	_aim_view(dt)
	var hour := Look.hour_of(light_override) if light_override != "" else clock.local_hour()
	look.light_scene(hour, view, view.focus_distance, view.light_yaw)
	look.set_lamps(_lamps())
	var here := person.global_position
	var eyes := crab.eyes_position()
	look.keep_crisp([Vector4(here.x, here.y + 0.8, here.z, 6.0), Vector4(eyes.x, eyes.y, eyes.z, 3.0)], view)
	var night := light_now() in ["dusk", "night"]
	home.animate(_time, dt, person.position, night, crab_is_moving())
	if shore:
		shore.animate(_time, dt, person.position)
	_animate_whale(dt)
	_animate_drops(dt)
	_guide(dt)
	sound.set_scene(shore.place if shore else "sea", light_now(), crab_is_moving())


func light_now() -> String:
	return light_override if light_override != "" else GameClock.light_at(clock.local_hour())


func crab_is_moving() -> bool:
	return sim.is_walking() or (_approach > 0.0 and crab.sit == 0.0)


func _tick() -> void:
	var now := clock.now()
	if now - sim.state.last_seen_utc > 120.0:
		_come_back(now)
		return
	sim.tick(now)
	home.refresh()


## The phone was put away with the game still open.
func _come_back(now: float) -> void:
	var state := sim.state
	light_override = ""
	if mode == Mode.WAKING:
		sim.resume(state, now)
		return
	var news := _news_since(state.duplicate(true), func() -> void: sim.resume(state, now))
	if shore:
		_leave_shore_now()
	hud.close()
	home.hide_ghost()
	home.refresh()
	home.show_animals()
	var pose := _crab_pose()
	crab.jump_to(pose[0], pose[1])
	view.cut()
	_set_mode(Mode.HOME)
	if news != "":
		hud.say(news, 6.0)


func _crab_pose() -> Array:
	var c: Dictionary = sim.state.crab
	if _approach > 0.0:
		var a := Island.angle_of("long_sand") - _approach / Island.DOCK_AT
		return [Vector3(sin(a), 0, cos(a)) * Island.DOCK_AT, a + PI * 0.5]
	return Island.crab_pose(c.place, c.next_place if sim.is_walking() else "", sim.walk_progress(clock.now()))


func _move_crab(dt: float) -> void:
	if _approach > 0.0 and crab.sit == 0.0 and mode != Mode.WAKING:
		_approach = maxf(0.0, _approach - dt * 1.5 * clampf(_approach / 4.0, 0.25, 1.0))
		if _approach == 0.0:
			hud.say(words.arrive.long_sand)
	var pose := _crab_pose()
	var now := clock.now()
	var next: Variant = sim.state.crab.next_place
	var resting := not crab_is_moving()
	crab.lean = 0.0
	if resting and next != null and mode != Mode.WAKING:
		var ahead := wrapf(Island.angle_of(next) - Island.angle_of(sim.state.crab.place), -PI, PI) > 0.0
		crab.lean = 0.05 if ahead else -0.20
		if fmod(_time, 16.0) < 6.0 and mode != Mode.CRAB:
			crab.look_at_point(Island.landing(next).origin, 0.2)
	if mode != Mode.WAKING:
		var asleep: bool = resting and not sim.is_standing(now) and (now < sim.state.crab.rest_until_utc or light_now() == "night")
		crab.drowsy = asleep and mode != Mode.CRAB
		crab.sit = 0.35 if crab.drowsy and _approach <= 0.0 else 0.0
		crab.peek = 0.0 if mode in [Mode.LOOKING, Mode.SHORE] else (1.0 if mode == Mode.CRAB else 0.8)
	if mode == Mode.CRAB or (walker.is_walking() and mode == Mode.HOME and fmod(_time, 9.0) < 4.0):
		crab.look_at_point(person.global_position + Vector3(0, 1, 0), 0.3)
	crab.step(dt, pose[0], pose[1])
	look.water.set_shader_parameter("feet", crab.feet())
	look.water.set_shader_parameter("crab", Vector2(crab.position.x, crab.position.z))


func _aim_view(dt: float) -> void:
	var base := Transform3D(Basis(Vector3.UP, crab.yaw()), Vector3(crab.position.x, 0, crab.position.z))
	if walker.is_walking():  # Setting off brings the player back to the middle.
		view.slide = view.slide.lerp(Vector3.ZERO, 1.0 - exp(-dt * 2.5))
	view.keep_out = Vector4(crab.position.x, 6.0, crab.position.z, 9.5) if mode == Mode.SHORE else Vector4.ZERO
	match mode:
		Mode.SHORE:
			view.follow(dt, shore.rotation.y, shore.transform * (person.position + Vector3(0, 0.9, 0)))
		Mode.LOOKING:
			if _touches.is_empty():
				view.turn += dt * 0.012
			view.follow(dt, crab.yaw(), base * Vector3(0, 7.5, 0))
		Mode.CRAB:
			view.follow(dt, crab.yaw(), base * Vector3(0, 8.6, 6.5))
		Mode.WAKING:
			view.follow(dt, crab.yaw(), base * Vector3(-0.2, 9.9, 1.4))
		_:
			# Between the player and the middle of their terrace, and all the way to the player when close.
			var level := sim.terrace_of(walker.tile)
			var r: Rect2i = Content.TERRACE_RECTS.get(level, Content.TERRACE_RECTS.terrace_1)
			var there := person.global_position
			if person.get_parent() == home:
				var middle := home.to_global((home.tile_middle(r.position) + home.tile_middle(r.end - Vector2i.ONE)) * 0.5)
				there = middle.lerp(there, clampf(1.5 - view.zoom, 0.5, 1.0))
			view.follow(dt, crab.yaw(), there + Vector3(0, 0.4, 0))
	look.keep_clear(view.position, shore.transform * (person.position + Vector3(0, 0.7, 0)) if shore else Vector3.ZERO, mode == Mode.SHORE)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - dt)
		view.position += Vector3(sin(_time * 31.0), sin(_time * 37.0 + 1.0), 0) * 0.07 * minf(_shake, 1.0)


func _lamps() -> Array[Vector4]:
	var out := home.lamps()
	if shore and shore.place == "river_mouth" and sim.state.choices.get("c_lamp") == "lit":
		var p := shore.transform * shore.lamp_position()
		out.append(Vector4(p.x, p.y, p.z, 1.6))
	if shore and shore.place == "washing_cove":
		for t: Vector2i in [Vector2i(2, 7), Vector2i(12, 8), Vector2i(8, 15)]:
			var p := shore.transform * (shore.at(t) + Vector3(0, 1.0, 0))
			out.append(Vector4(p.x, p.y, p.z, 0.7))
	var from := view.position
	out.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		return from.distance_squared_to(Vector3(a.x, a.y, a.z)) < from.distance_squared_to(Vector3(b.x, b.y, b.z)))
	var glow := Vector3.ZERO
	if sim.state.choices.get("c_lamp") == "dark":
		var river := Island.landing("river_mouth") * Vector3(1.0, 0, 6.0)
		glow = Vector3(river.x, river.z, 1.0)
	look.water.set_shader_parameter("glow_at", glow)
	return out


# --- What the player is doing ---------------------------------------------------------------------------------


func _set_mode(to: Mode) -> void:
	if [mode, to] in [[Mode.HOME, Mode.LOOKING], [Mode.LOOKING, Mode.HOME]]:
		view.zoom = 1.0
		view.tilt = 0.0
		view.slide = Vector3.ZERO
	elif to in [Mode.CRAB, Mode.SHORE] or (to == Mode.HOME and mode in [Mode.CRAB, Mode.WAKING, Mode.MOVING]):
		view.recentre()
	mode = to
	_idle = 0.0
	match to:
		Mode.HOME, Mode.PLACING:
			view.shot = "home"
			hud.show_bar("home" if to == Mode.HOME else "none")
		Mode.CRAB:
			view.shot = "crab"
		Mode.LOOKING:
			view.shot = "look"
			hud.show_bar("look")
		Mode.SHORE:
			view.shot = "shore"
			hud.show_bar("shore")
		Mode.MOVING:
			hud.show_bar("none")


func _open_at_home(tile: Vector2i) -> bool:
	if sim.terrace_of(tile) == "":
		return false
	var item := sim.item_at(tile)
	return (item.is_empty() or item.id == "flat_stone") and sim.plant_at(tile).is_empty()


func _free_tile_near(tile: Vector2i) -> Vector2i:
	for r in 7:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if _open_at_home(tile + Vector2i(x, y)):
					return tile + Vector2i(x, y)
	return tile


func _on_hud(what: String) -> void:
	sound.play("tap")
	match what:
		"bag":
			hud.open_bag(sim, words, mode == Mode.HOME, _choose_from_bag)
		"make":
			hud.open_make(sim, func(id: String) -> void:
				if sim.make(id):
					sound.play("make")
					_start_placing({"id": id, "how": "made"}))
		"close":
			hud.close()
			if mode == Mode.CRAB:
				_set_mode(Mode.HOME)
		"look":
			walker.stop()
			_set_mode(Mode.HOME if mode == Mode.LOOKING else Mode.LOOKING)
		"home":
			_go_home()
		"centre":
			view.recentre()
		"settings":
			_open_settings()


func _choose_from_bag(kind: String, id: String) -> void:
	hud.close()
	match kind:
		"seed":
			_start_placing({"id": id, "how": "seed"})
		"stored":
			_start_placing({"id": id, "how": "stored"})
		"gift":
			_go_to_crab(func() -> void: _give(id))


# --- Touch ----------------------------------------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if mode in [Mode.LOADING, Mode.MOVING]:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_touch_from = event.position
				_touch_at = Time.get_ticks_msec()
				_slid = 0.0
			else:
				_slid = 999.0
				_pair = []
		else:
			var was_down := _touches.erase(event.index)
			_pair = []
			if was_down and _touches.is_empty() and _slid < TAP_SLIP and Time.get_ticks_msec() - _touch_at < TAP_TIME:
				_tap(event.position)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position
		if _touches.size() == 2:
			_pair_moved = true
			return
		_slid = maxf(_slid, event.position.distance_to(_touch_from))
		if _slid >= TAP_SLIP:
			_drag(event.relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_zoom(1.08 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else 0.92)


## One finger turns the scene round the player.
func _drag(by: Vector2) -> void:
	_idle = 0.0
	if view.can_move():
		view.spin(by)
		sim.mark_seen("turned")


## Two fingers do three things at once, as in map apps: pinch to zoom, twist to turn, and slide to look further off.
## Twisting and pinching each wait for a clear start, so sliding does not wobble. This runs once a frame, when both
## fingers have reported: they arrive one at a time, and the gap between them looks like a twist.
func _two_fingers() -> void:
	_idle = 0.0
	var at: Array = _touches.values()
	var across: Vector2 = at[1] - at[0]
	var now := [(at[0] + at[1]) * 0.5, maxf(across.length(), 20.0), across.angle()]
	if _pair.is_empty():
		_twisted = 0.0
		_pinched = 0.0
	elif view.can_move():
		var angle := wrapf(now[2] - _pair[2], -PI, PI)
		var spread: float = log(_pair[1] / now[1])
		_twisted += angle
		_pinched += spread
		if absf(_twisted) > 0.13:
			view.twist(angle)
		view.drag(now[0] - _pair[0])
		if absf(_pinched) > 0.05:
			_zoom(exp(spread))
		sim.mark_seen("turned")
	_pair = now


## Pulling right out from the garden steps back to see the whole crab, and pushing in from there comes home.
func _zoom(factor: float) -> void:
	if not view.can_move():
		return
	var past := view.pinch(factor)
	if mode == Mode.HOME and past > 1.02:
		_set_mode(Mode.LOOKING)
		_pair = []
	elif mode == Mode.LOOKING and past < 0.98:
		person.action = ""
		_set_mode(Mode.HOME)
		_pair = []


func _screen_gap(world: Vector3, at: Vector2) -> float:
	if view.is_position_behind(world):
		return INF
	return view.unproject_position(world).distance_to(at)


func _tap(at: Vector2) -> void:
	_idle = 0.0
	var origin := view.project_ray_origin(at)
	var ray := view.project_ray_normal(at)
	match mode:
		Mode.WAKING:
			if not sim.seen("water"):
				_first_water()
		Mode.HOME:
			_tap_home(at, origin, ray)
		Mode.PLACING:
			var tile: Variant = home.tile_under(origin, ray)
			if tile != null:
				_move_ghost(tile)
		Mode.SHORE:
			_tap_shore(at, origin, ray)
		Mode.LOOKING:
			_set_mode(Mode.HOME)
		Mode.CRAB:
			if _screen_gap(crab.eyes_position(), at) < 60.0:
				_scratch()


func _tap_home(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	# Something ready to tend comes first, whatever happens to be sitting beside it.
	var under: Variant = home.tile_under(origin, ray)
	if under != null:
		var ready := sim.plant_at(under)
		if not ready.is_empty() and content.plants.has(ready.id) and (sim.has_gift(ready, clock.now()) or sim.can_care(ready)):
			_tend(ready)
			return
	if hud.tag_has(at):
		_go_down()
		return
	if _screen_gap(crab.eyes_position(), at) < REACH * 1.5:
		_go_to_crab()
		return
	if _screen_gap(home.global_transform * (Home.LADDER + Vector3(0, 0.5, 0.4)), at) < REACH * 1.2:
		_go_down()
		return
	for id: String in home.animals:
		if _screen_gap(home.animal_middle(id), at) < REACH * 0.75:
			hud.say(words.creatures_home[id][sim.creature_step(id)])
			sound.play("chirp")
			return
	if home.bartle and _screen_gap(home.bartle.global_position + Vector3(0, 0.7, 0), at) < REACH:
		_talk_to_bartle(words.bartle_home)
		return
	var tile: Variant = home.tile_under(origin, ray)
	var thing := {}
	if tile != null:
		thing = sim.plant_at(tile)
		if thing.is_empty():
			thing = sim.item_at(tile)
	if thing.is_empty():
		# Tall things are easier to tap by what you can see than by the ground they stand on.
		var nearest := REACH * 0.8
		for other: Dictionary in sim.state.home.plants + sim.state.home.items:
			var node: Node3D = home.things.get(int(other.uid))
			var high := PlantModels.height(other.id, int(other.stage)) if other.has("stage") else ObjectModels.height(other.id)
			var gap := _screen_gap(node.global_position + Vector3(0, high * 0.6, 0), at) if node and high > 0.6 else INF
			if gap < nearest:
				nearest = gap
				thing = other
	if thing.is_empty() and tile != null:
		thing = sim.item_at(tile, true)
		if not thing.is_empty() and walker.tile != tile:
			thing = {}  # Paths and rugs are for walking on. Tap again when you are standing there.
	if not thing.is_empty():
		if thing.has("stage"):
			_tend(thing)
		else:
			_inspect(thing)
	elif tile != null:
		sound.play("step")
		walker.go([tile] as Array[Vector2i], false)


# --- Tending --------------------------------------------------------------------------------------------------


func _first_water() -> void:
	if _woken:
		return
	_woken = true
	var plant: Dictionary = sim.state.home.plants[0]
	person.action = ""
	walker.enter(walker.tile, home.tile_middle, _open_at_home)
	await get_tree().create_timer(0.5).timeout
	_water(plant)
	await get_tree().create_timer(3.0).timeout
	_shake = 2.4
	sound.play("rumble")
	crab.sit = 0.0
	crab.drowsy = false
	await get_tree().create_timer(1.6).timeout
	view.shot = "crab"
	crab.peek = 1.0
	crab.look_at_point(person.global_position + Vector3(0, 1, 0), 30.0)
	mode = Mode.CRAB
	await get_tree().create_timer(2.6).timeout
	_ask_name(func() -> void:
		_set_mode(Mode.HOME)
		hud.say("%s sets off for the beach." % _crab_name() if sim.state.crab.name != "" else "It sets off for the beach."))


func _ask_name(then: Callable) -> void:
	var names: Array = words.crab_names.duplicate()
	names.shuffle()
	hud.open_naming(names.slice(0, 6), func(chosen: String) -> void:
		sim.state.crab.name = chosen
		sim.dirty = true
		hud.close()
		then.call())


func _tend(plant: Dictionary) -> void:
	var now := clock.now()
	if not content.plants.has(plant.id) or not (sim.has_gift(plant, now) or sim.can_care(plant)):
		_inspect(plant)
		return
	home.pop(int(plant.uid), 0.06)
	walker.go([Sim.tile_of(plant)] as Array[Vector2i], true, func() -> void:
		if sim.has_gift(plant, clock.now()):
			_pick(plant)
		elif sim.can_care(plant):
			_water(plant))


func _water(plant: Dictionary) -> void:
	person.action = "water"
	sound.play("water")
	_drop_t = 0.0
	_drop_to = home.things[int(plant.uid)].global_position
	await get_tree().create_timer(1.1).timeout
	if person.action == "water":
		person.action = ""
	if sim.care(plant, clock.now()):
		home.refresh()
		home.pop(int(plant.uid), 0.22)
		sound.play("grow")


func _pick(plant: Dictionary) -> void:
	person.action = "pick"
	await get_tree().create_timer(0.5).timeout
	person.action = ""
	var got := sim.pick(plant, clock.now())
	if got.is_empty():
		return
	home.refresh()
	home.pop(int(plant.uid), 0.25)
	sound.play("pick")
	var gift: String = content.plants[plant.id].gift
	hud.say("%s%s." % [gift.capitalize(), ", and a seed" if got.seed else ""], 2.5)


func _inspect(thing: Dictionary) -> void:
	home.pop(int(thing.uid), 0.08)
	sound.play("tap")
	var actions := []
	var history := ""
	var about := "Something from a newer version of the game. It is safe here."
	var day := Time.get_date_dict_from_unix_time(int(thing.get("placed_utc", thing.get("planted_utc", 0)) + Time.get_time_zone_from_system().bias * 60))
	var date := "%d %s" % [day.day, ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][day.month]]
	if thing.has("stage") and content.plants.has(thing.id):
		about = words.plants.get(thing.id, "")
		history = "%s From %s, planted on %s." % [_when_ready(thing), content.name_of(thing.from_place), date]
		actions.append(["Move", func() -> void: _start_placing({"id": thing.id, "how": "move", "thing": thing})])
	elif content.objects.has(thing.id):
		about = words.objects.get(thing.id, "")
		var main: String = content.objects[thing.id].cost.keys()[0]
		history = "%s from %s, put here on %s." % [main.capitalize(), content.name_of(thing.from_place), date]
		if thing.get("memory") == "first_whale":
			history += " A whale once passed over it."
		if thing.id == "hammock":
			actions.append(["Lie down", func() -> void: _lie_down(thing), true])
		elif thing.id in ["bench", "tarp_shelter"]:
			actions.append(["Sit a while", func() -> void: _sit(thing), true])
		actions.append(["Move", func() -> void: _start_placing({"id": thing.id, "how": "move", "thing": thing})])
		actions.append(["Put away", func() -> void:
			sim.put_away(thing)
			home.refresh()
			hud.close()
			sound.play("pick")])
	hud.open_thing(content.name_of(thing.id), about, history, actions)


func _when_ready(plant: Dictionary) -> String:
	var at: Variant = plant.gift_ready_utc if sim.is_grown(plant) else plant.stage_ready_utc
	if at == null:
		return ""
	var hours: float = (at - clock.now()) / 3600.0
	var when := "very soon" if hours < 0.5 else ("in an hour or so" if hours < 1.5 else ("in about %d hours" % roundi(hours) if hours < 20.0 else ("tomorrow" if hours < 36.0 else "in about %d days" % roundi(hours / 24.0))))
	return ("More %s %s." % [content.plants[plant.id].gift, when]) if sim.is_grown(plant) else "Bigger %s." % when


func _sit(item: Dictionary) -> void:
	hud.close()
	walker.go(sim.cells(item.id, Sim.tile_of(item), int(item.turn)), true, func() -> void:
		var node: Node3D = home.things[int(item.uid)]
		person.position = node.position + Vector3(0, 0.02, 0) + node.basis.z * 0.12
		person.rotation.y = node.rotation.y
		person.action = "sit"
		_set_mode(Mode.LOOKING))


func _lie_down(item: Dictionary) -> void:
	hud.close()
	walker.go(sim.cells(item.id, Sim.tile_of(item), int(item.turn)), true, func() -> void:
		var node: Node3D = home.things[int(item.uid)]
		person.position = node.position + Vector3(0, 0.42, 0) + node.basis.x * 0.55
		person.rotation.y = node.rotation.y + PI * 0.5
		person.action = "lie"
		var options := []
		for l: String in ["dawn", "day", "dusk", "night"]:
			options.append([{"dawn": "First light", "day": "Daytime", "dusk": "Evening", "night": "Night"}[l], _get_up.bind(l)])
		options.append(["Now", _get_up.bind("")])
		hud.open_choice("When would you like to get up? Only the light changes. Plants and %s keep to real time." % (_crab_name() if sim.state.crab.name != "" else "the crab"), options))


func _get_up(to_light: String) -> void:
	hud.close()
	mode = Mode.MOVING
	await _turn_page(func() -> void:
		light_override = to_light
		walker.enter(walker.tile, home.tile_middle, _open_at_home)
		home.show_animals())
	_set_mode(Mode.HOME)


# --- Placing --------------------------------------------------------------------------------------------------


func _start_placing(job: Dictionary) -> void:
	hud.close()
	walker.stop()
	_placing = job
	_placing.plant = job.how == "seed" or (job.how == "move" and job.thing.has("stage"))
	_placing.turn = int(job.thing.get("turn", 0)) if job.has("thing") else 0
	_placing.ignore = int(job.thing.uid) if job.has("thing") else -1
	if job.has("thing"):
		home.things[_placing.ignore].visible = false
	_set_mode(Mode.PLACING)
	_move_ghost(Sim.tile_of(job.thing) if job.has("thing") else _suggest_tile())


func _fits(tile: Vector2i) -> bool:
	if _placing.plant:
		return sim.can_plant(tile, _placing.ignore)
	return sim.can_place(_placing.id, tile, _placing.turn, _placing.ignore)


## Somewhere it would fit, close to where the player is standing and not in front of the ladder if that can be helped.
func _suggest_tile() -> Vector2i:
	var best := walker.tile
	var score := INF
	for level: String in sim.state.home.terraces:
		var r: Rect2i = Content.TERRACE_RECTS.get(level, Rect2i())
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var t := Vector2i(x, y)
				if _fits(t):
					var s := (t - walker.tile).length() + (6.0 if Vector2i(5, 5) in sim.cells(_placing.id, t, _placing.turn) else 0.0) \
							+ (3.0 if t == walker.tile else 0.0)
					if s < score:
						score = s
						best = t
	return best


func _move_ghost(tile: Vector2i) -> void:
	var level := sim.terrace_of(tile)
	if level == "":
		return
	# Keep wide things on the terrace that was tapped.
	var size := Vector2i.ONE if _placing.plant else content.size_of(_placing.id, _placing.turn)
	var r: Rect2i = Content.TERRACE_RECTS[level]
	tile = tile.clamp(r.position, r.end - size)
	_placing.tile = tile
	var covers: Array[Vector2i] = [tile]
	if not _placing.plant:
		covers = sim.cells(_placing.id, tile, _placing.turn)
	var fits := _fits(tile)
	var free := func(t: Vector2i) -> bool:
		if _placing.plant:
			return sim.can_plant(t, _placing.ignore)
		return _tile_free(t)
	home.show_ghost(_placing.id, tile, _placing.turn, _placing.plant, fits, covers, free)
	sound.play("step")
	var name_text := content.name_of(_placing.id)
	var text := "%s. Tap where it should go." % name_text
	if not fits:
		text = "%s won't fit there. Try another spot." % name_text
		if not _fits(_suggest_tile()):
			text = "There is no room for this now. Move something or put it away first."
	var left := int(sim.state.bag.seeds.get(_placing.id, 0)) if _placing.how == "seed" else sim.stored_count(_placing.id)
	if _placing.how != "move" and left > 1:
		text += " You have %d." % left
	hud.open_placing(text, "Plant here" if _placing.how == "seed" else "Put it here", fits, not _placing.plant, _on_placing)


func _tile_free(t: Vector2i) -> bool:
	var there := sim.item_at(t, content.is_ground(_placing.id))
	var plant := sim.plant_at(t)
	return (there.is_empty() or int(there.uid) == _placing.ignore) and (plant.is_empty() or int(there.get("uid", -2)) == _placing.ignore)


func _on_placing(what: String) -> void:
	match what:
		"turn":
			_placing.turn = (_placing.turn + 1) % 4
			_move_ghost(_placing.tile)
		"cancel":
			if _placing.how == "made":
				sim.unmake(_placing.id)
			_stop_placing()
		"place":
			var now := clock.now()
			var thing := {}
			match _placing.how:
				"seed":
					thing = sim.plant_seed(_placing.id, _placing.tile, now)
				"move":
					if sim.move_thing(_placing.thing, _placing.tile, _placing.turn):
						thing = _placing.thing
				_:
					thing = sim.place_stored(_placing.id, _placing.tile, _placing.turn, now)
			if thing.is_empty():
				return
			home.refresh()
			home.things[int(thing.uid)].visible = true
			home.pop(int(thing.uid), 0.3)
			sound.play("plant" if _placing.how == "seed" else "place")
			var again: bool = _placing.how in ["made", "stored"] and sim.stored_count(_placing.id) > 0 and content.objects[_placing.id].has("gives")
			if _placing.how == "seed":
				again = int(sim.state.bag.seeds.get(_placing.id, 0)) > 0
			if again:
				_placing.how = "stored" if _placing.how == "made" else _placing.how
				_move_ghost(_suggest_tile())
			else:
				_stop_placing()


func _stop_placing() -> void:
	if _placing.ignore >= 0:
		home.things[_placing.ignore].visible = true
	_placing = {}
	home.hide_ghost()
	hud.close()
	_set_mode(Mode.HOME)
	if not _open_at_home(walker.tile):
		walker.enter(_free_tile_near(walker.tile), home.tile_middle, _open_at_home)


# --- The crab -------------------------------------------------------------------------------------------------


func _go_to_crab(then := Callable()) -> void:
	if _approach > 0.0:
		return
	walker.go([_free_tile_near(Vector2i(2, 5))] as Array[Vector2i], false, func() -> void:
		person.rotation.y = 0.0
		_set_mode(Mode.CRAB)
		sim.mark_seen("met")
		if then.is_valid():
			then.call()
		else:
			_open_crab())


func _open_crab(said := "") -> void:
	var now := clock.now()
	var c: Dictionary = sim.state.crab
	var who := _crab_name()
	if said == "":
		if sim.is_walking():
			said = "%s is busy walking to %s." % [who, content.name_of(c.next_place)]
		elif sim.is_standing(now):
			said = "%s is up and about to leave for %s." % [who, content.name_of(c.next_place)]
		else:
			said = {"sleepy": "%s is half asleep.", "content": "%s is comfortable.", "curious": "%s is curious."}[sim.mood(now, light_now())] % who
			said += " It keeps looking towards %s." % content.name_of(c.next_place)
	var options := []
	if not sim.is_walking():
		if not c.nudged_this_stop:
			for place: String in content.neighbours(c.place):
				options.append(["Suggest " + content.name_of(place), _nudge.bind(place)])
		if not c.stay_asked_this_stop:
			options.append(["Ask it to stay", _ask_to_stay])
	if c.name == "":
		options.append(["Give it a name", _ask_name.bind(_open_crab)])
	options.append(["Scratch its eye stalk", _scratch])
	if not sim.state.bag.gifts.is_empty():
		var gift: String = sim.state.bag.gifts.keys()[0]
		options.append(["Give it %s" % content.plants.get(gift, {}).get("gift", "something"), _give.bind(gift)])
	hud.open_crab(who, said, options)


func _nudge(place: String) -> void:
	var answer := sim.nudge(place, clock.now())
	var there := content.name_of(place)
	var said := ""
	crab.look_at_point(Island.landing(place).origin + Vector3(0, 5, 0), 3.0)
	sound.play("crab")
	if answer.listened and answer.soon:
		var resting: bool = clock.now() < sim.state.crab.rest_until_utc
		said = "It looks towards %s and %s." % [there, "will go once it has had a rest" if resting else "gets its legs under it"]
	elif answer.listened:
		said = "It turns towards %s. It will go when it is ready." % there
	else:
		said = "It heard you, but it is still looking towards %s. It will remember you asked." % content.name_of(sim.state.crab.next_place)
	_open_crab(said)


func _ask_to_stay() -> void:
	sound.play("crab")
	_open_crab("It settles down. Another day here, then." if sim.ask_to_stay(clock.now()) else "It shifts its feet. It would rather not.")


func _scratch() -> void:
	sim.scratch()
	crab.happy = 2.5
	sound.play("crab")
	if hud.is_open():
		var lines := ["It closes its eyes and leans into it.", "One leg starts tapping.", "It makes a sound like a kettle a long way off."]
		_open_crab(lines[int(sim.state.crab.scratches) % 3])


func _give(id: String) -> void:
	if not sim.give_gift(id):
		return
	crab.happy = 3.0
	sound.play("crab")
	var gift: String = content.plants.get(id, {}).get("gift", "something")
	var lines := ["It tucks the %s behind one eye.", "It eats the %s slowly, looking at you the whole time.", "It holds the %s up to the light, then puts it somewhere safe."]
	_open_crab(lines[int(sim.state.crab.gifts) % 3] % gift)


# --- Ashore ---------------------------------------------------------------------------------------------------


func _go_down() -> void:
	if sim.is_walking() or _approach > 0.0:
		hud.say("Wait until it stops." if _approach > 0.0 else "%s is walking. You can climb down when it stops." % _crab_name())
		return
	walker.go([_free_tile_near(Vector2i(5, 5))] as Array[Vector2i], false, func() -> void:
		if not sim.go_ashore(clock.now()):
			return
		mode = Mode.MOVING
		hud.show_bar("none")
		sound.play("page")
		await _turn_page(func() -> void:
			var place: String = sim.state.crab.place
			shore = Shore.new()
			add_child(shore)
			shore.build(look, place)
			shore.show_pickups(sim.pickups(place, clock.now()))
			shore.show_life(sim)
			person.reparent(shore, false)
			walker.enter(shore.spot("entry"), shore.at, shore.can_walk)
			person.rotation.y = PI
			view.shot = "shore"
			mode = Mode.SHORE
			view.cut())
		_set_mode(Mode.SHORE)
		if int(sim.state.places[shore.place].visits) == 1:
			hud.say(words.arrive[shore.place])
		save())


func _go_home() -> void:
	if mode != Mode.SHORE:
		return
	hud.close()
	walker.go([shore.spot("entry")] as Array[Vector2i], false, func() -> void:
		mode = Mode.MOVING
		hud.show_bar("none")
		sound.play("page")
		await _turn_page(func() -> void:
			_leave_shore_now()
			view.shot = "home"
			mode = Mode.HOME
			view.cut())
		_set_mode(Mode.HOME)
		save())


func _leave_shore_now() -> void:
	person.reparent(home, false)
	shore.queue_free()
	shore = null
	sim.come_home(clock.now())
	home.refresh()
	home.show_animals()
	walker.enter(_free_tile_near(Vector2i(5, 5)), home.tile_middle, _open_at_home)


func _turn_page(change: Callable) -> void:
	_page_to = 1.0
	while _page < 1.0:
		await get_tree().process_frame
	change.call()
	for i in 3:
		await get_tree().process_frame
	_page_to = 0.0


func _tap_shore(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	var spots: Array = sim.state.places[shore.place].spots
	var best := REACH
	var pick := -1
	for i in spots.size():
		var gap := _screen_gap(shore.pickup_nodes[i].global_position + Vector3(0, 0.15, 0), at)
		if not spots[i].taken and gap < best:
			best = gap
			pick = i
	if pick >= 0:
		walker.go([shore.pickup_tile(pick)] as Array[Vector2i], true, _take.bind(pick))
		return
	for who: String in shore.people:
		if _screen_gap(shore.people[who].global_position + Vector3(0, 0.8, 0), at) < REACH * 1.2:
			walker.go([shore.spot(who)] as Array[Vector2i], true, func() -> void: _talk_to_bartle([]))
			return
	for id: String in shore.animals:
		if _screen_gap(shore.animals[id].global_position + Vector3(0, 0.3 if id != "hawk_moths" else 1.2, 0), at) < REACH * 1.2:
			var lines: Array = words.creatures_ashore[id]
			hud.say(lines[int(sim.state.places[shore.place].get("looks", 0)) % lines.size()])
			sim.state.places[shore.place].looks = int(sim.state.places[shore.place].get("looks", 0)) + 1
			sound.play("chirp")
			return
	if shore.place == "long_sand" and "s_teapot" not in sim.state.secrets and _screen_gap(shore.transform * shore.at(shore.spot("secret")), at) < REACH:
		walker.go([shore.spot("secret")] as Array[Vector2i], true, _dig)
		return
	if _screen_gap(crab.position + Vector3(0, 6, 0), at) < 90.0 and at.y < get_viewport().get_visible_rect().size.y * 0.4:
		_go_home()
		return
	var tile: Variant = _shore_tile_under(origin, ray)
	if tile != null:
		sound.play("step")
		if shore.can_walk(tile):
			walker.go([tile] as Array[Vector2i], false)
		else:
			walker.go([tile] as Array[Vector2i], true)


func _shore_tile_under(origin: Vector3, ray: Vector3) -> Variant:
	var inv := shore.transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * ray
	var near := INF
	var found: Variant = null
	for y in Shore.SIZE:
		for x in Shore.SIZE:
			var h := Shore.tile_height(shore.place, Vector2i(x, y))
			if h < 0.0 or d.y >= 0.0:
				continue
			var t := (h - o.y) / d.y
			var p := o + d * t
			if t < near and absf(p.x - x + 7.5) <= 0.5 and absf(p.z - y + 7.5) <= 0.5:
				near = t
				found = Vector2i(x, y)
	return found


func _take(index: int) -> void:
	person.action = "pick"
	await get_tree().create_timer(0.35).timeout
	person.action = ""
	if shore == null:
		return
	var kind := sim.take(shore.place, index)
	if kind == "":
		return
	var node := shore.pickup_nodes[index]
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "position", person.position + Vector3(0, 1.2, 0), 0.28).set_ease(Tween.EASE_IN)
	tween.tween_property(node, "scale", Vector3.ONE * 0.2, 0.28)
	tween.chain().tween_callback(node.hide)
	sound.play("pick")
	hud.say("%s seed." % content.name_of(kind.trim_prefix("seed:")) if kind.begins_with("seed:") else kind.capitalize() + ".", 1.6)


func _dig() -> void:
	person.action = "dig"
	sound.play("dig")
	await get_tree().create_timer(1.6).timeout
	person.action = ""
	if shore and sim.find_secret("s_teapot", clock.now()):
		shore.show_life(sim)
		hud.open_talk("", words.teapot, hud.close)


func _talk_to_bartle(at_home: Array) -> void:
	var done := func() -> void:
		hud.close()
		home.show_animals()
	if not at_home.is_empty():
		hud.open_talk("Bartle", [at_home[int(sim.talk("bartle")) % at_home.size()]], hud.close)
		return
	var talks := sim.talk("bartle")
	var chosen: String = sim.state.choices.get("c_lamp", "")
	if talks == 1:
		hud.open_talk("Bartle", words.bartle[0], done)
	elif chosen == "":
		hud.open_talk("Bartle", words.bartle[1], func() -> void:
			hud.open_choice("Light the river lamp for Bartle? It stays that way.", [
				["Light it", _choose_lamp.bind("lit")], ["Leave it dark", _choose_lamp.bind("dark")], ["Decide another day", hud.close]]))
	elif talks % 2:
		var more: Array = words.bartle_lit if chosen == "lit" else words.bartle_dark
		hud.open_talk("Bartle", [more[(talks / 2) % more.size()]], done)
	else:
		hud.open_talk("Bartle", words.bartle[2 + (talks / 2) % (words.bartle.size() - 2)], done)


func _choose_lamp(option: String) -> void:
	hud.close()
	sim.choose("c_lamp", option, clock.now())
	shore.show_life(sim)
	sound.play("grow")
	hud.say("The lamp catches on the second try. The landing turns gold." if option == "lit" else "You leave it. Out in the channel, something blue comes and goes.", 5.0)


# --- Things that happen by themselves -------------------------------------------------------------------------


func _on_happened(kind: String, id: String) -> void:
	if mode == Mode.LOADING:
		return
	match kind:
		"grown", "stage":
			home.refresh()
		"creature":
			if mode != Mode.WAKING and not shore:
				home.show_animals()
				hud.say(words.creatures_home[id][sim.creature_step(id)], 6.0)
				sound.play("chirp")
		"standing":
			_shake = 0.8
			sound.play("rumble")
			hud.say("%s is standing up. It means to go to %s." % [_crab_name(), content.name_of(id)])
		"left":
			hud.say("%s is off to %s." % [_crab_name(), content.name_of(id)], 5.0)
			if mode in [Mode.HOME, Mode.CRAB] :
				hud.close()
				walker.stop()
				_set_mode(Mode.LOOKING)
		"arrived":
			hud.say(words.arrive.get(id, content.name_of(id)), 5.0)
			sound.play("arrive")
		"terrace":
			home.open_terrace(id)
			_shake = 1.5
			sound.play("rumble")
			hud.say("%s rubs its shell on a rock. Old crust falls away, and there is more room." % _crab_name(), 6.0)
		"wonder":
			_start_whale()


func _start_whale() -> void:
	if _whale_t >= 0.0 or shore:
		return
	_whale_t = 0.0
	_whale_yaw = crab.yaw() - 0.56 + PI * 0.5
	sound.play("whale")


func _animate_whale(dt: float) -> void:
	if _whale_t < 0.0:
		return
	_whale_t += dt
	var u := _whale_t / 34.0
	var way := Vector3(sin(_whale_yaw), 0, cos(_whale_yaw))
	var centre := Vector3(crab.position.x, 0, crab.position.z)
	var back := Vector3(-sin(_whale_yaw - PI * 0.5), 0, -cos(_whale_yaw - PI * 0.5))
	var shadow := centre + way * lerpf(-55.0, 55.0, u)
	look.set_whale_shadow(Vector2(shadow.x, shadow.z), _whale_yaw, smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.86, 1.0, u)) * 0.95)
	_whale.position = centre + back * 20.0 + way * lerpf(-52.0, 50.0, u) + Vector3(0, 34.0 + 1.5 * sin(_whale_t * 0.5), 0)
	_whale.rotation = Vector3(-0.05, _whale_yaw, 0.12)
	_whale.visible = true
	crab.look_at_point(_whale.position, 1.0)
	# Let the shadow cross the garden first, then look up.
	if _whale_t > 11.0 and _whale_t < 27.0 and mode in [Mode.HOME, Mode.LOOKING] and view.shot != "whale":
		hud.close()
		view.shot = "whale"
		hud.show_bar("none")
	elif _whale_t >= 27.0 and view.shot == "whale":
		_set_mode(mode)
	if u >= 1.0:
		_whale_t = -1.0
		_whale.visible = false
		look.set_whale_shadow(Vector2.ZERO, 0.0, 0.0)


func _animate_drops(dt: float) -> void:
	if _drop_t < 0.0:
		return
	_drop_t += dt
	var from := person.global_transform * Vector3(0.3, 0.75, 0.5)
	for i in _drops.size():
		var t := fposmod(_drop_t * 1.9 + i * 0.1, 1.0)
		_drops[i].visible = _drop_t < 1.1
		_drops[i].global_position = from.lerp(_drop_to + Vector3(sin(i * 5.0) * 0.2, 0.1, cos(i * 3.0) * 0.2), t) + Vector3(0, 0.35 * t - 0.4 * t * t, 0)
	if _drop_t >= 1.1:
		_drop_t = -1.0


## A glint over the next useful thing during the first visit, and words only if the player waits a while.
func _guide(dt: float) -> void:
	_idle += dt
	var at := Vector3.INF
	var hint := ""
	var pulse := ""
	var tag := ""
	var tag_at := Vector3.ZERO
	if mode == Mode.WAKING and not sim.seen("water"):
		at = home.things[int(sim.state.home.plants[0].uid)].global_position + Vector3(0, 1.0, 0)
		hint = "water"
	elif mode == Mode.HOME and _whale_t < 0.0:
		var ladder := home.global_transform * (Home.LADDER + Vector3(0, 1.35, 0.4))
		if not sim.is_walking() and _approach <= 0.0:
			tag = "Go ashore"
			tag_at = ladder
		if not sim.seen("shore"):
			if _approach <= 0.0:
				at = ladder + Vector3(0, 0.5, 0)
				hint = "ashore"
		elif not sim.seen("made") and content.objects.keys().any(sim.can_make):
			pulse = "make"
			hint = "make"
		elif not sim.seen("planted") and not sim.state.bag.seeds.is_empty():
			pulse = "bag"
			hint = "plant"
		elif not sim.seen("met"):
			at = crab.eyes_position() + Vector3(0, 1.5, 0)
			hint = "crab"
	elif mode == Mode.SHORE and not sim.seen("made"):
		var spots: Array = sim.state.places[shore.place].spots
		for i in spots.size():
			if not spots[i].taken:
				at = shore.pickup_nodes[i].global_position + Vector3(0, 0.75, 0)
				hint = "gather"
				break
	if not sim.seen("turned") and sim.seen("shore") and mode in [Mode.HOME, Mode.SHORE] and _idle > 5.0:
		hint = "turn"
	if tag != "" and view.is_position_behind(tag_at):
		tag = ""
	hud.show_centre(view.moved() and mode in [Mode.HOME, Mode.SHORE, Mode.LOOKING, Mode.PLACING])
	hud.pulse(pulse)
	hud.tag(tag, view.unproject_position(tag_at) if tag != "" else Vector2.ZERO)
	_glint.visible = at != Vector3.INF
	if _glint.visible:
		_glint.global_transform = Transform3D(view.global_transform.basis.rotated(view.global_transform.basis.z.normalized(), _time * 0.6)
				.scaled(Vector3.ONE * (1.15 + 0.3 * sin(_time * 3.0))), at + Vector3(0, 0.08 * sin(_time * 2.0), 0))
	if hint != "" and _idle > (4.0 if hint == "water" else 8.0) and hud.toast_text() == "":
		_idle = 0.0
		hud.say(words.hints[hint], 5.0)


# --- Settings, saving and the web page ------------------------------------------------------------------------


func _open_settings() -> void:
	var size := get_viewport().get_visible_rect().size * get_viewport().get_final_transform().get_scale()
	var stats := "%d frames a second at %d by %d, %d draws, %dk triangles" % [Engine.get_frames_per_second(), size.x, size.y,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0]
	hud.open_settings(version_text(), sound.on, stats, _on_settings)


func _on_settings(what: String) -> void:
	match what:
		"sound":
			sound.on = not sound.on
			_open_settings()
		"skip":
			skip(8.0)
		"day":
			skip(24.0)
		"reset":
			hud.open_choice("Start again from the beginning? This home will be gone.", [["Start again", start_again], ["Keep this home", hud.close]])


## Pretends some hours have gone by with the game closed. Only the test menu uses this.
func skip(hours: float) -> void:
	hud.close()
	clock.skipped += hours * 3600.0
	_come_back(clock.now())
	save()


func start_again() -> void:
	hud.close()
	if shore:
		_leave_shore_now()
	save_file.erase()
	clock.skipped = 0.0
	light_override = ""
	mode = Mode.LOADING
	_page = 1.0
	_approach = 0.0
	_start()
	save()


func save() -> void:
	_save_in = 1.5
	if sim.state.is_empty():
		return
	sim.state.test_skip_seconds = clock.skipped
	if save_file.write(sim.state):
		sim.dirty = false
	if _bridge:
		_bridge.shellboundSave(SaveFile.encode(sim.state))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if mode != Mode.LOADING:
			save()


## In a browser, the page keeps a second copy of the save and hands it back if the browser has cleared the first.
func _connect_page() -> void:
	if OS.has_feature("web"):
		_bridge = JavaScriptBridge.get_interface("window")
		var kept: Variant = _bridge.shellboundKept
		if kept is String:
			var theirs := SaveFile.decode(kept)
			var ours := save_file.read()
			if not theirs.is_empty() and (ours.is_empty() or theirs.last_seen_utc > ours.last_seen_utc):
				save_file.write(theirs)
		var on_hide := JavaScriptBridge.create_callback(func(_args: Array) -> void: save())
		_bridge_calls.append(on_hide)
		_bridge.shellboundHide = on_hide
	var before := save_file.read()
	clock.skipped = float(before.get("test_skip_seconds", 0.0))
