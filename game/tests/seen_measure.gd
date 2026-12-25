extends "res://tests/seen_shot.gd"
## How plainly what can be taken stands out from what is behind it. Everything that can lie on a beach is taken twice,
## with and without it, at several hours. Pairs go to the folder, for scripts to compare.
##   ... -s res://tests/seen_measure.gd -- OUT PLACE...


func _look(main: Node, id: String, out: String) -> void:
	var place: String = id.get_slice("@", 1)
	_in = place
	if place == "green_pool":
		await _pair(main, out, "green_pool_fern", main.shore.inland._fern, main.shore.inland.spot("secret"))
	for area: Shore in main.shore.parts():
		if area.place != place:
			continue
		if area != main.shore:
			main.walker.enter(area.spot("entry"), main.shore.at, main.shore.can_walk)
			await create_timer(1.5).timeout
		main.ideas_on = false
		for i in 0 if OS.has_environment("TILES") else area.pickup_nodes.size():
			await _pair(main, out, "%s_lying%d-%s" % [place, i, main.sim.state.places[place].spots[i].kind.replace(":", "-")], area.pickup_nodes[i], area.pickup_tile(i))
		for patch: String in {} if OS.has_environment("TILES") else area.patches:
			area.patches[patch].gift.visible = true
			await _pair(main, out, "%s_%s-%s" % [place, patch, area.patches[patch].kind], area.patches[patch].gift, area.spot(patch))
		if OS.has_environment("TILES"):  # Is every tile a find may be laid on open to view?
			for near: Array in CrabPlay.free_spots(area):
				for t: Vector2i in near:
					if OS.has_environment("WALK"):
						main.crabs._put_shell(t)
						await _pair(main, out, "%s_walked%d-%d" % [place, t.x, t.y], main.crabs.shell, t)
						continue
					Tides.of(main.sim).merge({"now": "wool", "done": false}, true)
					main.tides._laid = ""
					await create_timer(0.3).timeout
					main.tides._find.global_position = area.global_transform * area.at(t)
					await _pair(main, out, "%s_tile%d-%d" % [place, t.x, t.y], main.tides._find, t)
			return
		if area == main.shore:
			for tide: String in Tides.all():
				if Tides.kind_of(tide) != "find":
					continue
				Tides.of(main.sim).now = tide
				Tides.of(main.sim).done = false
				main.tides._laid = ""
				await create_timer(0.3).timeout
				if is_instance_valid(main.tides._find):
					await _pair(main, out, "%s_tide-%s" % [place, tide], main.tides._find, main.tides.tile())
			if is_instance_valid(main.crabs.shell):
				await _pair(main, out, "%s_shell" % place, main.crabs.shell, main.crabs.waiting_tile())


## From the free tile that is nearest to five steps away, on the side the view looks from. Drawn with the thing and without it.
func _pair(main: Node, out: String, name: String, node: Node3D, tile: Vector2i) -> void:
	var best: Vector2i = main.walker.tile
	var least := INF
	for x in range(-5, 6):
		for y in range(-5, 6):
			var t := tile + Vector2i(x, y)
			var gap := Vector2(absi(x), y).distance_to(Vector2(1.6, -2.2))
			if gap < least and main.shore.can_walk(t):
				least = gap
				best = t
	main.walker.enter(best if not OS.has_environment("WALK") else main.shore.spot("entry"), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	if OS.has_environment("WALK"):  # As a touch on the line at the top does it, all the way from the landing.
		main.ideas_on = true
		main.nipper.idea = {"id": "shell", "at": "shell", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}
		main.nipper._walk_there()
		for i in 200:
			await process_frame
			if i > 8 and not main.walker.is_walking():
				break
		main.ideas_on = false
		best = main.walker.tile
	await create_timer(1.8).timeout
	for hour: float in ([12.5] if OS.has_environment("TILES") else HOURS):
		main.light_override = GameClock.light_at(hour)
		for i in 14:
			main.hud.hush()
			_at_hour(main, hour)
			await process_frame
		if not is_instance_valid(node):
			return
		Engine.time_scale = 0.0
		_draws(main, true)
		var middle: Vector3 = node.global_position + Vector3(0, 0.15, 0)
		var at: Vector2 = main.view.unproject_position(middle)
		for on: bool in [true, false]:
			node.visible = on
			for i in 4:
				_at_hour(main, hour)
				if on and node.has_node("star"):
					node.get_node("star").visible = false
				await process_frame
				if on and node.has_node("star"):
					node.get_node("star").visible = false
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().get_region(Rect2i(clampi(int(at.x) - 80, 0, 229), clampi(int(at.y) - 80, 0, 683), 161, 161)).save_png("%s/%s_%d_%s.png" % [out, name, int(hour), "with" if on else "without"])
		node.visible = true
		_draws(main, false)
		Engine.time_scale = 1.0
	print("PAIR %s %s" % [name, best])
