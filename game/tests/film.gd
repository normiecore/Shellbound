extends SceneTree
## Films one moment as a strip of small pictures, for judging timing. Always runs at the same rate, however slow the computer.
## godot --path game --fixed-fps 20 -s res://tests/film.gd -- OUT_FOLDER NAME...

var main: Node
var strip: Array[Image] = []
var _clock := 0.0
var _every := 0.4
var _next := 0.0
var _on := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://film_%s.json" % args[1])
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	if args[1] != "start":
		main.cover.visible = false
	main.light_override = "day" if args[1] not in ["opening", "start"] else "dawn"
	if args[1] not in ["wake", "opening", "start"]:
		(load("res://tests/shot.gd") as Script).furnish(main)
		main.sim.state.options = {}
		main.home.refresh()
		main.home.show_animals()
		main.set_mode(main.Mode.HOME)
		main.person.action = ""
		main._page = 0.0
		main.view.cut()
		await wait(3.0)
	_on = true
	await call(args[1])
	_on = false
	var w := strip[0].get_width()
	var h := strip[0].get_height()
	var across := mini(strip.size(), 10)
	var sheet := Image.create(across * (w + 4), ceili(strip.size() / float(across)) * (h + 4), false, Image.FORMAT_RGB8)
	for i in strip.size():
		strip[i].convert(Image.FORMAT_RGB8)
		sheet.blit_rect(strip[i], Rect2i(0, 0, w, h), Vector2i((i % across) * (w + 4), (i / across) * (h + 4)))
	sheet.save_png("%s/film_%s.png" % [args[0], args[1]])
	print("%s: %d pictures" % [args[1], strip.size()])
	quit()


func wait(seconds: float) -> void:
	var left := seconds
	while left > 0.001:
		# Only the frames that are kept are drawn, which makes this many times faster.
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ONCE if _on and _clock + 0.05 >= _next else SubViewport.UPDATE_DISABLED
		await process_frame
		left -= 0.05
		_clock += 0.05
		if _on and _clock >= _next:
			_next = _clock + _every
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			if OS.has_environment("CROP"):  # Only the middle, for looking closely.
				var size := shot.get_size()
				shot = shot.get_region(Rect2i(size.x / 8, int(size.y * 0.30), size.x * 3 / 4, int(size.y * 0.36)))
			if OS.has_environment("FOLLOW"):  # Nipper, wherever he goes.
				var gap := int(OS.get_environment("FOLLOW"))
				var at: Vector2 = root.get_final_transform() * on_screen(main.nipper.head())
				shot = shot.get_region(Rect2i(Vector2i(at) - Vector2i(gap, gap) / 2, Vector2i(gap, gap)).intersection(Rect2i(Vector2i.ZERO, shot.get_size())))
				var whole := Image.create(gap, gap, false, shot.get_format())
				whole.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i.ZERO)
				shot = whole
			strip.append(shot)


func on_screen(world: Vector3) -> Vector2:
	return main.view.unproject_position(world)


func touch(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func slide(from: Vector2, to: Vector2, seconds: float) -> void:
	var n := int(seconds / 0.05)
	for i in n:
		var e := InputEventScreenDrag.new()
		e.position = root.get_final_transform() * from.lerp(to, (i + 1.0) / n)
		e.relative = root.get_final_transform().basis_xform((to - from) / n)
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await wait(0.05)


func tap(at: Vector2) -> void:
	touch(at, true)
	await wait(0.05)
	touch(at, false)


func thing(id: String) -> Node3D:
	return main.home.things[int(main.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0].uid)]


func down() -> void:
	main.view.turn = -0.6
	await wait(1.0)
	_every = 0.35
	main.ashore.go_down()
	await wait(9.0)


func up() -> void:
	_on = false
	main.ashore.go_down()
	await wait(9.0)
	_on = true
	_every = 0.4
	main.ashore.go_up()
	await wait(11.0)


