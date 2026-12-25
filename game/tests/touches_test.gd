extends "res://tests/together_test.gd"
## Things in a friend's home answer a guest: lamps, the chime, the perch, water, the shared pot's steam and the animals.
##   scripts/test.py touches


const Hostile := preload("res://tests/hard_hostile_test.gd")

var ears := Hostile.Ears.new()  ## A mistake in the game's own code is a failure here.


func _initialize() -> void:
	OS.add_logger(ears)
	await set_up(["ann", "ben", "cat"])
	await play([arrive, lamp, chime, whistle, splash, rubbish, steam, animals, ashore, leaving, friend_is_out])
	check(ears.mistakes.is_empty(), "the code makes no mistakes: %s" % [ears.mistakes.slice(0, 3)])
	finish("Touches test")


func touches(who: String) -> Touches:
	return phones[who].main.together.touches


func lit(who: String, uid: int) -> bool:
	var sim: Sim = phones[who].main.here_sim()
	return sim.is_on(sim.by_uid(uid))


## Everybody has the same idea of what is lit.
func agree(uid: int) -> bool:
	return lit("ann", uid) == lit("ben", uid) and lit("ann", uid) == lit("cat", uid)


func has_all(uid: int) -> void:
	await until(func() -> bool: return away("ben").home.things.has(uid) and away("cat").home.things.has(uid), "the guests see it")


func only(id: String) -> int:
	for item: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id not in ["lantern", id]):
		phones.ann.sim.put_away(item)  # It is a small home.
	phones.ann.main.home.refresh()
	var item := put(id)
	await has_all(int(item.uid))
	return int(item.uid)


func arrive() -> void:
	await gather(["ben", "cat"])
	check(phones.ben.main.hud.toast_text().contains("Ring, light and splash"), "a guest is told what there is to do: " + phones.ben.main.hud.toast_text())
	await picture("ben", "welcome")


func lamp() -> void:
	var uid := 3
	var was := lit("ann", uid)
	await tap_thing("ben", uid)
	await until(func() -> bool: return lit("ann", uid) != was, "Ben switches Ann's lamp")
	await until(agree.bind(uid), "and all three phones show it")
	check(phones.ben.main.hud.toast_text().contains("22 December"), "he reads who put it there: " + phones.ben.main.hud.toast_text())
	await picture("ben", "lamp")
	await wait(2.5)
	var turns := [0, lit("ann", uid)]
	var count := func() -> void:
		if lit("ann", uid) != turns[1]:
			turns[1] = not turns[1]
			turns[0] += 1
	process_frame.connect(count)
	for i in 10:
		phones[["ben", "cat"][i % 2]].main.together.party.tell("touch", {"u": uid}, "ann")
		await wait(0.1)
	await wait(1.5)
	process_frame.disconnect(count)
	check(turns[0] >= 1 and turns[0] <= 2, "ten fast touches switch it once or twice: %d" % turns[0])
	check(agree(uid), "and the copies still agree")


func chime() -> void:
	var uid: int = await only("shell_chime")
	phones.cat.main.sound.on = false
	await until(func() -> bool: return phones.cat.main.hud.toast_text() == "", "Cat has read what came before")
	phones.ann.main.crabs._notes.clear()
	await tap_thing("ben", uid)
	await until(func() -> bool: return phones.ben.main.crabs._notes.size() >= 3, "Ben hears what he rings at once")
	await until(func() -> bool: return phones.ann.main.crabs._notes.size() >= 3 and phones.cat.main.crabs._notes.size() >= 3, "Ann and Cat hear it, too")
	var high: float = phones.ann.main.crabs._notes[-1][1]
	await until(func() -> bool: return phones.cat.main.hud.toast_text().contains("rings the shell chime"), "Cat, who plays without sound, reads it")
	touches("cat")._reach(uid)
	check(phones.cat.main.crabs._notes[-1][1] == high - 5, "Cat answers lower on her own phone")
	await until(func() -> bool: return phones.ann.main.crabs._notes.any(func(n: Array) -> bool: return n[1] < high - 5 + 0.1 and n[1] == high - 5), "and on Ann's")
	await tap_thing("ann", uid)
	await until(func() -> bool: return phones.ben.main.crabs._notes.any(func(n: Array) -> bool: return n[1] == high - 12), "the host is third, and lower again")
	phones.cat.main.sound.on = true
	await picture("ben", "chime")
	check(touches("ann")._rung[uid].n == 2, "three people, three steps")
	await wait(7.0)
	touches("ben")._reach(uid)
	check(touches("ben")._rung[uid].n == 0, "after a while it begins from the top")


