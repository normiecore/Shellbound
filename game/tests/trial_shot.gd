extends "res://tests/shot.gd"
## Pictures of the rough trial in world/trial_build.gd: OUT NAME... where a name is SCENE[_hour][_tDEG][_zPERCENT][_pDEG]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://trial.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var trial: TrialBuild = null
	var had := ""
	for shot: String in args.slice(1):
		seed(7)
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var parts := shot.split("_")
		var hour := "day"
		for h: String in ["dawn", "dusk", "night"]:
			if h in parts:
				hour = h
		if had != parts[0]:
			had = parts[0]
			TrialBuild.clear()
			await _set_up(main, "home_day")
			if trial:
				trial.queue_free()
			_lay(main, parts[0])
			trial = TrialBuild.new()
			main.home.add_child(trial)
			TrialBuild.settle()
			trial.build(main.home)
			if parts[0] in ["tall", "grand"]:
				trial.chimney(Vector3(1.25 - 2.8, 9.7 + 5.0, 0.2 - 5.5 + Home.FRONT + 0.3), 1.9)
			main.home.refresh()
			main.home.show_animals()
		main.light_override = hour
		var stand := Vector2i(3, 5)
		for p: String in parts:
			if p.begins_with("at-"):
				stand = Vector2i(p.split("-")[1].to_int(), p.split("-")[2].to_int())
			elif p.begins_with("up-"):
				stand = Vector2i(p.split("-")[1].to_int() + 100, p.split("-")[2].to_int())
		main.walker.enter(stand, main.home.tile_middle, main.open_at_home)
		main.person.rotation.y = -0.4
		main.hud.hush()
		main.view.recentre()
		for p: String in parts:
			if p.length() > 1 and p.substr(1).is_valid_int():
				match p[0]:
					"t": main.view.turn = deg_to_rad(p.substr(1).to_int())
					"z": main.view.zoom = p.substr(1).to_int() / 100.0
					"p": main.view.tilt = deg_to_rad(p.substr(1).to_int())
			if p.begins_with("s-"):  # Slid along, in tenths: s-X-Z, with m for minus.
				var n := p.replace("m", "-").split("-", true, 1)[1].split(",")
				main.view.slide = Vector3(n[0].to_float() * 0.1, 0, n[1].to_float() * 0.1)
		main.hud._fps.visible = false
		main.view.cut()
		if had in ["mockroom", "mockland"]:
			main.home.stake_out(MOCK[had])
		for i in 70:
			if main.look.stage.render_target_update_mode == SubViewport.UPDATE_DISABLED:
				trial.look_in(main.person.position, main.home.to_local(main.view.global_position))
			await process_frame
		main.hud.hush()
		main.hud.set_goal("")
		main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], shot])
		print("PLACE %s %d %d" % [shot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()


func _thing(main: Node, id: String, tile: Vector2i, turn := 0) -> void:
	var sim: Sim = main.sim
	sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	if sim.place_stored(id, tile, turn, main.clock.now()).is_empty():
		print("no room for %s at %s" % [id, tile])


func _plant(main: Node, id: String, tile: Vector2i) -> void:
	main.sim.state.bag.seeds[id] = 1
	if main.sim.plant_seed(id, tile, main.clock.now() - 4000000).is_empty():
		print("no room for plant %s at %s" % [id, tile])


func _lay(main: Node, scene: String) -> void:
	var sim: Sim = main.sim
	sim.state.home.items = []
	sim.state.home.plants = []
	sim.state.home.terraces = ["terrace_1"]
	if scene in ["grand"]:
		sim.state.home.terraces = ["terrace_1", "terrace_2"]
		if main.home._crusts.has("terrace_2"):
			main.home.open_terrace("terrace_2")
	for t: Vector2i in ([Vector2i(6, 0), Vector2i(7, 0), Vector2i(6, 1), Vector2i(7, 1), Vector2i(6, 2), Vector2i(7, 2), Vector2i(6, 3), Vector2i(7, 3), Vector2i(6, 4), Vector2i(7, 4)] if scene != "plain" else []):
		_thing(main, "boards", t)
	var T := TrialBuild
	match scene:
		"plain":
			pass
		"swatch":
			var kinds := ["grass", "meadow", "sand", "stone", "moss", "shingle"]
			for x in 6:
				for y in 6:
					T.land[Vector2i(x, y)] = kinds[x] if y < 3 else ["pond", "soil", "grass"][x / 2]
		"mats":
			var looks := [["timber", "tile", 0], ["stone", "thatch", 3], ["coral", "scale", 6]]
			for l: Array in looks:
				for x in 2:
					T.walls.append([Vector2i(l[2] + x, 0), 0, l[0], "wall"])
					T.walls.append([Vector2i(l[2] + x, 1), 2, l[0], ["window", "door"][x]])
					T.walls.append([Vector2i(l[2], x), 3, l[0], "window" if x else "wall"])
					T.walls.append([Vector2i(l[2] + 1, x), 1, l[0], "window" if x else "wall"])
				T.roofs.append([Rect2i(l[2], 0, 2, 2), 1, l[1], "gable" if l[1] != "scale" else "spire"])
		"mockland", "mockroom":
			_plant(main, "taro", Vector2i(3, 4))
			_plant(main, "pigface", Vector2i(1, 4))
			_plant(main, "paper_daisy", Vector2i(0, 3))
			_thing(main, "bench", Vector2i(0, 5) if scene == "mockland" else Vector2i(3, 3))
			_thing(main, "lantern", Vector2i(4, 2))
			for t: Vector2i in [Vector2i(6, 4), Vector2i(7, 4)] if scene == "mockland" else []:
				T.land[t] = "sand"
		"land":
			for t: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)]:
				T.land[t] = "meadow"
				T.raised[t] = 2 if t.y == 0 or t.x == 0 and t.y == 1 else 1
			T.raised[Vector2i(0, 2)] = 1
			for t: Vector2i in [Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0)]:
				T.land[t] = "moss"
				T.raised[t] = 1
			for t: Vector2i in [Vector2i(5, 1), Vector2i(4, 1), Vector2i(4, 2), Vector2i(5, 2)]:
				T.land[t] = "pond"
			for t: Vector2i in [Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5), Vector2i(4, 4), Vector2i(5, 4), Vector2i(5, 3)]:
				T.land[t] = "sand"
			for t: Vector2i in [Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4), Vector2i(2, 5)]:
				T.land[t] = "stone"
			T.ramps[Vector2i(2, 1)] = [Vector2i(0, -1), "stone", 0.0, 0.5]
			T.raised[Vector2i(2, 0)] = 1
			T.ramps[Vector2i(1, 2)] = [Vector2i(0, -1), "ramp", 0.0, 0.5]
			_plant(main, "grass_tree", Vector2i(0, 0))
			_plant(main, "paper_daisy", Vector2i(1, 1))
			_plant(main, "nest_fern", Vector2i(4, 0))
			_plant(main, "coast_rosemary", Vector2i(0, 1))
			_plant(main, "taro", Vector2i(3, 2))
			_plant(main, "coconut", Vector2i(5, 5))
			_plant(main, "pigface", Vector2i(3, 4))
			_thing(main, "bench", Vector2i(0, 4), 1)
			_thing(main, "lantern", Vector2i(3, 1))
			_thing(main, "deck_chair", Vector2i(4, 4))
			_thing(main, "small_sandcastle", Vector2i(4, 5))
			_thing(main, "harbour_lamp", Vector2i(7, 1))
			_thing(main, "telescope", Vector2i(7, 3))
		"room", "tall", "grand":
			_house(main, scene)


