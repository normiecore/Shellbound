extends "res://tests/zz_perf.gd"
func _initialize() -> void:
	await set_up(["ann", "ben"])
	fill("ann", int(OS.get_environment("MANY")) if OS.has_environment("MANY") else 0)
	var m: Node = phones.ann.main
	Engine.time_scale = 1.0
	await wait(2.0)
	bench("item_at x100", func() -> void:
		for i in 100: m.sim.item_at(Vector2i(i % 6, i / 6 - 9)))
	bench("process", func() -> void: m._process(0.016))
	bench("crabs", func() -> void: m.crabs.step(0.016))
	bench("home.animate", func() -> void: m.home.animate(1.0, 0.016, m.person.position, false, false))
	bench("together", func() -> void: m.together.step(0.016))
	bench("nipper", func() -> void: m.nipper.step(0.016))
	bench("ashore", func() -> void: m.ashore.step(0.016))
	bench("lamps", func() -> void: m.look.set_lamps(m._lamps()))
	bench("guide", func() -> void: m._guide())
	bench("label", func() -> void: m._label_things())
	bench("chores", func() -> void: m.chores.step(0.016))
	bench("tick", func() -> void: m._tick())
	bench("ground", func() -> void: m.home._ground_things())
	bench("refresh", func() -> void: m.home.refresh())
	bench("encode", func() -> void: SaveFile.encode(m.sim.state))
	bench("decode", func() -> void: SaveFile.decode(FileAccess.get_file_as_string(m.save_file.path)))
	bench("save", func() -> void: m.save())
	bench("backup", func() -> void: m.backup.saved(true))
	for id: String in ["terrace_1", "terrace_2", "terrace_3"]:
		bench("show " + id, func() -> void:
			var h := Home.new()
			h._look = m.look
			h._show_terrace(id)
			h.free())
	bench("ladder", func() -> void:
			var h := Home.new()
			h._look = m.look
			h._build_ladder()
			h.free())
	bench("animals", func() -> void: m.home.show_animals())
	bench("away.open", func() -> void:
		var h := Home.new()
		m.crab.back.add_child(h)
		h.build(m.look, m.sim)
		h.show_animals()
		h.queue_free())
	finish("prof")
