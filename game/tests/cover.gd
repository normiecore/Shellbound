extends SceneTree
## Makes the picture shown while the game starts, from the game itself. The words are added by tools/make_cover.py.
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 390x844 -s res://tests/cover.gd -- OUT.png [LIGHT] [WIDTH]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://cover.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var shots: Script = load("res://tests/shot.gd")
	shots.furnish(main)
	main.light_override = args[1] if args.size() > 1 else "dawn"
	main.sim.state.crab.place = "long_sand"
	main.home.refresh()
	main.home.show_animals()
	main.set_mode(main.Mode.HOME)
	main.person.action = ""
	main.walker.enter(Vector2i(3, 5), main.home.tile_middle, main.open_at_home)
	main.person.rotation.y = -0.2
	main.nipper._place(Vector2i(4, 5))
	main._page = 0.0
	main.view.cut()
	for i in 20:
		await process_frame
	main.hud.visible = false
	main.set_process(false)
	main.crab.drowsy = false
	main.crab.sit = 0.0
	main.crab.stare = 1.0
	main.crab.wander = -1
	main.crab.happy = 0.0
	main.crab.duck = [0.0, 0.0] as Array[float]
	# Nose to tail on a long phone, with sky left for the name.
	var turn := float(args[3]) if args.size() > 3 else 0.35
	var middle: Vector3 = main.crab.to_global(Vector3(0, 5.2, 2.0)) if main.crab.scale.x < 1.5 else main.crab.position + Vector3(0, 7.0, 0)
	var yaw: float = main.crab.yaw() + turn
	main.view.fov = 40.0
	main.view.v_offset = 0.0
	main.view.position = middle + Vector3(sin(yaw), 0.24, cos(yaw)) * (float(args[4]) if args.size() > 4 else 52.0)
	main.view.look_at(middle + Vector3(0, 5.0, 0))
	for i in 90:
		var pose: Array = main.crab_pose()
		main.crab._blink = 3.0
		main.crab.look_at_point(main.view.position, 1.0)
		main.crab.step(0.05, pose[0], pose[1])
		await process_frame
	var wide := int(args[2]) if args.size() > 2 else 390
	main.look.stage.size = Vector2i(wide, wide * 13 / 6)
	main.look.stage.size_2d_override = Vector2i(390, 845)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	main.look.stage.get_texture().get_image().save_png(args[0])
	quit()
