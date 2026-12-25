extends "res://tests/faults.gd"
## Plays the story of the named animals and of the people in the real game, night after night: goes where somebody has news,
## touches them, reads to the end and answers. months.gd plays the same by the rules alone; this finds whoever can't be
## touched, and talks that don't end. Not one of the tests, because it takes many minutes.
##   godot --headless --path game -s res://tests/story_walk.gd
## FULL=1 plays it in a very full garden.
## NIGHTS=n for how long (12), ANSWER=1 always takes the second answer.

var nights := int(OS.get_environment("NIGHTS")) if OS.has_environment("NIGHTS") else 12
var answer := int(OS.get_environment("ANSWER"))
var stuck := {}  ## Whoever had news and didn't get to tell it: {what: [times, first night, chapter, who]}.
var night := 0
var talks := 0


func case_the_whole_story() -> void:
	var home := Homes.full(main.content)  # Known to everybody, but with an ordinary garden, or a touch often meets a plant first.
	var kinds := {}
	var full := home.duplicate(true)
	home.home.plants = home.home.plants.filter(func(p: Dictionary) -> bool:
		kinds[p.id] = int(kinds.get(p.id, 0)) + 1
		return p.id == "pigface" and kinds[p.id] == 1)
	home.home.items = home.home.items.filter(func(i: Dictionary) -> bool: return i.id in ["bench", "table", "fire_ring"])
	await open_home(full if OS.has_environment("FULL") else home)
	for place: Dictionary in main.content.places.values():
		if not sim.state.places.has(place.id):
			sim.state.places[place.id] = {"spots": [], "visits": 1, "refills_utc": 0.0, "last_utc": main.clock.now()}
	Revive.set_step(sim, "dunes", Revive.LAST, main.clock.now())
	for what: String in ["below", "pool_low", "bath", "told:bath", "boathouse_open", "boathouse", "told:boathouse", "hut_open", "hut", "told:hut", "shell_open", "old_house", "told:shell", "cupboard_open", "cup_found", "told:cup"] + Guide.OTHERS:
		sim.mark_seen(what)
	sim.state.bond.days = maxi(10, int(sim.state.bond.days))
	sim.state.home.items.append({"id": "bench", "from_place": "long_sand", "skin": null, "uid": 9000, "tile": [0, 0], "turn": 0, "placed_utc": main.clock.now()})
	while night < nights:
		night += 1
		await close_and_open(24.0)
		sim = main.sim
		main.nipper._queue.clear()
		sim.state.bond.days = maxi(int(sim.state.bond.days), 10)
		for id: String in Named.all():
			_by_hand(id)
		if Berg.is_wanted(sim, main.clock.now()) or Named.is_told(sim, "norris", "ice") and not Named.is_over(sim, "ingrid"):
			Berg.arrive(sim, main.clock.now(), Berg.STOP)
			main.chill.place()
		for light: String in ["day", "dusk", "night"]:
			main.light_override = light
			await wait(0.2)
			for place: String in main.content.places.keys() + ["home"]:
				if not _news(place, light).is_empty():
					await _go(place, light)
		if night % 10 == 0:
			print("night %d: %d talks, over: %d of %d" % [night, talks, Named.all().keys().filter(func(id: String) -> bool: return Named.is_over(sim, id)).size(), Named.all().size()])
	print("%d talks in %d nights" % [talks, night])
	for id: String in Named.all():
		if not Named.is_over(sim, id):
			print("  %s: %d of %d" % [id, Named.step(sim, id), Named.chapters(id).size()])
	print("People have not said: %s" % [Folk.moments().keys().filter(func(m: String) -> bool: return not Favours.is_told(sim, m))])
	for what: String in stuck:  # One who stands right beside another may answer for them the first time.
		var never: bool = stuck[what][2] != "" and not Named.is_told(sim, stuck[what][3], stuck[what][2])
		check(not never, "%s (%d times, first on night %d)" % [what, stuck[what][0], stuck[what][1]])


## Everybody at a place with something new to tell. People are "person:nell".
func _news(place: String, light: String) -> Array:
	var out := []
	var here := {}
	for who: GDScript in Whereabouts.HERE:
		here.merge(who.here(sim, place, light))
	for id: String in here:
		if main.neighbours.manner(id) == "news" or Named.is_met(sim, id) and Berg.is_at(sim, place) and Berg.has_word(sim, id, main.clock.now()):
			out.append(id)
	if place == "home":
		for id: String in Residents.LINE:
			if main.residents.node_of(id) != null and main.neighbours.manner(id) == "news":
				out.append(id)
	if place != "home" and light == "day":
		for who: String in Folk.guests_at(sim, place) + Folk.people().keys().filter(func(p: String) -> bool: return Folk.usual_place(sim, p) == place):
			if "person:" + who not in out and Folk.has_news(sim, who, place):
				out.append("person:" + who)
	return out


