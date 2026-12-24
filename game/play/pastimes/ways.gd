extends Pastime
## The doors that lead through to somewhere else on the island (core/ways.gd): touching one walks there and goes in.
## Behind Grass Shoulder there is also a door inside the hill, which stays shut for as long as its way does, and earth to move
## for whoever lives there.

const HIGH := Vector3(0, 0.55, 0)  ## Where on a door a touch is meant for it.

var _open := {}  ## Whether each inner door stood open when it was last looked at.


func step(_dt: float) -> void:
	if game.shore == null:
		_open.clear()
		return
	for part: Shore in game.shore.parts():
		if part.place == Burrows.PLACE:
			var open := Ways.is_open(game.sim, "hill")
			if _open.get(part, null) != open:
				Burrows.open_door(part, open, _open.has(part))
				_open[part] = open
				part.landing()._find_cut_off()
			Burrows.show_dug(part, Named.did(game.sim, "doris", "dug"), _digs())


## Whether there is still something to dig, and she has asked.
func _digs() -> bool:
	return Named.is_told(game.sim, "doris", "wants") and Named.did(game.sim, "doris", "dug") < Burrows.DIGS.size()


## What can be touched where the player is: [way, where in the world, tile].
func _here() -> Array:
	var out := []
	if game.shore == null or game.together.away.on():
		return out
	var part: Shore = game.ashore.part()
	var doors := Ways.at(part.place)
	for id: String in doors:
		if Ways.can_be(game.sim, id):
			out.append([id, part.to_global(part.at(part.spot(doors[id])) + HIGH), part.spot(doors[id])])
	if part.place == Burrows.PLACE and not Ways.is_open(game.sim, "hill"):
		out.append(["", part.to_global(part.at(part.spot("inner_door")) + HIGH), part.spot("inner_door")])
	if part.place == Burrows.PLACE and _digs():
		var next: Vector2i = part.spot(Burrows.DIGS[Named.did(game.sim, "doris", "dug")])
		out.append(["dig", part.to_global(part.at(next) + Vector3(0, 0.35, -0.3)), next])
	return out.filter(func(d: Array) -> bool: return not game.view.is_position_behind(d[1]))


func _nearest(at: Vector2) -> Array:
	var best: float = game.REACH * 1.3
	var found := []
	for d: Array in _here():
		var gap: float = game.screen_gap(d[1], at)
		if gap < best:
			best = gap
			found = d
	return found


func gap_ashore(at: Vector2) -> float:
	var found := _nearest(at)
	return INF if found.is_empty() else game.screen_gap(found[1], at)


func to_see() -> Vector3:
	var best := Vector3.INF
	for d: Array in _here():
		if d[1].distance_to(game.person.global_position) < best.distance_to(game.person.global_position):
			best = d[1]
	return best


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	var found := _nearest(at)
	if found.is_empty():
		return false
	var way: String = found[0]
	game.sound.play("step")
	game.walker.go([found[2]] as Array[Vector2i], true, _dig if way == "dig" else _arrive.bind(way))
	return true


## Three strokes with a spade, and the wall gives way.
func _dig() -> void:
	if game.mode != game.Mode.SHORE or not _digs() or game.sim.here() != Burrows.PLACE:
		return
	game.person.rotation.y = PI
	game.person.action = "dig"
	for i in 3:
		game.sound.play("dig")
		await game.get_tree().create_timer(0.55).timeout
		if game.mode != game.Mode.SHORE or game.person.action != "dig":  # Off to something else, and the earth can wait.
			return
	game.person.action = ""
	var n := Named.did(game.sim, "doris", "dug")
	Named.do(game.sim, "doris", "dug", game.clock.now())
	game.sound.play("found")
	game.whereabouts.begin()  # She goes on to the next.
	game.hud.say(game.words.ways.dug[mini(n, game.words.ways.dug.size() - 1)], 5.0)
	game.save()


func _arrive(way: String) -> void:
	if game.mode != game.Mode.SHORE:
		return
	if way != "" and Ways.is_open(game.sim, way):
		game.ashore.go_through(way)
		return
	game.sound.play("tap")
	game.hud.say(_shut(way), 5.0)


func _shut(way: String) -> String:
	return Named.about("doris").things.shut_door.trim_prefix("~ ") if way == "" else game.words.ways[Ways.ALL[way].shut]
