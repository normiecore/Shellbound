extends "res://tests/shot.gd"
## Takes the App Store's pictures: the real game, as a player has it, at the size Apple asks for (1320 x 2868).
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1400x3000x24" godot --path game --rendering-driver vulkan
##   --rendering-method mobile --resolution 390x844 -s res://tests/store_pictures.gd -- OUT_FOLDER NAME...
## NAME is one from shot.gd, such as home_day. Ask for "built" and other terraces last: they stay for the pictures after.
## Take "prow" in a run of its own. SMALL=1 keeps them phone-sized, for choosing. Everything is set up small and only the last
## frames are drawn large, because this machine has no graphics card.


func _initialize() -> void:
	ProjectSettings.set_setting("shellbound/test_version", false)  # No frame count in the corner.
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://store_%d.json" % OS.get_process_id())
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	main.weather.want = "clear"  # Rain or mist would hide the place.
	for shot: String in args.slice(1):
		root.size = Vector2i(390, 844)
		if shot.begins_with("prow"):  # The way with a clear view ahead, not one behind the crab's eyes.
			main.sim.state.crab.next_place = "washing_cove"
		main.ideas_on = false  # As with Settings > Ideas off, so the picture isn't about one small job.
		await _set_up(main, shot)
		if not main.hud.is_open() and not main.postcards.is_open():
			main.hud.hush()
		if shot == "book":
			_fill_book(main)
		var until := Time.get_ticks_msec() + 2500
		while Time.get_ticks_msec() < until:
			if shot.begins_with("look"):  # The crab looks at whoever is looking at it.
				main.travel.busy = true
				main.crab.look_at_point(main.view.global_position, 60.0)
			await process_frame
		if not main.hud.is_open() and not main.postcards.is_open():
			main.hud.hush()
			await create_timer(0.6).timeout
		if not OS.has_environment("SMALL"):
			root.size = Vector2i(1320, 2868)
		for i in 5:
			main.crab._blink = 2.0  # Eyes open.
			await process_frame
		main.travel.busy = false
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)  # Apple refuses a see-through layer.
		picture.save_png("%s/%s.png" % [args[0], shot])
		print("%s %s" % [shot, picture.get_size()])
	quit()


## A book some weeks in: more than half the kinds met.
func _fill_book(main: Node) -> void:
	main.crabs.close_book()
	for id: String in ["biscuit", "pebble", "dapple", "reed", "moss", "straw", "barnacle", "bottle", "fernlet", "bell", "ember", "frost", "stargazer"]:
		load("res://tests/crab_film.gd").fill(main, [id], ["grown"])
	main.crabs.open_book("kinds")
