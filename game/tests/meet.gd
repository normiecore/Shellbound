extends SceneTree
## Pictures of animals where they live, in the game itself: the view that a player has, then each of them from close by.
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile
##   --resolution 400x860 -s res://tests/meet.gd -- OUT.png PLACE_LIGHT [who=id,id:kind,...] [after=seconds] [turn=degrees] [stand=x,y] [regulars=yes] [things=id,id]
## PLACE is a landing, green_pool or home. Without `who` it is whoever the rules send. `regulars` pictures those who live there. `things` are all that stands in the garden.


func _initialize() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var name_: String = args.pop_front()
	var opt := {"who": "", "after": "3", "turn": "", "stand": "", "seed": "7", "regulars": "no", "things": ""}
	for a: String in args:
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed(int(opt.seed))
	var light := name_.get_slice("_", name_.get_slice_count("_") - 1)
	var place := name_.trim_suffix("_" + light)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://meet.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.light_override = light
	var shot: GDScript = load("res://tests/shot.gd")
	shot.furnish(main)
	var home_: Dictionary = main.sim.state.home
	if opt.things != "":
		home_.items = []
		home_.plants = []
	for id: String in opt.things.split(",", false):
		for i in 80:
			if main.sim.can_place(id, Vector2i(i % 10, i / 10), 0):
				home_.items.append({"id": id, "from_place": "long_sand", "skin": null, "uid": int(home_.next_uid), "tile": [i % 10, i / 10], "turn": 0, "placed_utc": 0.0, "placed_at": "long_sand", "memory": null})
				home_.next_uid = int(home_.next_uid) + 1
				break
	main.sim.state.visit.number = int(opt.seed)
	main.cover.visible = false
	main.crabs.close_book()
	main.home.refresh()
	main.home.show_animals()
	main.set_mode(main.Mode.HOME)
	if place != "home":
		main.sim.state.crab.place = "long_sand" if place == "iceberg" else Shore.OUTER.get(place, place)
		main.sim.state.crab.whims = {}
		main.sim._choose_heading(main.clock.now())
		var pose: Array = main.crab_pose()
		main.crab.jump_to(pose[0], pose[1])
		if place == "iceberg":
			Berg.arrive(main.sim, main.clock.now())
	var asked := []
	for w: String in (opt.who as String).split(",", false):
		var id := w.get_slice(":", 0)
		for where: Dictionary in Wildlife.all()[id].where:
			if where.place == place:
				asked.append({"id": id, "kind": w.get_slice(":", 1).to_int() if ":" in w else 0, "spot": where.spot, "count": int(where.get("most", 1))})
				break
	if not asked.is_empty():
		main.wildlife._drawn["%s %d %s" % [place, int(main.sim.state.visit.number), light]] = asked
	for i in 3:
		await process_frame
	if place != "home":
		main.ashore.go_down()
		for i in 4000:
			if main.mode == main.Mode.SHORE:
				break
			await process_frame
		if place == "green_pool" and opt.stand == "":
			opt.stand = "7,-4"
		if place == "iceberg" and opt.stand == "":
			opt.stand = "-2,13"
	if opt.stand != "":
		var tile := Vector2i(opt.stand.get_slice(",", 0).to_int(), opt.stand.get_slice(",", 1).to_int())
		if place == "home":
			main.walker.enter(tile, main.home.tile_middle, main.open_at_home)
		else:
			main.walker.enter(tile, main.shore.at, main.shore.can_walk)
		await create_timer(1.2).timeout
	main.view.recentre()
	if opt.turn != "":
		main.view.turn = deg_to_rad(opt.turn.to_float())
	main.view.cut()
	await create_timer(opt.after.to_float()).timeout
	main.cover.visible = false
	await RenderingServer.frame_post_draw
	var whole := root.get_texture().get_image()
	whole.convert(Image.FORMAT_RGB8)
	var c: Critters = main.wildlife.at_home
	if place != "home":
		if place == "iceberg":
			c = main.wildlife.on_ice
		for beach: Shore in main.wildlife.ashore:
			if beach.place == place:
				c = main.wildlife.ashore[beach]
	while not c.all_here():
		await process_frame
	print("%d draws, %dk triangles" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
	var them := []  # Each its middle, which way it faces, its size and a name.
	for one: Critters.One in c.ones:
		them.append([one.middle(), one.node.global_basis.z, one.size, "%s:%d %s %s at %s" % [one.id, one.kind, one.spot, one.act, one.node.position]])
	if opt.regulars == "yes":
		them.clear()
		var life: Dictionary = main.home.animals if place == "home" else {}
		for beach: Shore in main.wildlife.ashore:
			if beach.place == place:
				life = beach.animals
		for id: String in life:
			for a: Animal in (life[id] as Node3D).find_children("*", "Animal", true, false) + ([life[id]] if life[id] is Animal else []):
				if a.is_visible_in_tree():
					var size := float(a.about.size) * a.scale.x
					them.append([a.global_transform * Vector3(0, float(a.about.size) * (-0.5 if id == "flying_fox" else 0.4), 0), a.global_basis.z, size, "%s at %s" % [id, a.global_position]])
	var side := 320
	var cols := 5
	var sheet := Image.create(400 + cols * side, maxi(860, ceili(them.size() / float(cols)) * side), false, Image.FORMAT_RGB8)
	sheet.blit_rect(whole, Rect2i(0, 0, 400, 860), Vector2i.ZERO)
	var camera := Camera3D.new()
	camera.fov = 26.0
	main.look.stage.add_child(camera)
	camera.current = true
	main.hud.visible = false
	main.set_process(false)  # Everybody holds still for their picture.
	for i in them.size():
		var p: Vector3 = them[i][0]
		var to := ((them[i][1] as Vector3).normalized().rotated(Vector3.UP, 0.7) + Vector3(0, 0.42, 0)).normalized()
		camera.look_at_from_position(p + to * (float(them[i][2]) * 2.6 + 0.9), p)
		for n in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := main.look.stage.get_texture().get_image() as Image
		picture.convert(Image.FORMAT_RGB8)
		var w := picture.get_width()
		var h := picture.get_height()
		picture = picture.get_region(Rect2i(0, (h - w) / 2, w, w))
		picture.resize(side, side)
		sheet.blit_rect(picture, Rect2i(0, 0, side, side), Vector2i(400 + (i % cols) * side, (i / cols) * side))
		print(i, " ", them[i][3])
	sheet.save_png(out)
	quit()
