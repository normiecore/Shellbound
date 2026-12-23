extends "res://tests/shot.gd"
## A long sitting: round every place and page again and again. After the first rounds nothing more may be kept: whatever
## grows with each round would slow a phone down over an hour. ROUNDS=20 plays longer.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://long_test.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var first := {}
	var last := {}
	var rounds := int(OS.get_environment("ROUNDS")) if OS.has_environment("ROUNDS") else 2
	for i in rounds + 3:
		for shot: String in ["home_day", "beach_ashore_day", "river_ashore_dusk", "pool_near_day", "cove_ashore_day", "grass_ashore_day", "caves_ashore_night", "built_night", "garden_day", "third_day", "book_day", "card_day", "look_day", "prow_day", "home_berg_day"]:
			await _set_up(main, shot)
			for f in 40:
				await process_frame
			if OS.has_environment("EACH"):
				print("%s %s" % [shot, _count()])
		main.hud.hush()
		last = _count()
		if i == 2:
			first = last
		print("round %d: %s" % [i + 1, last])
	var bad := 0
	for what: String in first:
		var each: float = (last[what] - first[what]) / float(rounds)
		if each > {"things": 40, "nodes": 4, "kept files": 1, "left loose": 0.5, "KB": 150}[what]:
			bad += 1
			print("%s grow by %.1f a round" % [what, each])
	print("Long test: %s" % ("nothing piles up" if bad == 0 else "%d kinds of thing pile up" % bad))
	quit(int(bad > 0))


func _count() -> Dictionary:
	return {"things": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"kept files": int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "left loose": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "KB": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1024.0)}