func _go(place: String, light: String) -> void:
	if place != "home":
		var from: String = main.content.places[place].get("walk_in_from", place)
		if from != place:
			from = main.content.places[from].get("walk_in_from", from)
		sim.state.crab.place = from
		sim.state.crab.next_place = main.content.neighbours(from)[0]
		sim.state.crab.state = "resting"  # It may just have set off by itself.
		sim.state.crab.leaves_utc = main.clock.now() + 6.0 * 3600.0
		sim.crabs.data.waiting.clear()
		var pose: Array = main.crab_pose()
		main.crab.jump_to(pose[0], pose[1])
		main.set_mode(main.Mode.HOME)
		await wait(0.3)
		for i in 60:
			if main.mode == main.Mode.HOME:  # Again, if something at home was in the way.
				main.ashore.go_down()
			elif main.mode == main.Mode.SHORE:
				break
			await wait(0.5)
		if main.mode != main.Mode.SHORE:
			check(false, "down at %s on night %d" % [place, night])
			return
	await wait(1.0)
	main.nipper._queue.clear()
	var tried := {}
	for i in 8:
		var left := _news(place, light).filter(func(id: String) -> bool: return not tried.has(id))
		if left.is_empty():
			break
		tried[left[0]] = true
		await _hear(left[0], place, light)
	if place != "home":
		main.ashore.leave_now()
		main.set_mode(main.Mode.HOME)
		main.walker.enter(Vector2i(2, 4), main.home.tile_middle, main.open_at_home)
		await wait(0.5)


func _hear(id: String, place: String, light: String) -> void:
	var is_person := id.begins_with("person:")
	var who := id.trim_prefix("person:")
	var what := "%s at %s by %s" % [who, place, light]
	var node := func() -> Node3D:
		if not is_person:
			if who in Residents.LINE:
				return main.residents.node_of(who)
			return main.whereabouts.node_of(who) if main.whereabouts.node_of(who) else main.neighbours.node_of(who)
		for part: Shore in main.shore.parts():
			if part.people.has(who):
				return part.people[who]
		return null
	if node.call() == null:
		if not is_person:  # Of the people, only so many are out at once.
			_stuck(what + ": isn't drawn", who)
		return
	if place != "home":
		var at: Vector3 = main.shore.to_local(node.call().global_position)
		var tile := Shore.tile_under(at.x, at.z)
		var best := Vector2i(-99, 0)
		for x in range(-4, 5):
			for y in range(-4, 5):
				var t := tile + Vector2i(x, y)
				if t != tile and main.shore.can_walk(t) and (best.x == -99 or (t - tile).length() < (best - tile).length()):
					best = t
		if best.x == -99:
			_stuck(what + ": nowhere to stand near by", who)
			return
		main.walker.enter(best, main.shore.at, main.shore.can_walk)
		main.view.recentre()
		await wait(1.5)
	var told: String = Named.ready(sim, who, main.clock.now()).get("id", "") if not is_person else ""
	what += ", " + told
	var middle := func() -> Vector2:
		if who in Residents.LINE:
			return on_screen(main.residents.line().place_of(who))
		for s: NeighbourSpots in main.whereabouts._all():
			if not is_person and s.has(who):
				return on_screen(main.whereabouts._high(main.whereabouts.spots.find_key(s), who))
		return on_screen(node.call().global_position + Vector3(0, 0.6 if is_person else 0.25, 0))
	for go in 3:
		if node.call() == null:
			break
		await bring(middle)
		if not Rect2(0, 0, 390, 844).has_point(middle.call()):
			main.view.recentre()
			await wait(1.0)
			continue
		var dots: Array = main.beckon._here.filter(func(e: Dictionary) -> bool: return e.node == node.call() or e.node == node.call().get_parent())
		var at: Vector2 = main.beckon._spot(dots[0]) + BeckonMarks.MIDDLE if go == 1 and not dots.is_empty() else middle.call()
		await tap_at(at)  # The second time on the small bubble over them.
		for i in 30:
			if main.hud.is_open() or main.close.is_on():
				break
			await wait(0.2)
		if main.hud.is_open() or main.close.is_on():
			break
	if not main.hud.is_open() and not main.close.is_on():
		_stuck(what + ": a touch does nothing", who, told)
		return
	if not is_person and main.neighbours.talking_to not in [who, ""]:
		what += " (%s answered)" % main.neighbours.talking_to
	for i in 60:
		if not main.hud.is_open() and not main.close.is_on():
			break
		var all := buttons().filter(func(b: Button) -> bool: return b.is_visible_in_tree() and not b.disabled and b.text.strip_edges() != "" and b.text != "Another day")
		if all.size() > 0:
			all[mini(answer, all.size() - 1)].pressed.emit()
		else:
			await tap_at(Vector2(195, 780))
		await wait(0.5)
	if main.hud.is_open() or main.close.is_on():
		_stuck(what + ": the talk doesn't end", who, told)
		main.hud.close()
		await wait(1.0)
	talks += 1
	if not is_person and told != "" and not Named.is_told(sim, who, told):
		_stuck(what + ": talked, and it wasn't told", who, told)


func _stuck(what: String, who := "", told := "") -> void:
	if not stuck.has(what):
		print("night %d: %s" % [night, what])
	stuck[what] = [int(stuck.get(what, [0])[0]) + 1, stuck.get(what, [0, night])[1], told, who]


## Whatever somebody waits for that is done by hand.
func _by_hand(id: String) -> void:
	for c: Dictionary in Named.chapters(id):
		if Named.is_told(sim, id, c.id):
			continue
		for w: Dictionary in c.get("after", []):
			if w.has("did"):
				while Named.did(sim, w.did.get_slice(":", 0), w.did.get_slice(":", 1)) < Deeds.need(w):
					Named.do(sim, w.did.get_slice(":", 0), w.did.get_slice(":", 1), main.clock.now())
			elif w.has("seen") and str(w.seen).begins_with("through_"):
				sim.mark_seen(w.seen)
		return