const MOCK := {"mockroom": [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	"mockland": [Vector2i(6, 1), Vector2i(7, 1), Vector2i(6, 2), Vector2i(7, 2), Vector2i(6, 3), Vector2i(7, 3)]}


func _house(main: Node, scene: String) -> void:
	var T := TrialBuild
	var W := "timber"
	# A room of 3 by 2 at the back, its door towards the crab's face.
	for x in 3:
		T.walls.append([Vector2i(x, 0), 0, W, "window" if x == 1 else "wall"])
		T.walls.append([Vector2i(x, 1), 2, W, ["window", "door", "window"][x]])
		for y in 2:
			T.land[Vector2i(x, y)] = "stone"
	for y in 2:
		T.walls.append([Vector2i(0, y), 3, W, "wall" if y else "window"])
		T.walls.append([Vector2i(2, y), 1, W, "wall" if y == 0 else "window"])
	_thing(main, "stove", Vector2i(0, 0))
	_thing(main, "table", Vector2i(2, 0))
	_thing(main, "woven_rug", Vector2i(1, 0))
	if scene == "room":
		T.roofs.append([Rect2i(0, 0, 3, 2), 1, "tile", "gable"])
		_yard(main, false)
		return
	# A floor above, larger than the room, with a balcony, a second room and a turret.
	for x in 5:
		for y in 2:
			T.above[T.up(Vector2i(x, y))] = true
	for x: int in [0, 1, 2]:
		T.above[T.up(Vector2i(x, 2))] = true
	if "above" not in main.sim.state.home.terraces:
		main.sim.state.home.terraces.append("above")
	for x in 2:
		T.walls.append([T.up(Vector2i(x, 0)), 0, "coral", "window"])
		T.walls.append([T.up(Vector2i(x, 1)), 2, "coral", ["window", "door"][x]])
	for y in 2:
		T.walls.append([T.up(Vector2i(0, y)), 3, "coral", "window" if y else "wall"])
		T.walls.append([T.up(Vector2i(1, y)), 1, "coral", "wall" if y else "window"])
	T.roofs.append([Rect2i(0, 0, 2, 2), 2, "tile", "gable"])
	T.walls.append([T.up(Vector2i(4, 0)), 0, "blue", "window"])
	T.walls.append([T.up(Vector2i(4, 0)), 1, "blue", "window"])
	T.walls.append([T.up(Vector2i(4, 0)), 2, "blue", "door"])
	T.walls.append([T.up(Vector2i(4, 0)), 3, "blue", "wall"])
	T.roofs.append([Rect2i(4, 0, 1, 1), 2, "scale", "spire"])
	for x: int in [0, 1, 2]:
		T.walls.append([T.up(Vector2i(x, 2)), 2, W, "rail"])
	T.walls.append([T.up(Vector2i(0, 2)), 3, W, "rail"])
	T.walls.append([T.up(Vector2i(2, 2)), 1, W, "rail"])
	T.walls.append([T.up(Vector2i(3, 1)), 2, W, "rail"])
	T.walls.append([T.up(Vector2i(4, 1)), 2, W, "rail"])
	T.walls.append([T.up(Vector2i(2, 0)), 0, W, "rail"])
	T.walls.append([T.up(Vector2i(3, 0)), 0, W, "rail"])
	T.ramps[Vector2i(7, 1)] = [Vector2i(-1, 0), "wood", 0.0, STOREY3]
	T.ramps[Vector2i(6, 1)] = [Vector2i(-1, 0), "wood", STOREY3, STOREY3 * 2.0]
	T.ramps[Vector2i(5, 1)] = [Vector2i(-1, 0), "wood", STOREY3 * 2.0, TrialBuild.STOREY]
	_thing(main, "bed", T.up(Vector2i(0, 0)))
	_thing(main, "floor_lamp", T.up(Vector2i(1, 1)) if false else T.up(Vector2i(0, 1)))
	_thing(main, "rocking_chair", T.up(Vector2i(3, 0)))
	_thing(main, "pot", T.up(Vector2i(0, 2)))
	_plant(main, "pigface", T.up(Vector2i(0, 2)))
	_thing(main, "telescope", T.up(Vector2i(2, 2)))
	_thing(main, "lantern", T.up(Vector2i(2, 0)))
	_yard(main, true)
	if scene == "grand":
		_plant(main, "banksia", Vector2i(0, -2))
		_plant(main, "coconut", Vector2i(6, -3))
		_plant(main, "grass_tree", Vector2i(5, -1))
		_thing(main, "weathervane", Vector2i(3, -1))


const STOREY3 := TrialBuild.STOREY / 3.0


func _yard(main: Node, tall: bool) -> void:
	var T := TrialBuild
	for t: Vector2i in [Vector2i(4, 5), Vector2i(5, 5), Vector2i(5, 4), Vector2i(4, 4)]:
		T.land[t] = "pond" if t.x == 5 else "sand"
	for t: Vector2i in [Vector2i(1, 2), Vector2i(1, 3), Vector2i(1, 4), Vector2i(2, 4)]:
		T.land[t] = "stone"
	for t: Vector2i in [Vector2i(0, 4), Vector2i(0, 5), Vector2i(1, 5)]:
		T.land[t] = "meadow"
		T.raised[t] = 1
	_plant(main, "finger_lime", Vector2i(0, 5))
	_plant(main, "paper_daisy", Vector2i(0, 4))
	_plant(main, "pigface", Vector2i(1, 5))
	_plant(main, "taro", Vector2i(3, 3))
	_plant(main, "sea_spinach", Vector2i(3, 4))
	_thing(main, "bench", Vector2i(2, 2) if tall else Vector2i(4, 1))
	_thing(main, "lantern", Vector2i(0, 3))
	_thing(main, "deck_chair", Vector2i(4, 5))
	_thing(main, "harbour_lamp", Vector2i(7, 4))
	_thing(main, "fire_ring", Vector2i(5, 3))