func stay() -> void:
	_on = false
	main.travel.go()
	await wait(8.0)
	main.travel._sweep = 0.0
	main.view.turn = main.travel.bearing(main.travel.place())
	await wait(1.0)
	_on = true
	_every = 0.4
	await tap(on_screen(main.travel.spot(main.travel.place(), 6.0)))
	await wait(6.0)


func ride() -> void:
	_on = false
	main.travel.go()
	await wait(8.0)
	main.sim.set_off(main.clock.now())
	_on = true
	_every = 6.0
	await wait(float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 100.0)


func drop() -> void:
	_every = 0.1
	var at := on_screen(thing("table").global_position + Vector3(0, 0.3, 0))
	touch(at, true)
	await wait(0.5)
	await slide(at, at + Vector2(-60, 160), 0.6)
	await wait(0.3)
	touch(at + Vector2(-60, 160), false)
	await wait(1.0)


func answer() -> void:
	_on = false
	main.travel.go()
	await wait(6.0)
	var p: String = main.travel.wish()
	main.travel._sweep = 0.0
	main.view.turn = main.travel.bearing(p) + 0.15
	await wait(1.0)
	_on = true
	_every = 0.3
	await tap(on_screen(Landmarks.point(p, 12.0)))
	await wait(8.0)


func wake() -> void:
	_every = 0.5
	await wait(1.0)
	await tap(Vector2(200, 300))
	await wait(1.5)
	await tap(on_screen(main.home.things[int(main.sim.state.home.plants[0].uid)].global_position + Vector3(0, 0.2, 0)))
	await wait(12.0)


func back() -> void:
	_on = false
	main.sim.state.home.plants[2].gift_ready_utc = main.clock.now() + 3600.0
	main.home.refresh()
	await wait(0.5)
	_on = true
	_every = 0.4
	if OS.has_environment("NIGHT"):
		main.light_override = "night"
	main.skip(8.0)
	await wait(6.0)


## Held and let go, then dragged right across the garden.
func lift() -> void:
	_every = 0.15
	var at := on_screen(thing("bench").global_position + Vector3(0, 0.3, 0))
	touch(at, true)
	await wait(0.7)
	touch(at, false)
	await wait(0.8)
	at = on_screen(thing("bench").global_position + Vector3(0, 0.3, 0))
	touch(at, true)
	await wait(0.4)
	await slide(at, at + Vector2(-20, 130), 1.2)
	await wait(0.3)
	touch(at + Vector2(-20, 130), false)
	await wait(0.7)


## A yes that it acts on at once.
func leave() -> void:
	main.sim.state.crab.rest_until_utc = 0.0
	main.sim.state.steps_seen.erase("nudged")
	await answer()
	_every = 0.6
	await wait(4.0)


## The first minutes as a new player who does what Nipper says. Names of the goals are printed with the time.
func opening() -> void:
	_every = 2.0
	await wait(1.5)
	await tap(Vector2(200, 300))
	await wait(4.0)
	await tap(on_screen(main.home.things[int(main.sim.state.home.plants[0].uid)].global_position + Vector3(0, 0.2, 0)))
	await wait(9.0)
	main.hud._sheet.get_child(4 if main.hud._sheet.get_child_count() > 4 else 3)
	main.sim.state.crab.name = "Biscuit"
	main.hud.close()
	main.set_mode(main.Mode.HOME)
	main.nipper.later(main.words.nipper.named)
	await wait(7.0)
	await touch_and_slide(Vector2(150, 380), Vector2(250, 380))
	await wait(5.0)
	await tap(main.hud.cog.get_global_rect().get_center())
	await wait(1.0)
	for b: Button in main.hud._sheet.find_children("*", "Button", true, false).slice(0, 4):
		await tap(b.get_global_rect().get_center())
		await wait(4.0)
	main.hud.close()
	await wait(12.0)


