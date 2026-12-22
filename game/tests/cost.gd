extends SceneTree
## Compares how long a frame takes with parts of the look turned off. Software drawing, so only the ratios mean anything.


func _initialize() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://cost.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var shots: Object = load("res://tests/shot.gd")
	shots.furnish(main)
	main.home.refresh()
	main.person.action = ""
	main.light_override = "day"
	main._set_mode(main.Mode.HOME)
	main.view.cut()
	await _time("everything")
	main.look._sun.shadow_enabled = false
	await _time("no shadows")
	main.look._sun.shadow_enabled = true
	main.look.finish.shader = Shader.new()
	await _time("no finish")
	main.look.stage.msaa_3d = Viewport.MSAA_DISABLED
	await _time("no edge smoothing")
	main.look._sea.visible = false
	await _time("and no sea")
	main.look._sky.visible = false
	await _time("and no sky")
	quit()


func _time(what: String) -> void:
	for i in 4:
		await process_frame
	var began := Time.get_ticks_usec()
	for i in 12:
		await process_frame
	print("%-18s %4.0f ms  %d draws %dk triangles" % [what, (Time.get_ticks_usec() - began) / 12000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0])
