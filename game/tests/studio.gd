extends SceneTree
## Close pictures, or a strip of moments, of one living thing on plain ground in the game's own light. For judging a model
## and how it moves without the whole game round it. In the iPhone's own renderer:
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --audio-driver Dummy --fixed-fps 20 -s res://tests/studio.gd -- OUT.png SUBJECT[:WORD...] [FRAMES] [SECONDS BETWEEN]
## Subjects are the functions below. TURN and UP say where from in degrees, WIDE how many metres are in the picture, HOUR the
## time of day, SIZE the pixels of one picture, WAIT how many seconds go by first, AROUND=1 turns the camera once round.

var look: Look
var view: SubViewport
var camera: Camera3D
var stand: Node3D
var tick := Callable()  ## (time, dt), called for every step of a twentieth of a second.
var middle := Vector3(0, 0.8, 0)
var wide := 2.2
var words := PackedStringArray()


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	look = Look.new()
	root.add_child(look)
	look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var pixels := int(env("SIZE", 420))
	var frames := int(args[2]) if args.size() > 2 else 1
	var gap := args[3].to_float() if args.size() > 3 else 0.2
	view = SubViewport.new()
	view.size = Vector2i(pixels, pixels)
	view.msaa_3d = Viewport.MSAA_4X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	stand = Node3D.new()
	view.add_child(stand)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL  # As in the game itself.
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.0
	view.add_child(sun)
	camera = Camera3D.new()
	camera.fov = 24.0
	camera.environment = Look.environment()
	camera.environment.background_color = Color("9fb6b8")
	view.add_child(camera)
	words = args[1].split(":")
	_ground()
	call(words[0])
	var all := args[0].get_extension() == ""
	var hour := env("HOUR", 12.0)
	look.light_scene(hour, camera, 6.0, 0.0)
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(900, 0.0))
	sun.look_at_from_position(Vector3(-2.2, 4.2, 3.0), Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("g_sun", Vector3(-2.2, 4.2, 3.0).normalized())
	var time := 0.0
	var next := env("WAIT", 0.0)
	var strip: Array[Image] = []
	while strip.size() < frames:
		if tick.is_valid():
			tick.call(time, 0.05)
		if time + 0.001 >= next:
			next += gap
			var turn := deg_to_rad(env("TURN", 25.0)) + (TAU * strip.size() / frames if OS.has_environment("AROUND") else 0.0)
			var up := deg_to_rad(env("UP", 14.0))
			var from := Vector3(sin(turn) * cos(up), sin(up), cos(turn) * cos(up))
			var far := env("WIDE", wide) * 0.5 / tan(deg_to_rad(camera.fov * 0.5))
			camera.look_at_from_position(middle + from * far, middle)
			camera.far = far + 60.0
			view.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await RenderingServer.frame_post_draw
			if strip.is_empty():  # The first one may still be without its shadows.
				view.render_target_update_mode = SubViewport.UPDATE_ONCE
				await process_frame
				await RenderingServer.frame_post_draw
			var shot := view.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			strip.append(shot)
		else:
			await process_frame
		time += 0.05
	var across := mini(frames, int(env("ACROSS", 8)))
	var sheet := Image.create(across * (pixels + 4) - 4, ceili(frames / float(across)) * (pixels + 4) - 4, false, Image.FORMAT_RGB8)
	for i in strip.size():
		sheet.blit_rect(strip[i], Rect2i(0, 0, pixels, pixels), Vector2i((i % across) * (pixels + 4), (i / across) * (pixels + 4)))
	sheet.save_png(args[0])
	print("%s: %d pictures" % [args[1], strip.size()])
	quit()


static func env(what: String, usual: float) -> float:
	return OS.get_environment(what).to_float() if OS.has_environment(what) else usual


func word(i: int, usual := "") -> String:
	return words[i] if words.size() > i else usual


func _ground() -> void:
	var m := MeshKit.new(1)
	m.glow = -1.75
	m.surf(24, 24, func(u: float, v: float) -> Vector3: return Vector3((u - 0.5) * 60.0, 0, (v - 0.5) * 60.0), Color("8fae62"), false, false)
	look.put(m, stand)


# --- Subjects -----------------------------------------------------------------------------------------------------


## person, person:walk, person:sit, person:water, person:wave ...: what they do, or a gesture they make over and over.
## person:walk:long is somebody without a hat and with that hair.
func person() -> void:
	var p := PersonModel.new()
	stand.add_child(p)
	p.build(look)
	if words.size() > 2 and HeadModels.STYLES.has(word(2)):  # person:ACTION:STYLE, with their own hair and no hat
		p.looks = {"hair": word(2)}
		p.dress({"body": {"id": "striped_shirt", "dye": ""}})
		_act(p, word(1))
	else:
		_act(p, ":".join(words.slice(1)))
	middle = Vector3(0, 0.80, 0)
	wide = 2.1


## folk:nell, folk:postie:wave, folk:baker:habit:dust, folk:p:live as they are by themselves, folk:p:meet with somebody
## coming by after a second.
func folk() -> void:
	var p := FolkModels.make(look, word(1))
	stand.add_child(p)
	_act(p, ":".join(words.slice(2)))
	if word(2) == "habit":
		p.action = ""
		(p as FolkPerson).habit = word(3)
	if word(2) in ["live", "meet"]:
		p.action = ""
		tick = func(time: float, dt: float) -> void:
			FolkHabits.live(p, word(1), time, dt, Vector3(1.0, 0, 1.6) if word(2) == "meet" and time > 1.0 else null)
			p.step(dt, false)
	middle = Vector3(0, 0.85, 0)
	wide = 2.2


## everybody: all twelve in a row, for telling them apart.
func everybody() -> void:
	var all: Array = FolkModels.ALL
	var people := []
	for i in all.size():
		var p := FolkModels.make(look, all[i])
		stand.add_child(p)
		p.position.x = (i % 6 - 2.5) * 1.5
		p.position.z = -2.4 * (i / 6)
		p.action = word(1)
		people.append(p)
	tick = func(_time: float, dt: float) -> void:
		for p: PersonModel in people:
			p.step(dt, false)
	middle = Vector3(0, 0.6, 0)
	wide = 9.6


func _act(p: PersonModel, what: String) -> void:
	if PersonModel.GESTURE_FOR.has(what):
		p.play(what)
	elif what != "walk":
		p.action = what
	if what.begins_with("sit"):
		p.position.y = 0.12
	if what.ends_with("cup"):  # sit:cup, cup
		p.cup = true
		p.action = what.trim_suffix("cup").trim_suffix(":")
		p._sip = 0.4
	if PersonModel.HABITS.has(what) or what.ends_with("nod"):  # A habit at its height.
		p.action = "sit" if what.ends_with("nod") else ""
	tick = func(_time: float, dt: float) -> void:
		if (PersonModel.HABITS.has(what) or what.ends_with("nod")) and p._habit == "":
			p._doing_for = 9.0
			p._habit = what.get_slice(":", what.get_slice_count(":") - 1)
			p._habit_t = 0.0
		if PersonModel.GESTURE_FOR.has(what) and p.gesture == "":
			p.play(what)
		p.step(dt, what == "walk")


## nipper, nipper:walk, nipper:turn, nipper:hop, nipper:sleep ..., or one of his poses or moods.
func nipper() -> void:
	var n := CreatureModels.nipper(look)
	stand.add_child(n)
	print("%d triangles" % (n.rig.mesh.surface_get_array_index_len(0) / 3))
	var what := word(1)
	n.pose = what
	n.mood = what
	n.asleep = what == "sleep"
	tick = func(time: float, dt: float) -> void:
		match what:
			"walk":
				n.position.x = time * 2.4 if fmod(time, 1.0) < 0.7 else n.position.x
				middle.x = n.position.x
			"turn": n.rotation.y = 2.0 * smoothstep(0.0, 1.2, time)
			"hop": n.hop()
			"wave": n.wave()
			"talk": n.talking = 1.0
			"point": n.point_at(n.global_transform * Vector3(1.0, 0.3, 1.2))
			"look": n.look_at_point(n.global_transform * Vector3(-1.5, 2.0, 1.5))
			"hello":
				if fmod(time, 2.0) < dt:
					n.tap_hat()
			"startle":
				if fmod(time, 3.0) < dt:
					n.startle()
			"stroke": n.stroke(dt * 2.0)
			"tickle": n.tickle()
		n.step(dt)
	middle = Vector3(0, 0.38, 0)
	wide = 1.35


## small:KIND:AGE:SHELL:WHAT, where WHAT is a pose, a small habit, joy, squash, walk, run, turn, still, tuck or out.
func small() -> void:
	var age := word(2, "grown")
	var what := word(4)
	middle = Vector3(0, 0.28, 0)
	wide = 1.1
	if what == "still":
		look.put_mesh(SmallCrabModels.get_mesh(word(1, "biscuit"), age, word(3), 0), stand).scale = Vector3.ONE * SmallCrabModels.size_of(age)
		return
	var p := SmallCrabFigure.new()
	stand.add_child(p)
	p.dress(look, word(1, "biscuit"), age, word(3), 0, Color("f3a0b4"), Array(word(5).split("+", false)))
	p.pose = what
	p.settle(Vector3.ZERO, 0.0)
	if what in ["", "greet"]:
		p.gaze = Vector3(1.2, 0.9, 3.0)
	tick = func(time: float, dt: float) -> void:
		var fast: float = {"walk": 0.9, "run": 1.8, "turn": 0.8}.get(what, 0.0)
		p.walking = fast > 0.0 and time < 1.5
		if SmallCrabFigure.LASTS.has(what) and p.playing() == "":
			p.play(what)
		match what:
			"joy": p.joy = maxf(p.joy, 0.3)
			"squash": p.squash = p.squash if p.squash > 0.0 else 1.0
			"tuck": p.tucked = clampf(time * 0.8, 0.0, 1.0)
			"out": p.tucked = clampf(1.0 - time * 0.8, 0.0, 1.0)
			"dance": p.beat = time * 2.0
		p.airborne = what == "held"
		if p.walking:
			p.position += Basis(Vector3.UP, p.rotation.y).z * fast * dt
			if what == "turn":
				p.rotation.y += dt * 1.8
			middle.z = p.position.z
			middle.x = p.position.x
		p.step(dt, time, Vector3(p.position.x, 0, p.position.z), p.rotation.y)


## The four crablets in their line, looked at from the front.
func line() -> void:
	middle = Vector3(0, 0.2, 0)
	wide = 2.7
	var four := Crablets.new(look)
	stand.add_child(four)
	four.stand()
	four.talking = word(1)
	tick = func(time: float, dt: float) -> void: four.step(time, dt, Vector3(99, 0, 99) if word(2) != "near" else Vector3(-1.5, 0, 1.0))


## together:GAME, six small crabs playing on open grass. See world/crab_games.gd.
func together() -> void:
	seed(int(env("SEED", 7.0)))
	var group := SmallCrabs.new()
	stand.add_child(group)
	var sim := Sim.new(Content.new(), 5)
	sim.start_new(1_798_000_000.0)
	look.stage.add_child(Camera3D.new())
	look.stage.get_child(-1).look_at_from_position(Vector3(4, 6, 12), Vector3.ZERO)
	var straight := func(from: Vector2i, ends: Dictionary, _avoid: Dictionary) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		while not ends.is_empty() and from != ends.keys()[0]:
			var d: Vector2i = ends.keys()[0] - from
			from += Vector2i(signi(d.x), 0) if absi(d.x) > absi(d.y) else Vector2i(0, signi(d.y))
			out.append(from)
		return out
	group.build(look, sim.crabs, func(t: Vector2i) -> Vector3: return Vector3(t.x, 0, t.y), func(t: Vector2i) -> bool: return t.length() < 6.0, straight)
	group.games = CrabGames.new(group)
	for i in 6:
		group.add({"uid": i + 1, "kind": ["biscuit", "teacup", "garden", "moss", "berry", "reed"][i], "age": ["little", "grown", "grand"][i % 3],
			"shell": ["", "", "smooth"][i % 3], "glaze": 0, "shared": 9}, Vector2i(i % 3 * 2 - 2, i / 3 * 2 - 1)).wait = 9.0
	var now := {"person": Vector3(0, 0, 99), "tile": Vector2i(0, 99), "ahead": {}, "walking": false, "action": "", "seated": false,
		"light": "night" if word(1) == "heap" else "day", "crab_moving": false, "drowsy": false, "music": false, "taken": {}, "roam": true}
	group.step(0.0, 0.05, now)
	group.games.begin(word(1))
	wide = 5.0
	tick = func(time: float, dt: float) -> void:
		group.step(time, dt, now)
		if group.games.game != "":
			middle = group.games.middle() + Vector3(0, 0.3, 0)


## crab, crab:face, crab:walk, crab:FEELING, crab:DOING=1: the giant one, standing on the ground as on the sea floor. The last
## sets anything it has, such as crab:yawn=1 or crab:face:wipe=1. In a strip it goes from nothing to that and back.
func crab() -> void:
	var c := CrabModel.new()
	stand.add_child(c)
	c.build(look)
	stand.position.y = 4.0
	stand.get_child(0).position.y = -4.0
	var how := word(1)
	c.jump_to(Vector3.ZERO, 0.0)
	c.stare = 1.0
	c.peek = 0.8
	tick = func(time: float, dt: float) -> void:
		var z := time * 1.6 if how == "walk" else 0.0
		for each in words.slice(1):
			if CrabModel.FEELINGS.has(each):
				c.feeling = each
			elif "=" in each:
				var most := each.get_slice("=", 1).to_float()
				c.set(each.get_slice("=", 0), most * minf(smoothstep(0.5, 1.2, time), smoothstep(3.6, 2.8, time)) if most == 1.0 else most)
		c.step(dt, Vector3(0, 0, z), 0.0)
		if how == "walk":
			middle.z = z + 4.0
		var turn := deg_to_rad(env("TURN", 25.0))
		c.look_at_point(Vector3(sin(turn) * 30.0, 9.0 + 0.5 * env("UP", 14.0), z + cos(turn) * 30.0), 0.3)
	middle = Vector3(0, 6.0, 4.0)
	wide = 26.0
	if "face" in words:
		middle = Vector3(0, 10.6, 7.5)
		wide = 13.0
