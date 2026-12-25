extends Node
## Reads files for a few seconds while another thread looks at a folder, as saving a home does, and says how many could not
## be read. Looking at a folder moves the place that every short path starts from, for the whole program
## (DirAccessUnix.change_dir in Godot 4.8), so the game data must be opened by its whole path.
## scripts/pack_reading_test.py makes this into game data of its own, and scripts/try-in-simulator.sh gives that to the
## iPhone program in place of the game's, because Godot's finished programs run no script from outside.

const FILES := 40


func _ready() -> void:
	Engine.print_error_messages = false  # Thousands of them would hold up the simulator. The count says enough.
	var over := [false]
	var beside := WorkerThreadPool.add_task(func() -> void:
		while not over[0]:
			DirAccess.dir_exists_absolute("user://"))
	var read := 0
	var missing := 0
	var end := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < end:
		read += 1
		if ResourceLoader.load("res://%d.tres" % (read % FILES), "", ResourceLoader.CACHE_MODE_IGNORE) == null:
			missing += 1
	over[0] = true
	WorkerThreadPool.wait_for_task_completion(beside)
	print("Read while saving: %d files, %d missing" % [read, missing])
