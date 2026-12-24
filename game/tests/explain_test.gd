extends "res://tests/pastime_kit.gd"
## That the game shows what can be touched before it says so: the person looks at what can be taken, the big crab looks at
## the player while its eyes are the thing to touch, and what stays on the beach says that it does.
##   godot --path game --fixed-fps 30 -s res://tests/explain_test.gd -- FOLDER [bits,looks,shell,eyes]


func play() -> void:
	RenderingServer.render_loop_enabled = false  # Only what is kept is drawn.
	light("day")
	sim.mark_seen("turned")
	if wants("eyes"):
		await eyes()
	if wants("bits") or wants("looks") or wants("shell"):
		await stand_on("long_sand")
		if pictures == "":
			await quiet_stars()
		if wants("looks"):
			await looks()
		if wants("bits"):
			await bits()
		if wants("shell"):
			await shell()


func bits() -> void:
	var words: Dictionary = main.words.steps.bits
	var kinds := {}
	for shore: Shore in main.ashore.shores.values():
		for area: Shore in shore.parts():
			for bit: Array in area.bits:
				kinds[bit[0]] = true
				check(words.has(bit[0]), "there is a word about %s" % bit[0])
	check(kinds.size() >= 5, "shells, weed and the rest are known (%s)" % [kinds.keys()])
	for spot: Dictionary in sim.state.places.long_sand.spots:  # A stone nearby would be meant instead.
		spot.taken = true
	main.ashore.dress()
	for kind: String in ["shell", "weed"]:
		var bag := JSON.stringify(sim.state.bag)
		var said := false
		for bit: Array in main.shore.bits:
			if bit[0] != kind or not main.shore.can_walk(Shore.tile_under(bit[1].x, bit[1].z)):
				continue
			var there: Vector3 = main.shore.global_transform * (bit[1] as Vector3)
			main.walker.enter(Shore.tile_under(bit[1].x, bit[1].z + 1.2), main.shore.at, main.shore.can_walk)
			main.view.recentre()
			await wait(1.5)
			var at := on_screen(there)
			if not Rect2(40, 200, 310, 480).has_point(at) or main.screen_gap(main.nipper.head(), at) < 60.0 or main.tides.gap(at) < 60.0:
				continue
			main.hud.hush()
			await wait(0.3)
			at = on_screen(there)
			await tap_at(at)
			await wait(2.5)
			said = words.values().any(func(lines: Array) -> bool: return main.hud.toast_text() in lines)
			if said:
				await picture("bits_" + kind)
				await wait(1.0)
				break
			await wait(1.0)
		check(said, "a touch on %s is answered" % kind)
		check(JSON.stringify(sim.state.bag) == bag, "and it stays where it is")
		check(main.person.action != "pick", "their hands are free again")


func looks() -> void:
	var some: Array = main.shore.pickup_nodes.filter(func(n: Node3D) -> bool: return n.visible)
	check(not some.is_empty(), "something lies about")
	if some.is_empty():
		return
	var tile: Vector2i = main.shore.pickup_tile(main.shore.pickup_nodes.find(some[0]))
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if main.shore.can_walk(tile + d):
			main.walker.enter(tile + d, main.shore.at, main.shore.can_walk)
			break
	var seen := {}
	for i in 400:
		if pictures and seen.has("picture"):
			break
		await wait(0.2)
		if is_instance_valid(main.noticing._at) and main.noticing._left > 0.0:
			seen[main.noticing._at] = true
			if main.noticing._at in main.shore.pickup_nodes and not seen.has("picture"):
				seen.picture = true
				await wait(0.8)
				await picture("looks")
	check(seen.has("picture"), "they look at what lies about")
	for shore: Shore in main.ashore.shores.values():  # Nobody gives a hidden spot away.
		if not Shore.SECRETS.has(shore.place):
			continue
		var hidden: Vector3 = shore.global_transform * shore.at(shore.spot("secret"))
		main.shore = shore
		for thing: Array in main.noticing._things():
			var at: Vector3 = thing[0] if thing[0] is Vector3 else thing[0].global_position
			check(at == Vector3.INF or at.distance_to(hidden) > 0.8, "nothing looked at at %s is the hidden spot" % shore.place)
	main.shore = main.ashore.shores.long_sand


func shell() -> void:
	var one := pastime("shell")
	main.walker.enter(one.STAND, main.shore.at, main.shore.can_walk)
	main.travel.untouched = 0.0
	one._calls = 0.1
	await wait(0.9)
	check(one._glow != null and one._glow.visible, "light runs out from the shell when it calls")
	await picture("shell")
	await wait(2.0)
	check(not one._glow.visible and is_equal_approx(one._shell.rotation.z, one.LEANS), "and it is still again")


func eyes() -> void:
	main.view.recentre()
	main.view.cut()
	main.walker.enter(Vector2i(3, 5), main.home.tile_middle, main.open_at_home)
	await wait(1.0)
	var times := 0
	var was := 0.0
	var shown := false
	for i in 900:
		if pictures and shown:
			return
		main.nipper.idea = {"id": "travel", "at": "face", "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}
		await wait(0.1)
		if main.moods._asking > 0.0 and was <= 0.0:
			times += 1
			check(main.travel.untouched > main.moods.ASK_AFTER, "not while somebody is busy")
		if main.crab.slow_blink > 0.6 and main.crab.slow_blink < 1.0 and not shown:
			shown = true
			await picture("eyes")
		was = main.moods._asking
	check(times >= 2 and times <= main.moods.ASKS, "it looks at the player now and then, and not for ever (%d)" % times)
	check(shown, "it blinks slowly")


## A star never covers a talk, and what was said about somebody on the beach is not said at home.
func quiet_stars() -> void:
	var stars := func() -> bool: return main.shore.pickup_nodes.any(func(n: Node3D) -> bool: return n.visible and n.get_node("star").visible)
	main.ashore._lying = 60.0
	await until(stars, "a star shows on what lies about")
	main.hud.open_talk("Nipper", ["One."], main.hud.close)
	await wait(0.3)
	for i in 40:
		await wait(0.1)
		check(not stars.call(), "no star during a talk")
	main.hud.close()
	main.nipper.later_here("Over there.")
	var was: Node3D = main.shore
	main.shore = null
	main.nipper._drop_what_is_past()
	main.shore = was
	check("Over there." not in main.nipper._queue, "what is about the beach stays there")