func touch_and_slide(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	await slide(from, to, 0.6)
	touch(to, false)


## Pulls a thing out of the satchel and lets it go, as after a drag. THING says what, or "seed:ID". HELP=1 taps it along.
func make() -> void:
	var id := OS.get_environment("THING") if OS.has_environment("THING") else "table"
	_every = float(OS.get_environment("EVERY")) if OS.has_environment("EVERY") else 0.15
	_on = false
	for item: Dictionary in main.sim.state.home.items.duplicate():
		if item.id not in ["lantern"]:
			main.sim.put_away(item)
	main.sim.state.bag.stored_items = []
	main.home.refresh()
	var how := "made"
	if id.begins_with("seed:"):
		id = id.trim_prefix("seed:")
		how = "seed"
		main.sim.state.bag.seeds[id] = 1
	main.view.zoom = 0.62
	await wait(1.0)
	main.hands.finger = Vector2(215, 560)
	main.hands.take_out(how, id)
	await wait(0.6)
	_on = true
	await wait(0.2)
	main.hands.let_go()
	var left := 12.0
	await wait(0.3)
	while main.chores.busy() and left > 0.0:
		if OS.has_environment("HELP"):
			await tap(on_screen(main.home.things[main.chores.jobs[0].uid].global_position + Vector3(0, 0.2, 0)))
		await wait(0.25)
		left -= 0.25
	print("%s took %.2f s" % [id, 12.0 - left])
	await wait(0.6)


## The loading picture giving way to the first scene.
func start() -> void:
	_every = 0.25
	await wait(2.5)


## On the beach with the last few things out of sight, touching about without finding them.
func lost() -> void:
	_every = 2.0
	_on = false
	main.ashore.go_down()
	while main.mode != main.Mode.SHORE:
		await wait(0.1)
	var spots: Array = main.sim.state.places[main.shore.place].spots
	for i in [0, 1, 2, 7]:
		if i < spots.size():
			main.sim.take(main.shore.place, i)
			main.shore.pickup_nodes[i].visible = false
	_on = true
	for i in 14:
		await tap(Vector2(150 + 90 * (i % 2), 620))
		await wait(2.6)


## Coming back the next day, and then sitting still.
func again() -> void:
	_every = 4.0
	main.clock.skipped += 9.0 * 3600.0
	main._come_back(main.clock.now())
	for i in 20:
		await wait(4.6)
		main.travel.untouched = 5.0


## Everything there is to sit or lie on, one after another, and off again.
func seats() -> void:
	_every = 0.5
	if OS.has_environment("NEAR"):
		main.view.zoom = float(OS.get_environment("NEAR"))
	var sim: Sim = main.sim
	for item: Dictionary in sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["washing_line", "rug"]):
		sim.state.home.items.erase(item)
	var hammock: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "tarp_shelter")[0].duplicate(true)
	hammock.merge({"uid": 990, "id": "hammock", "tile": [3, 0]}, true)
	sim.state.home.items.append(hammock)
	main.home.refresh()
	for id: String in ["tarp_shelter", "bench", "hammock"]:
		main._touch_thing(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == id)[0])
		await wait(4.5)


## Nipper up to something: HABIT=sea EVERY=1.5 FOR=20 FOLLOW=240
func habit() -> void:
	_on = false
	var what := OS.get_environment("HABIT")
	main.ideas_on = false
	if what == "play":
		(load("res://tests/crab_film.gd") as Script).fill(main, ["biscuit", "teacup", "garden"])
	main.nipper._place(main.free_tile_near(main.walker.tile + Vector2i(0, 2)))
	await wait(2.0)
	_every = float(OS.get_environment("EVERY"))
	_on = true
	match what:
		"say": main.nipper.ask()
		"sneeze": main.nipper.startle(main.crab.eyes_position())
		"glad": main.nipper.life.glad()
		"floor": main.person.action = "floor"
		"asleep": main.nipper.asleep = true
		"down": main.ashore.go_down()
		"seat": main.travel.go()
		_: print("%s: %s" % [what, main.nipper.life._begin(what)])
	await wait(float(OS.get_environment("FOR")))
	print("%s: %s %s %s at %.2v, sit %.2v" % [what, main.nipper.life.habit, main.nipper._path, main.nipper._tile, main.nipper.body.position, main.nipper.life._sit])