func whistle() -> void:
	var uid: int = await only("perch_post")
	await tap_thing("cat", uid)
	await until(func() -> bool: return touches("ben")._rung.has(uid), "Ben hears Cat whistle")
	check(phones.cat.main.hud.toast_text() == "Free to anyone with wings.", "Cat reads about the perch: " + phones.cat.main.hud.toast_text())


func splash() -> void:
	var uid: int = await only("water_bowl")
	var group: SmallCrabs = phones.ann.main.crabs.at_home
	for p in group.pals:
		p.wait = 99.0
		p.pose = ""
		p.perch = {}
	var before := str(phones.ben.sim.state.home)
	await tap_thing("ben", uid)
	await until(func() -> bool: return phones.ben.main.person.action == "splash", "Ben splashes")
	await until(func() -> bool: return company("cat").people.ben.person.action == "splash", "Cat sees him")
	await until(func() -> bool: return touches("cat")._rung.has(uid) and phones.cat.main._drop_t < 1.0, "and the drops")
	await picture("cat", "splash")
	var at := Sim.tile_of(phones.ann.sim.by_uid(uid))
	await until(func() -> bool: return group.pals.any(func(p: SmallCrabs.Pal) -> bool: return p.path.is_empty() and (p.tile - at).length() < 3.0), "a small crab comes to look")
	check(str(phones.ben.sim.state.home) == before, "Ben's own home is untouched")
	touches("ann").use(phones.ann.sim.by_uid(uid))
	await until(func() -> bool: return touches("ben")._rung[uid].who == "them", "Ann's splash is seen by Ben")


func rubbish() -> void:
	var bench: int = await only("bench")
	var lamp: Dictionary = phones.ann.sim.by_uid(3)
	await wait(1.0)
	var ann: Together = phones.ann.main.together
	lamp.on = true
	var before := str(phones.ann.sim.state.home)
	for value: Variant in [bench, 1, 99999, -1, "3", "RUDE", null, [], {}, [3], INF, NAN, 1e300, true]:
		ann.touches._asked("ben", Friends.whole(value, -1))
		for what: String in ["touch", "look", "rang", "cooking"]:
			ann.party._paces.clear()
			ann._told("ben", what, {"u": value, "n": value, "c": value})
			for who: String in ["ben", "cat"]:
				phones[who].main.together.party._paces.clear()
				phones[who].main.together._told("ann", what, {"u": value, "n": value, "c": value})
				phones[who].main.together._told("nobody", what, {"n": value})
	var luck := RandomNumberGenerator.new()
	luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5
	for i in 400:
		var what: String = ["touch", "look", "rang", "cooking"][i % 4]
		for pair: Array in [["ann", "cat"], ["ben", "ann"]]:
			phones[pair[0]].main.together.party._paces.clear()
			phones[pair[0]].main.together._told(pair[1], what, Hostile.Junk.spoil({"u": bench, "n": 1, "c": true}, luck))
	check(not Hostile.RUDE in phones.ann.main.hud.toast_text() + phones.ben.main.hud.toast_text(), "and none of it is shown")
	lamp.on = true  # Some of the numbers come out as the lamp's, and that may be touched.
	check(str(phones.ann.sim.state.home) == before, "nothing that isn't on the list does anything")
	check(touches("ben")._steam_for == 0.0, "a bench doesn't steam")
	await wait(0.5)
	await tap_thing("ben", bench)
	await until(func() -> bool: return phones.ben.main.person.action == "sit", "a bench is for sitting")


func steam() -> void:
	await tap_tile("ben", phones.ben.main.free_tile_near(Vector2i(1, 4)))
	var fire: int = await only("fire_ring")
	phones.ann.sim.by_uid(fire).on = true
	phones.ann.main.home.refresh()
	var cooking: Cooking = phones.ann.main.cooking
	phones.ann.sim.state.bag.gifts["ginger"] = 3
	cooking._fire = fire
	cooking.pot.assign(["ginger"])
	cooking.start(false)
	await until(func() -> bool: return touches("ben")._steam_for > 0.0 and touches("cat")._steam_for > 0.0, "the pot steams on every phone")
	phones.ben.main.view.turn += 0.8
	Engine.time_scale = 0.4
	await picture("ben", "steam")
	Engine.time_scale = 4.0
	await until(func() -> bool: return not cooking.busy(), "the pot is done")
	await until(func() -> bool: return touches("ben")._steam_for == 0.0 and not touches("ben")._steam[0].visible, "and the steam goes")


