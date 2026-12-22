extends "res://tests/cost.gd"
## What seven small crabs add to a frame at home. Software drawing, so only the ratios mean anything.


func _initialize() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://crab_cost.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	load("res://tests/shot.gd").furnish(main)
	main.home.refresh()
	main.person.action = ""
	main._page = 0.0
	main.cover.visible = false
	main.light_override = "day"
	main.set_mode(main.Mode.HOME)
	main.view.cut()
	load("res://tests/crab_film.gd").fill(main, ["garden", "teacup", "berry", "reed", "musicbox", "lantern_keeper", "barnacle"])
	for i in 60:
		await process_frame
	var group: SmallCrabs = main.crabs.at_home
	print(group.pals.size(), " crabs")
	for n in 5:
		group.visible = false
		await _time("without")
		group.visible = true
		await _time("with crabs")
	quit()
