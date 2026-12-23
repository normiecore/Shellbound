extends "res://tests/shot.gd"
## Circles the crab, so that its shell can be seen from every side: 8 views round it, 45 degrees apart, on one sheet.
## ... -s res://tests/shell_ring.gd -- OUT.png [STATE] [pitch=20] [far=34] [at=-3.5] [bare] [tuck] [turns=0,45]
## STATE is one of shot.gd's, such as built_day. `bare` hides the home, `tuck` has the crab hide.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var state := "built_day"
	var set_to := {"pitch": 20.0, "far": 34.0, "at": -3.5, "up": 6.5}
	var turns := PackedFloat64Array([0, 45, 90, 135, 180, 225, 270, 315])
	for a: String in args.slice(1):
		var two := a.split("=")
		if two[0] == "turns":
			turns = two[1].split_floats(",")
		elif two.size() == 2:
			set_to[two[0]] = two[1].to_float()
		elif a not in ["bare", "tuck"]:
			state = a
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://ring.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	await _set_up(main, state)
	for i in 30:
		await process_frame
	if "tuck" in args:
		main.crab.tuck_for = 1000.0
		for i in 60:
			await process_frame
	main.hud.hush()
	main.hud.visible = false
	if "bare" in args:
		main.home.visible = false
		main.person.visible = false
	main.set_process(false)
	main.view.set_process(false)
	var size := root.get_texture().get_size() / 2
	var columns := mini(4, turns.size())
	var sheet := Image.create(int(size.x) * columns, int(size.y) * ceili(turns.size() / 4.0), false, Image.FORMAT_RGB8)
	var middle: Vector3 = main.crab.global_transform * (Vector3(0, set_to.up, set_to.at) / CrabModel.SIZE)
	for i in turns.size():
		var way := Basis(Vector3.UP, main.crab.yaw() + deg_to_rad(turns[i])) * Basis(Vector3.RIGHT, -deg_to_rad(set_to.pitch))
		main.view.fov = 44.0
		main.view.look_at_from_position(middle + way * Vector3(0, 0, set_to.far), middle)
		main.look.light_scene(Look.hour_of("day"), main.view, set_to.far, 0.0)
		for n in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(int(size.x), int(size.y), Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), Vector2i(i % 4, i / 4) * Vector2i(size))
	sheet.save_png(args[0])
	quit()
