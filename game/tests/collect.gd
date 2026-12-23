extends SceneTree
## Collects every mesh the game makes, for tools/improve_meshes.py. Run with PLAIN=1 and -- OUT_FILE


func _initialize() -> void:
	var kit: Variant = load("res://look/mesh_kit.gd")
	kit.seen = []
	var shots: Variant = load("res://tests/shot.gd")
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://collect.json")
	main.save_file.erase()
	root.add_child(main)
	while main.mode == main.Mode.LOADING:
		await process_frame
	shots.furnish(main)
	main.home.refresh()
	main.home.show_animals()
	for id: String in main.sim.content.objects:
		ObjectModels.get_mesh(id)
	for id: String in main.sim.content.plants:
		for stage in 3:
			PlantModels.body(id, stage)
			PlantModels.body(id, stage, true)
		PlantModels.gift(id)
	for id: String in ["driftwood", "stone", "fibre", "seed"]:
		Scenery.pickup(id).mesh()
	ClothesModels.make_all()
	IceModels.make_all()
	TideModels.make_all(main.look)
	for id: String in Kitchen.dishes():
		FoodModels.bowl(id)
	for id: String in FoodModels.FORMS:
		FoodModels.form(id)
	for id: String in Berg.KEEPSAKES + FoodModels.FINDS:
		FoodModels.keepsake(id)
	for id: String in ["lantern_off", "fire_ring_lit", "lantern_string_off", "small_lantern_string_off"]:
		ObjectModels.get_mesh(id)
	main.home.show_frost(true)
	Iceberg.new().build(main.look)
	main.home.open_terrace("terrace_2")
	main.home.open_terrace("terrace_3")
	BirdModels.gull(main.look).queue_free()
	BirdModels.honeyeaters(main.look).queue_free()
	BirdModels.penguin(main.look).queue_free()
	BirdModels.penguin(main.look, true).queue_free()
	FolkModels.nell(main.look).queue_free()
	FolkModels.ines(main.look).queue_free()
	for id: String in ["nipper", "water_dragon", "flying_fox"]:
		Callable(CreatureModels, id).call(main.look).queue_free()
	for place: String in ["long_sand", "river_mouth", "washing_cove", "grass_shoulder", "sounding_caves"]:
		if not Shore.LAYOUTS.has(place):
			continue
		var shore := Shore.new()
		root.add_child(shore)
		shore.build(main.look, place)
		shore.show_life(main.sim)
		await process_frame
	var out := []
	var known := {}
	for m: Array in kit.seen:
		var key := hash([m[0], m[2], m[5]])
		if not known.has(key):
			known[key] = true
			out.append(m)
	print("%d meshes, %d different" % [kit.seen.size(), out.size()])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_32(out.size())
	for m: Array in out:
		f.store_32(m[0].size())
		f.store_32(m[5].size())
		f.store_32(m[4].size())
		f.store_32(1 if m[6] else 0)
		f.store_buffer(m[0].to_byte_array())
		f.store_buffer(m[1].to_byte_array())
		f.store_buffer(m[2].to_byte_array())
		f.store_buffer(m[3].to_byte_array())
		f.store_buffer(m[7].to_byte_array())
		f.store_buffer(m[8].to_byte_array())
		f.store_buffer(m[4].to_byte_array())
		f.store_buffer(m[5].to_byte_array())
	quit()
