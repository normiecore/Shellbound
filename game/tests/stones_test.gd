extends "res://tests/pastime_kit.gd"
## Skimming stones: begun by touching the heap, thrown with a thumb, left alone, left, and found again.

var it: Pastime


func play() -> void:
	it = pastime("stones")
	if pictures:
		await _pictures()
		return
	check(it.idea().get("say", "") != "" or sim.state.crab.place not in it.PLACES, "Nipper knows where the heap is")
	for place: String in it.PLACES:
		await _on(place)
	sim.state.crab.place = "grass_shoulder"
	check(it.idea().is_empty(), "and says nothing where there is none")
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)


func _begin(place: String) -> void:
	main.pastimes.leave()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await stand_on(place)
	var shore: Shore = main.shore
	var heap: Vector2i = it._tile(place, "heap")
	var stand: Vector2i = it._tile(place, "stand")
	check(Shore.tile_height(place, heap) > 0.0 and not shore.can_walk(heap), "%s: the heap lies on land and nobody walks through it" % place)
	check(shore.can_walk(stand) and not main.walker.find_path(main.walker.tile, {stand: true}).is_empty(), "%s: there is room to stand" % place)
	main.walker.enter(stand + Vector2i(1, -2), shore.at, shore.can_walk)
	await wait(1.5)
	await tap_at(on_screen(it.heap_at(place)))
	await until(func() -> bool: return it.on, "%s: a touch on the heap begins it" % place)


func _on(place: String) -> void:
	await _begin(place)
	check(main.walker.tile == it._tile(place, "stand"), "the person stands at the water")
	await wait(1.2)
	# A good flick skips, and the first of them never the same number that nobody would believe.
	await stroke([Vector2(200, 700), Vector2(205, 420)], 0.13)
	await until(func() -> bool: return not it._flying.is_empty(), "a flick throws the stone")
	var stone: Dictionary = it._flying[0]
	check(not stone.lob and stone.skips >= 5 and stone.skips <= 12 or stone.what == "beyond", "a quick flick goes far (%s)" % stone.skips)
	for hop: Dictionary in stone.hops:
		check(it._larger(hop.to) >= 1.0 and Shore.tile_height(place, Shore.tile_under(hop.to.x, hop.to.z)) < 0.0, "%s: it comes down on water at %s" % [place, hop.to])
	var kind: int = it._kind
	await until(func() -> bool: return it._hand.visible and it._doing == "ready", "a new stone is in the hand")
	check(it._kind != kind, "and it is another kind")
	await stroke([Vector2(200, 700), Vector2(200, 640)], 0.14)
	await until(func() -> bool: return it._flying.any(func(s: Dictionary) -> bool: return not s.lob and s.skips <= 7), "a gentle flick skips a little")
	await wait(1.5)
	await tap_at(Vector2(220, 420))
	await until(func() -> bool: return it._flying.any(func(s: Dictionary) -> bool: return s.lob), "a touch lets one fall in")
	await until(func() -> bool: return it._hand.visible and it._doing == "ready" and it._flying.is_empty(), "the hand is full again")
	await tap_at(Vector2(220, 420))
	await until(func() -> bool: return it._flying.filter(func(s: Dictionary) -> bool: return s.get("mine", false)).size() == 1, "one is thrown")
	await tap_at(Vector2(220, 420))
	await wait(0.2)
	check(it._flying.filter(func(s: Dictionary) -> bool: return s.get("mine", false)).size() == 1, "an empty hand throws nothing, whatever somebody else is throwing")
	await until(func() -> bool: return it._flying.size() == 2 or it._doing == "wind", "the second touch gets the next stone")
	# All of a thumb's bad manners at once.
	for i in 6:
		await stroke([Vector2(200, 600), Vector2(200 + i * 40, 500 + i * 40)], 0.08)
		await wait(0.05)
	await wait(6.0)
	check(it.on and it._hand.visible, "nothing asked of it stops it")
	# Everything that can happen, one after another.
	for what: String in ["fish", "back", "gull", "crab", "beyond"]:
		if what == "crab" and it.PLACES[place].get("claw") == null:
			continue
		it._asked = {}
		it._aim = it.PLACES[place].out
		var each: Dictionary = it._stone_at(it._palm(main.person), 0)
		each.mine = true
		each.what = what
		each.hops = it._skim(each.node.position, it._aim, 0.9, 1.0, what == "beyond")
		if what == "gull":
			it._send_gull(each)
		await wait(0.5)
		await until(func() -> bool: return not it._is_happening(), "%s: %s comes and goes" % [place, what], 30.0)
	check(main.crab.tap_claw < 0.01 and main.crab.sit < 0.01, "the claw is its own again")
	# Looking up at the news, with a finger resting on the glass and without.
	touch(Vector2(200, 600), true)
	await wait(60.0)
	check(it.on and it._flying.all(func(s: Dictionary) -> bool: return s.phase == "rest"), "a resting thumb throws nothing")
	touch(Vector2(200, 600), false)
	await wait(60.0)
	check(it.on and it._hand.visible and it._doing == "ready", "a minute later it is as it was")
	check(main.hud.toast_text() == "", "and nobody has said a word")
	# Out again half way through a throw.
	await stroke([Vector2(200, 700), Vector2(205, 420)], 0.13)
	await wait(0.1)
	await tap_at(main.pastimes._button.position + main.pastimes._button.size * 0.5)
	check(not it.on and main.mode == main.Mode.SHORE, "the button ends it")
	await wait(8.0)
	check(not it._busy and absf(main.ashore.near - it.NEAR) < 0.02, "everything has gone back (%.2f)" % main.ashore.near)
	# Through a file, and with an old home that has never heard of it.
	var held: int = it._kind
	await through_file()
	await tap_at(on_screen(it.heap_at(place)))
	await until(func() -> bool: return it.on, "%s: begun again" % place)
	check(it._kind == held, "the same stone is in the hand")
	it._asked = {"lob": true, "at": it._stand() + Vector3(0, 0, 6)}
	it.ended()
	it.began()
	main.pastimes.leave()
	sim.state.erase("quiet")
	main.pastimes.begin()
	await tap_at(on_screen(it.heap_at(place)))
	await until(func() -> bool: return it.on, "%s: an old home can begin it" % place)
	await stroke([Vector2(200, 700), Vector2(205, 420)], 0.13)
	await wait(0.6)
	main._come_back(main.clock.now())  # Hours have gone by with a stone in the air.
	check(not it.on and main.mode == main.Mode.HOME, "coming back hours later is no trouble")
	await wait(1.0)
	check(not it._busy, "and nothing is left out there")
	main.view.still = false


