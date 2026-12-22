extends SceneTree
## Takes pictures of the game in chosen states, for looking at during development.
## xvfb-run godot --path game --rendering-driver opengl3 -s res://tests/shot.gd -- OUT_FOLDER NAME...


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://shot.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	print("ready after %d ms" % Time.get_ticks_msec())
	for shot: String in args.slice(1):
		await _set_up(main, shot)
		for i in 40:
			await process_frame
		var began := Time.get_ticks_usec()
		for i in 10:
			await process_frame
		var each := (Time.get_ticks_usec() - began) / 10000.0
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], shot])
		print("%s: %.0f ms, %d draws, %dk triangles" % [shot, each, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	quit()


static func furnish(main: Node) -> void:
	var sim: Sim = main.sim
	var now: float = main.clock.now()
	if sim.seen("water"):
		return
	for step: String in ["water", "shore", "made", "planted", "met", "nudged"]:
		sim.mark_seen(step)
	sim.state.crab.name = "Biscuit"
	main._approach = 0.0
	sim.care(sim.state.home.plants[0], now - 200)
	sim.state.bag.materials = {"driftwood": 60, "stone": 60, "fibre": 60}
	var layout := [["tarp_shelter", 0, 0, 0], ["washing_line", 3, 0, 0], ["lantern", 2, 2, 0], ["bench", 3, 3, 0], ["water_bowl", 5, 2, 0], ["rug", 3, 1, 0],
		["table", 4, 1, 0], ["pot", 0, 5, 0], ["flat_stone", 2, 5, 0], ["path", 5, 5, 0], ["path", 5, 4, 0], ["path", 4, 4, 0]]
	for l: Array in layout:
		if sim.stored_count(l[0]) == 0:
			sim.make(l[0])
		sim.place_stored(l[0], Vector2i(l[1], l[2]), l[3], now)
	for p: Array in [["moonflower", 0, 3], ["moonflower", 1, 5], ["taro", 0, 5], ["taro", 1, 2], ["sea_spinach", 0, 4], ["sea_spinach", 1, 4], ["pigface", 3, 5]]:
		sim.state.bag.seeds[p[0]] = 1
		sim.plant_seed(p[0], Vector2i(p[1], p[2]), now - 400000)
	sim.state.creatures = {"crablets": {"step": "settled", "since_utc": now, "home_uid": null}, "tree_frog": {"step": "settled", "since_utc": now, "home_uid": null},
		"hawk_moths": {"step": "settled", "since_utc": now, "home_uid": null}}
	sim.state.visit.creature_stepped = true
	sim.tick(now)


func _set_up(main: Node, shot: String) -> void:
	var parts := shot.split("_")
	main.light_override = parts[-1] if parts[-1] in ["dawn", "day", "dusk", "night"] else "day"
	main.hud.close()
	if parts[0] == "wake":
		return
	furnish(main)
	main.home.refresh()
	main.home.show_animals()
	if main.shore:
		main._leave_shore_now()
	main._set_mode(main.Mode.HOME)
	main.person.action = ""
	match parts[0]:
		"crab":
			main._set_mode(main.Mode.CRAB)
			main._open_crab()
		"look":
			main._set_mode(main.Mode.LOOKING)
		"make":
			main._on_hud("make")
		"bag":
			main._on_hud("bag")
		"placing":
			main.sim.make("hammock")
			main._start_placing({"id": "hammock", "how": "made"})
		"terrace":
			main.sim.state.home.terraces = ["terrace_1", "terrace_2"]
			main.home.open_terrace("terrace_2")
			main.walker.enter(Vector2i(2, -2), main.home.tile_middle, main._open_at_home)
		"beach", "river", "cove":
			main.sim.state.crab.place = {"beach": "long_sand", "river": "river_mouth", "cove": "washing_cove"}[parts[0]]
			main.sim.state.crab.whims = {}
			main.sim._choose_heading(main.clock.now())
			var pose: Array = main._crab_pose()
			main.crab.jump_to(pose[0], pose[1])
			main._go_down()
			while main.mode != main.Mode.SHORE or main._page > 0.0:
				await process_frame
			if "mid" in parts:
				main.person.position = main.shore.at(Vector2i(7, 8))
				main.walker.tile = Vector2i(7, 8)
	main._page = 0.0
	main.view.recentre()
	for p: String in parts:  # t90 turns the camera 90 degrees, z50 halves the distance.
		if p.length() > 1 and p.substr(1).is_valid_int():
			if p[0] == "t":
				main.view.turn = deg_to_rad(p.substr(1).to_int())
			elif p[0] == "z":
				main.view.zoom = p.substr(1).to_int() / 100.0
	main.view.cut()
