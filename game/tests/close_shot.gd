extends SceneTree
## Pictures of talking to somebody up close: before, on the way in, close, and back again.
## xvfb-run -a godot --path game --rendering-driver vulkan --rendering-method mobile --resolution 400x860 --fixed-fps 30
##   -s res://tests/close_shot.gd -- OUT_FOLDER PLACE_LIGHT WHO[,WHO...] [film]
## WHO is an animal in wildlife.json, crab:KIND, folk:ID or regular:ID. `film` keeps every frame. STILL=1 is for less movement, ZOOM=1 for the view that flies, TEXT=1.45 for larger words.

var main: Node
var out := ""
var film := false
var n := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	film = args.size() > 3
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://close_%s.json" % args[2].replace(":", "_").left(20))
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var light: String = args[1].get_slice("_", args[1].get_slice_count("_") - 1)
	var place: String = args[1].trim_suffix("_" + light)
	main.light_override = light
	var shot: GDScript = load("res://tests/shot.gd")
	shot.furnish(main)
	main.sim.state.options = {"still": OS.has_environment("STILL"), "zoom": OS.has_environment("ZOOM"), "text": float(OS.get_environment("TEXT")) if OS.has_environment("TEXT") else 1.0}
	main.apply_wishes()
	main.sim.state.visit.number = 7
	main.cover.visible = false
	main.crabs.close_book()
	var who: PackedStringArray = args[2].split(",")
	for w: String in who:
		if w.begins_with("crab:"):
			main.sim.crabs.data.waiting.long_sand = {"kind": w.get_slice(":", 1), "glaze": 0, "from_utc": 0.0, "met": true, "shell": "shell_smooth"}
			main.sim.crabs.bring_home("long_sand", main.clock.now())
	main.home.refresh()
	main.home.show_animals()
	main.set_mode(main.Mode.HOME)
	main._page = 0.0
	var asked := []
	for w: String in who:
		if ":" in w:
			continue
		for where: Dictionary in Wildlife.all()[w].where:
			if where.place == place:
				asked.append({"id": w, "kind": 0, "spot": where.spot, "count": 1})
				break
	if not asked.is_empty():
		main.wildlife._drawn["%s %d %s" % [place, 7, light]] = asked
	if place != "home":
		main.sim.state.crab.place = place
		var pose: Array = main.crab_pose()
		main.crab.jump_to(pose[0], pose[1])
		for w: String in who:
			if w.begins_with("folk:"):
				for p: String in Folk.of(main.sim).about:
					Folk.of(main.sim).about[p].erase(w.get_slice(":", 1))
				Folk.of(main.sim).about[place] = [w.get_slice(":", 1)]
		await wait(1.0)
		main.ashore.go_down()
		while main.mode != main.Mode.SHORE:
			await process_frame
	main.view.cut()
	await wait(5.0)
	for w: String in who:
		main.hud.hush()
		await one(w)
	quit()


func one(w: String) -> void:
	var called := w.replace(":", "_")
	await picture(called + "_0_before")
	var tap := Vector2.INF
	if w.begins_with("folk:"):
		var id := w.get_slice(":", 1)
		main.walker.go([main.shore.spot(id)] as Array[Vector2i], true, main.islanders.talk.bind(id))
	elif w == "nipper:":
		main.nipper.ask()
	elif w.begins_with("crab:"):
		main.crabs.pet(main.crabs.at_home.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p.c.kind == w.get_slice(":", 1))[0])
	elif w.begins_with("regular:"):
		var id := w.get_slice(":", 1)
		var on: Dictionary = main.shore.animals if main.shore else main.home.animals
		main.wildlife.regular(on[id], id, "Something about it that is about as long as these lines usually are.")
	else:
		var group: Critters = main.wildlife.ashore[main.ashore.part()] if main.shore else main.wildlife.at_home
		var found: Array = group.ones.filter(func(o: Critters.One) -> bool: return o.id == w)
		if found.is_empty():
			print(w, " is not there")
			return
		main.wildlife._touch(found[0], group)
	for i in 240:
		if main.close.is_on():
			break
		await process_frame
		await keep()
	await wait(0.3)
	await picture(called + "_1_in")
	await wait(2.2)
	await picture(called + "_2_close")
	for i in 6:
		if not main.hud.has_bubble():
			break
		main.hud.touched_at = Vector2.ZERO
		main.hud._outside.call()
		await wait(0.8)
		if main.close.is_on():
			await picture(called + "_3_%d" % i)
	if main.hud.is_open():
		main.hud.close()
	await wait(2.5)
	await picture(called + "_4_after")


func wait(seconds: float) -> void:
	for i in ceili(seconds * float(OS.get_environment("FPS") if OS.has_environment("FPS") else "15")):
		await process_frame
		await keep()


func keep() -> void:
	if film and main.mode != main.Mode.MOVING:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [out, n], 0.9)
		n += 1


func picture(called: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, called])
	print(called, ": ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