# --- Pictures ---------------------------------------------------------------------------------------------------------


func _pictures() -> void:
	it.kept().told = true
	for place: String in it.PLACES:
		if not wants(place):
			continue
		light("day")
		await _begin_quick(place)
		await picture(place + "_idle")
		await _flick()
		await _until_skip(3)
		await picture(place + "_skim")
	for when: String in ["dusk", "night"]:
		if wants(when):
			light(when)
			await _begin_quick("long_sand")
			await wait(1.0)
			await _flick()
			await _until_skip(4)
			await picture(when)
			await wait(1.2)
			await tap_at(Vector2(230, 470))
			await until(func() -> bool: return it._flying.any(func(s: Dictionary) -> bool: return s.lob and s.phase == "sink"), "a plop")
			await wait(0.25)
			await picture(when + "_plop")
	for what: String in ["fish", "crab", "back", "gull", "beyond"]:
		if not wants(what):
			continue
		light("day")
		await _begin_quick("long_sand")
		await _flick(1300.0)
		await until(func() -> bool: return not it._flying.is_empty(), "thrown")
		var stone: Dictionary = it._flying[-1]
		stone.what = what
		if what == "gull":
			it._send_gull(stone)
		if what == "beyond":
			stone.hops = it._skim(it._palm(main.person), it._aim, 1.0, 1.0, true)
		for i in 5:
			await wait({"fish": 1.6, "crab": 1.7, "back": 1.4, "gull": 0.6, "beyond": 1.3}[what])
			await picture("%s_%d" % [what, i])
	if wants("throw"):
		await _begin_quick("long_sand")
		touch(Vector2(200, 700), true)
		await wait(0.5)
		await picture("throw_0")
		it._asked = {"lob": false, "power": 0.9, "flat": 1.0, "side": 0.0}
		it._down = false
		for i in 7:
			await wait(0.07 if i < 4 else 0.2)
			await picture("throw_%d" % (i + 1))
	if wants("stones"):
		await _begin_quick("long_sand")
		for kind in StonesModels.KINDS:
			it._kind = kind
			it._show_stone()
			await wait(0.6)
			await picture("stone_%d" % kind)
	if wants("heap"):
		main.pastimes.leave()
		main.ashore.leave_now()
		await stand_on("long_sand")
		main.view.frame({"yaw": 0.6 + PI, "pitch": 0.5, "distance": 3.0, "fov": 40.0, "lift": 0.0})
		main.walker.enter(Vector2i(12, 13), main.shore.at, main.shore.can_walk)
		await wait(3.0)
		await picture("heap")
	if wants("film"):
		light("day")
		await _begin_quick("long_sand")
		film("stones")
		await wait(0.7)
		await _flick(2300.0)
		await wait(4.4)
		await _flick(1100.0, 30.0)
		await wait(3.0)
		await tap_at(Vector2(240, 450))
		await wait(2.2)
		cut()


## A real stroke of the thumb, at so many points a second.
func _flick(speed := 2300.0, aside := 6.0) -> void:
	await stroke([Vector2(210, 690), Vector2(210, 715), Vector2(212, 700), Vector2(210 + aside, 440)], 260.0 * 3.0 / speed)


func _until_skip(i: int) -> void:
	await until(func() -> bool: return it._flying.any(func(s: Dictionary) -> bool: return s.i >= i), "it skips")
	await wait(0.12)


func _begin_quick(place: String) -> void:
	main.pastimes.leave()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await stand_on(place)
	main.walker.enter(it._tile(place, "stand"), main.shore.at, main.shore.can_walk)
	it.start()
	main.ashore.near = it.PLACES[place].near
	await wait(4.0)
