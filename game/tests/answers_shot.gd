extends "res://tests/seen_shot.gd"
## What each part of a picture gives to a touch, for finding what looks usable and says nothing, by eye. scripts/answers.py
## runs this and washes over what answers. Give it places: long_sand river_mouth ...

const STANDS_IN := 7  ## Pictures of one place.
const STEP := 13  ## Points between two tries.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(7)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://answers.json")
	main.save_file.erase()
	root.add_child(main)
	for place: String in args.slice(1):
		while main.mode == main.Mode.LOADING:
			await process_frame
		CASES_HERE = [place, "entry", []]
		await _go(main, place)
		_draws(main, false)
		for step: String in ["dunes"]:
			Revive.set_step(main.sim, step, Revive.LAST, main.clock.now())
		main.ideas_on = false
		await create_timer(3.0).timeout
		for area: Shore in [main.shore] + main.shore.drawn().filter(func(a: Shore) -> bool: return a != main.shore):
			await _all_over(main, area, args[0])
	quit()


var CASES_HERE := []


func _case(_id: String) -> Array:
	return CASES_HERE


func _all_over(main: Node, area: Shore, out: String) -> void:
	var tiles: Array[Vector2i] = []
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			if main.shore.can_walk(Vector2i(x, y) + area._origin):
				tiles.append(Vector2i(x, y) + area._origin)
	if tiles.is_empty():
		return
	var picked: Array[Vector2i] = [tiles[0]]
	while picked.size() < mini(STANDS_IN, tiles.size()):  # Each as far as it can be from those before.
		var best := tiles[0]
		var most := -1.0
		for t in tiles:
			var gap := INF
			for p in picked:
				gap = minf(gap, Vector2(t).distance_to(Vector2(p)))
			if gap > most:
				most = gap
				best = t
		picked.append(best)
	for n in picked.size():
		main.hud.close()
		main.walker.enter(picked[n], main.shore.at, main.shore.can_walk)
		main.view.recentre()
		main.view.turn = n * 2.4
		await create_timer(2.0).timeout
		main.hud.hush()
		var rows := []
		for y in range(STEP / 2, 844, STEP):
			for x in range(STEP / 2, 390, STEP):
				rows.append([x, y, _answer(main, Vector2(x, y))])
		_draws(main, true)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var name_ := "%s/%s_%d" % [out, area.place, n]
		root.get_texture().get_image().save_png(name_ + ".png")
		FileAccess.open(name_ + ".json", FileAccess.WRITE).store_string(JSON.stringify(rows))
		_draws(main, false)
		print("ANSWERS %s %d %s" % [area.place, n, picked[n]])


## In the order of Ashore.tap, without doing any of it. "" is only ground to walk on, sea or sky.
func _answer(main: Node, at: Vector2) -> String:
	var ashore: Ashore = main.ashore
	var from: Vector3 = main.view.project_ray_origin(at)
	var ray: Vector3 = main.view.project_ray_normal(at)
	var first: Array = ashore._under_finger(at, from, ray)[0]
	if first[0] < INF:
		return String(first[2].get_method())
	var hit: Array = ashore._tile_under(from, ray)
	if ashore.on_crab(from, ray, hit[1]):
		return "crab"
	if ashore._bare_patch(at) != "":
		return "patch"
	var sight: Array = ashore._sight_under(at, hit[1], from)
	if not sight.is_empty():
		return "word:" + sight[0]
	var tile: Variant = ashore._standing_at(at)
	if tile != null:
		for part: Shore in main.shore.grounds():
			if part.kinds.has(tile):
				return "word:%s%s" % [part.kinds[tile], "" if main.words.steps.look_at.has(part.kinds[tile]) else " SILENT"]
	if hit[0] != null and ashore._is_round_door(hit[0]):
		return "door"
	if hit[0] != null and not ashore._bit_under(at, hit[1], from).is_empty():
		return "bit"
	return ""
