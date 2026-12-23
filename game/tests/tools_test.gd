extends SceneTree
## Every script in tests/ still fits the game. Those for taking pictures and playing by hand are only run now and then, so
## nobody would notice for days that a change elsewhere had broken them.


func _initialize() -> void:
	var failed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if file.ends_with(".gd"):
			var script: GDScript = load("res://tests/" + file)
			if script == null or not script.can_instantiate():
				printerr("FAILED: tests/%s doesn't load" % file)
				failed += 1
	print("Tools test passed" if failed == 0 else "Tools test failed")
	quit(mini(failed, 1))
