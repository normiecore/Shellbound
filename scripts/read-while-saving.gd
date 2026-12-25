extends SceneTree
## Reads files of the game for a few seconds while another thread looks at a folder, as saving a home does, and says how many
## could not be read. Looking at a folder moves the place that every short path starts from, for the whole program
## (DirAccessUnix.change_dir in Godot 4.8), so the game data must be opened by its whole path.
## scripts/try-in-simulator.sh runs this. On Linux, with an exported Shellbound.pck:
##   godot --headless --main-pack ./Shellbound.pck --script "$PWD/scripts/read-while-saving.gd"

const FOLDER := "res://look/better"

var _over := false


func _init() -> void:
	var beside := WorkerThreadPool.add_task(func() -> void:
		while not _over:
			DirAccess.dir_exists_absolute("user://"))
	var files := ResourceLoader.list_directory(FOLDER)
	var read := 0
	var missing := 0
	var end := Time.get_ticks_msec() + 5000
	while not files.is_empty() and Time.get_ticks_msec() < end:
		read += 1
		if ResourceLoader.load(FOLDER.path_join(files[read % files.size()]), "", ResourceLoader.CACHE_MODE_IGNORE) == null:
			missing += 1
	_over = true
	WorkerThreadPool.wait_for_task_completion(beside)
	print("Read while saving: %d files, %d missing" % [read, missing])
	quit()
