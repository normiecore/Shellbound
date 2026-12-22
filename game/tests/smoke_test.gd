extends SceneTree
## Loads the main scene and taps it. Run with:
## godot --headless --path game -s res://tests/smoke_test.gd


func _initialize() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var failures := PackedStringArray()
	if root.get_camera_3d() == null:
		failures.append("no active camera")
	if not main.version_text().contains(ProjectSettings.get_setting("application/config/version")):
		failures.append("version label is wrong")
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	root.push_input(tap)
	await create_timer(0.15).timeout
	if main._crab.position.y <= 0.0:
		failures.append("tap did not make the crab hop")
	for failure in failures:
		printerr("FAILED: " + failure)
	if failures.is_empty():
		print("Smoke test passed")
	quit(0 if failures.is_empty() else 1)
