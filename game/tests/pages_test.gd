extends SceneTree
## Every page of pictures answers the touch at once: it opens with nothing modelled yet, and fills in within a second.


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://pages.json")
	main.save_file.write(SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_full.json")))
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	var failures: Array[String] = []
	var pages := {
		"all kinds": func() -> void: main.crabs.open_book(),
		"living with you": func() -> void: main.crabs.open_book("mine"),
		"the animals": main.wildlife.open_page,
		"the tide": main.tides.open_page,
	}
	for name_: String in pages:
		pages[name_].call()
		var book: CrabBook = main.crabs.book
		var pictures: Array = book._waiting.duplicate()
		if pictures.is_empty() or pictures.any(func(p: Array) -> bool: return p[0].get_child_count() > 0):
			failures.append("%s: its pictures come after it has opened" % name_)
		for i in 60:
			await process_frame
		if not book._waiting.is_empty() or pictures.any(func(p: Array) -> bool: return p[0].get_child_count() != 1):
			failures.append("%s: every picture is there within a second" % name_)
		main.crabs.close_book()
		await process_frame
	main.save_file.erase()
	for f in failures:
		printerr("FAILED: " + f)
	print("Pages test %s" % ("passed" if failures.is_empty() else "failed"))
	quit(1 if failures.size() else 0)