func animals() -> void:
	var home: Home = away("ben").home
	check(home.animals.has("crablets"), "a crablet is here")
	await calm("ben")
	var at := func() -> Vector2: return on_screen("ben", home.animal_middle("crablets"))
	for again in 3:  # A small crab may walk in front just as the finger comes down.
		for i in 40:  # Until no small crab is nearer to the finger.
			phones.ben.main.hands.thing_at(at.call())
			if company("ben").at(at.call()) == "" and phones.ben.main.hands.gap_to_thing > 40.0 and not away("ben").pals.pals.any(func(p: SmallCrabs.Pal) -> bool: return phones.ben.main.screen_gap(p.middle(), at.call()) < 32.0):
				break
			phones.ben.main.view.turn += 0.45
			await wait(0.5)
		await tap_at("ben", at.call())
		await wait(1.0)
		if phones.ben.main.close.is_on():
			break
		await calm("ben")
	check(phones.ben.main.close.is_on(), "whoever is touched has a word for Ben: " + phones.ben.main.hud.toast_text())
	await calm("ben")
	for id: String in phones.ben.main.content.creatures:
		for step: String in ["passing", "visiting", "settled"]:
			away("ben").sim.state.creatures[id] = {"step": step}
			var words := touches("ben").about_animal(id)
			check(words != "" and not " your " in words, "said to a guest: " + words)


func ashore() -> void:
	var ann: Node = phones.ann.main
	var bowl: int = await only("water_bowl")
	ann.ashore.go_down()
	await until(func() -> bool: return company("ben").people.ann.down and ann.shore != null, "Ann is at the beach")
	await wait(2.5)
	ann.crabs._notes.clear()
	var was := lit("ann", 3)
	await tap_thing("ben", 3)
	await until(func() -> bool: return lit("ann", 3) != was and agree(3), "the lamp still answers")
	touches("ben")._rung.clear()
	await wait(1.1)
	await tap_thing("cat", bowl)
	await until(func() -> bool: return touches("ben")._rung.has(bowl), "and so does the water")
	ann.ashore.go_up()
	await until(func() -> bool: return ann.shore == null and ann.mode == ann.Mode.HOME, "Ann is back")


## Somebody goes, or everybody does, while a guest is on the way to something.
func leaving() -> void:
	touches("ben").use(away("ben").sim.by_uid(3))
	phones.cat.main.together.go_home()
	await until(func() -> bool: return company("ann").people.size() == 1, "Cat has gone")
	touches("ben").use(away("ben").sim.by_uid(3))
	phones.ann.main.together.goodnight()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and phones.cat.main.mode == phones.cat.main.Mode.HOME, "everybody is home again", 30.0)
	await wait(1.5)
	check(touches("ben")._rung.is_empty() and touches("ann")._switched.is_empty(), "and nothing is left over")
	var own: Dictionary = phones.ann.sim.by_uid(3)
	var was: bool = phones.ann.sim.is_on(own)
	phones.ann.main.uses.touch(own, Vector2.ZERO)
	check(phones.ann.sim.is_on(own) != was, "alone at home a lamp is a lamp")


## A copy of Ann's home, while she is out. Nobody else hears, and her lamps stay as she left them.
func friend_is_out() -> void:
	var main: Node = phones.ben.main
	put("water_bowl")
	Visits.switched_on = true
	Visits.take_lock(main.sim, preload("res://tests/pretend_lock.gd").new_lock())
	var state := Visits.as_seen(Party.unpack(Party.pack(Friends.for_friends(phones.ann.sim.state))), main.sim)
	main.together.neighbours.copies[77] = {"state": state, "tide": [], "crabs": []}
	main.together.neighbours.go({"uid": 77, "name": "n_fern", "slot": 1, "acts": [], "gifts": [], "n": 0, "sent": 0})
	await until(func() -> bool: return main.mode == main.Mode.VISITING and not main.together._turning, "Ben is at Ann's while she is out")
	var said := wire.log.size()
	var bowl := {}
	for item: Dictionary in main.here_sim().state.home.items:
		if item.id == "water_bowl":
			bowl = item
	var was := lit("ben", 3)
	main.together.away._use(main.here_sim().by_uid(3))
	check(main.hud.toast_text().contains("stays where it is"), "a lamp only has words: " + main.hud.toast_text())
	await wait(1.0)
	check(lit("ben", 3) == was, "and stays as it is")
	main.together.away._use(bowl)
	await until(func() -> bool: return main.person.action == "splash", "the water splashes")
	check(wire.log.size() == said, "and nobody else is told")
