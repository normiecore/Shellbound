extends SceneTree
## Collects every mesh the game makes, for tools/improve_meshes.py. Run with PLAIN=1 and -- OUT_FILE
## Meshes that look/better.res already holds a rounded copy of go to OUT_FILE.keep.res instead, and only the others need
## Blender. ALL=1 begins from nothing.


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
	# Any file in look/models with a static make_all() or make_all(look) is asked for everything it can make.
	for file: String in ResourceLoader.list_directory("res://look/models"):
		if file.ends_with(".gd"):
			var models := load("res://look/models/" + file) as GDScript
			for m: Dictionary in models.get_script_method_list():
				if m.name == "make_all":
					Callable(models, "make_all").callv([main.look] if m.args.size() else [])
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
	var had: Dictionary = {}
	if not OS.has_environment("ALL") and ResourceLoader.exists("res://look/better.res"):
		had = (load("res://look/better.res") as Resource).get_meta("d")
	var kept := {}
	var all := out
	out = []
	var marks := []
	for m: Array in all:
		var key := Vector2i(m[0].size(), m[5].size())
		var before := copy_of(m, had.get(key, []))
		if before.is_empty():
			out.append(m)
			marks.append(mark(m))
		else:
			kept.get_or_add(key, []).append([before[0], before[1], mark(m)])
	var keep := Resource.new()
	keep.set_meta("d", kept)
	keep.set_meta("marks", marks)
	ResourceSaver.save(keep, OS.get_cmdline_user_args()[0] + ".keep.res")
	print("%d meshes, %d different, %d to round" % [kit.seen.size(), all.size(), out.size()])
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
		f.store_buffer(m[4].to_byte_array())
		f.store_buffer(m[5].to_byte_array())
	quit()


## The rounded copy made of just this mesh, or nothing.
static func copy_of(m: Array, some: Array) -> Array:
	var mine := MeshKit.signature(m[0], m[2])
	for each: Array in some:
		if alike(mine, each[0]) and (each.size() < 3 or each[2][1] == mark(m)[1] and alike(each[2][0], mark(m)[0])):
			return each
	return []


static func alike(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:
	for i in a.size():
		if absf(a[i] - b[i]) > 0.002:
			return false
	return true


## Everything else the rounding goes by, so that a small change to a model is noticed: [sums that rounding hardly moves,
## the triangles]. The game itself looks only at the sizes and MeshKit.signature.
static func mark(m: Array) -> Array:
	var points: PackedVector3Array = m[0]
	var normals: PackedVector3Array = m[1]
	var colors: PackedColorArray = m[2]
	var extras: PackedVector2Array = m[3]
	var sums := PackedFloat32Array()
	sums.resize(12)
	for i in points.size():
		var p := points[i]
		sums[0] += p.x * p.x
		sums[1] += p.y * p.y
		sums[2] += p.z * p.z
		sums[3] += p.x * p.y
		sums[4] += p.y * p.z
		sums[5] += p.z * p.x
		sums[6] += p.dot(normals[i])
		sums[7] += colors[i].r * p.y + colors[i].g * p.x
		sums[8] += colors[i].b * p.y + colors[i].g * p.z
		sums[9] += extras[i].x
		sums[10] += extras[i].y
		sums[11] += extras[i].x * p.y
	for i in sums.size():
		sums[i] /= points.size()
	return [sums, hash([m[5], m[4].size(), m[6]])]
