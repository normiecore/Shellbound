extends SceneTree
## Every script the game opens with is in Opening.TOGETHER, or opening gets slower with nobody noticing. A few may be
## missing, so that a new script doesn't fail a test. Those Godot can't see coming, because they are loaded by a path put
## together while running, have to be there: they cost the most.

const SPARE := 20
const BY_PATH := ["res://play/pastimes/", "res://world/dress/"]


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://opening_test.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var listed := {}
	for script: GDScript in Opening.TOGETHER:
		listed[script.resource_path] = true
	var missing := PackedStringArray()
	var needed := 0
	for path in _scripts("res://"):
		if listed.has(path) or not ResourceLoader.has_cached(path) or path in ["res://main.gd", "res://opening.gd"]:
			continue
		missing.append(path)
		needed += int(BY_PATH.any(func(folder: String) -> bool: return path.begins_with(folder)))
	var bad := needed > 0 or missing.size() > SPARE
	if bad:
		print("Scripts read at the start that are not in Opening.TOGETHER. Add these lines in game/opening.gd, in order of the alphabet:")
		for path in missing:
			print("\tpreload(\"%s\")," % path)
	print("Opening test: %s" % ("%d problems" % missing.size() if bad else "fine, %d listed, %d not" % [listed.size(), missing.size()]))
	quit(int(bad))


func _scripts(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for each in DirAccess.get_directories_at(folder):
		if not each.begins_with(".") and folder.path_join(each) not in ["res://tests", "res://tools"]:
			out.append_array(_scripts(folder.path_join(each)))
	return out
