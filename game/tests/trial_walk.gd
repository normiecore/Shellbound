extends "res://tests/trial_shot.gd"
## Whether the rough trial can be walked and touched: up the flight, through the door, not through the walls.


func _initialize() -> void:
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://trial.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	await _set_up(main, "home_day")
	_lay(main, "tall")
	var trial := TrialBuild.new()
	main.home.add_child(trial)
	TrialBuild.settle()
	trial.build(main.home)
	main.home.refresh()
	var w: Walker = main.walker
	print("WALK links ", TrialBuild.links)
	for t: Vector2i in [Vector2i(6, 2), Vector2i(7, 2), Vector2i(7, 1), Vector2i(6, 1), Vector2i(5, 1), Vector2i(104, 1), Vector2i(103, 1), Vector2i(102, 1), Vector2i(102, 2), Vector2i(101, 2), Vector2i(104, 0)]:
		print("WALK open ", t, main.open_at_home(t), main.home.tile_middle(t), main.sim.item_at(t).get("id"))
	for to: Array in [["indoors", Vector2i(1, 1)], ["balcony", TrialBuild.up(Vector2i(1, 2))], ["bedroom", TrialBuild.up(Vector2i(1, 0))], ["turret", TrialBuild.up(Vector2i(4, 0))], ["bed corner of the bank", Vector2i(2, 5)]]:
		w.enter(Vector2i(4, 4), main.home.tile_middle, main.open_at_home)
		var way := w.find_path(w.tile, {to[1]: true})
		print("WALK %s: %s" % [to[0], way])
		if way.is_empty():
			continue
		w.go([to[1]] as Array[Vector2i], false)
		var frames := 0
		while w.is_walking() and frames < 900:
			frames += 1
			await process_frame
		print("   there after %.1f s at %s, wanted %s" % [frames / 15.0, main.person.position, main.home.tile_middle(to[1])])
	main.view.recentre()
	main.view.cut()
	for zoom: float in [1.0, 0.7]:
		for turn: float in [0, 60, 120, 180, 240, 300]:
			main.view.zoom = zoom
			main.view.turn = deg_to_rad(turn)
			main.view.cut()
			for i in 4:
				await process_frame
			var right := 0
			var seen := 0
			var hidden := 0
			for t: Vector2i in main.sim.tiles_of("above") + main.sim.tiles_of("terrace_1"):
				var p: Vector3 = main.home.to_global(main.home.tile_middle(t))
				var at: Vector2 = main.view.unproject_position(p)
				if main.view.is_position_behind(p) or not Rect2(0, 0, 390, 844).has_point(at):
					continue
				seen += 1
				var hit: Variant = main.home.tile_under(main.view.project_ray_origin(at), main.view.project_ray_normal(at))
				if hit == t:
					right += 1
				else:
					hidden += 1
			var a: Vector2 = main.view.unproject_position(main.home.to_global(Vector3(-0.8, 12, 0)))
			var b: Vector2 = main.view.unproject_position(main.home.to_global(Vector3(0.2, 12, 0)))
			print("TOUCH zoom %.1f turn %d: %d tiles in view, %d hit first time, %d behind something, a square is %.0f points wide" % [zoom, turn, seen, right, hidden, a.distance_to(b)])
	quit()
