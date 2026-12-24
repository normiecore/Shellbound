extends "res://tests/faults.gd"
## Faults in what came on the evening of 23 December: the string into the clouds, the listening shell, the plug, the cup's
## bites and the chamber under the caves, when something comes in between.

const WHERE := {"shell": "long_sand", "string": "grass_shoulder", "plug": "washing_cove", "chamber": "sounding_caves"}


func pastime(id: String) -> Pastime:
	return main.pastimes.named(id)


## Ashore, at the place of one of these.
func ashore_for(id: String, change := Callable()) -> Pastime:
	await quiet_home([], [], WHERE[id])
	if id == "chamber" and "s_marks" not in sim.state.secrets:
		sim.state.secrets.append("s_marks")
	if change.is_valid():
		change.call()
	await go_ashore()
	return pastime(id)


func go_ashore() -> void:
	main.ashore.go_down()
	await until(func() -> bool: return main.mode == main.Mode.SHORE and not main.walker.is_walking(), "going ashore", 60.0)
	await wait(1.0)


func begin(it: Pastime) -> void:
	if it.id == "chamber":
		it.enter(main.shore)
	else:
		it.start()
	await until(func() -> bool: return it.on, "%s begins" % it.id, 30.0)


## As far in as that: 0 just begun, 1 on the way, 2 there.
func go_in(it: Pastime, far: int) -> void:
	await begin(it)
	await wait(1.0)
	if far == 0 or it.id == "chamber":
		return
	for i in 60:
		var from := Vector2(200, 300) if it.id == "string" else Vector2(200, 620)
		await drag(from, from + Vector2(0, 260 if it.id == "string" else -260))
		await wait(0.2)
		if it.stage >= far:
			break
	check(it.stage >= far, "%s gets to stage %d" % [it.id, far])


## Everything outside is as it was, and the player stands on their own feet somewhere.
func check_outside(what: String) -> void:
	check(not main.pastimes.is_on(), what + ": nothing is being done")
	check(main.look._sky.visible and main.weather.visible, what + ": there is a sky")
	check(main.person.is_visible_in_tree(), what + ": the player can be seen")
	check(main.mode in [main.Mode.HOME, main.Mode.SHORE], what + ": in the garden or ashore")
	check(main.person.get_parent() == (main.shore if main.shore else main.home), what + ": where they belong")
	var string: Pastime = pastime("string")
	check(string._cloud.visible and string._line.visible and not (is_instance_valid(string._door) and string._door.visible), what + ": the string hangs from its cloud")
	check(pastime("plug")._rest.visible, what + ": the plug is in its pool")
	for id: String in ["shell", "plug"]:
		var room: Node3D = pastime(id)._inside if id == "shell" else pastime(id)._well
		check(not (is_instance_valid(room) and room.visible), what + ": nobody sees the inside of the " + id)
	check(pastime("chamber")._root == null, what + ": the chamber is put away")
	check(main.pastimes._shown == {} or not main.pastimes.is_on(), what)


## Each, at each stage, with the phone put away for a moment, for hours, the game closed, or another home opened.
func case_anything_can_come_in_between() -> void:
	for id: String in WHERE:
		for far in (1 if id == "chamber" else 3):
			for how: String in ["call", "hours", "close", "other", "button"]:
				var it: Pastime = await ashore_for(id)
				await go_in(it, far)
				var what := "%s at %d, %s" % [id, far, how]
				touch(Vector2(200, 500), true)
				await wait(0.1)
				match how:
					"call":
						await put_away(0.01)
						await wait(2.0)
						check(it.on, what + ": it goes on")
						touch(Vector2(200, 500), false)
						await tap_at(main.pastimes._button.get_global_rect().get_center())
					"hours":
						await put_away(30.0)
					"close":
						await close_and_open()
					"other":
						main.swap_home(main.clock.skipped, true)
						sim = main.sim
						await wait(1.0)
						continue
					"button":
						touch(Vector2(200, 500), false)
						await tap_at(main.pastimes._button.get_global_rect().get_center())
				touch(Vector2(200, 500), false)
				await wait(3.0)
				check_outside(what)
				for line in odd():
					check(false, what + ": " + line)


## Down the steps and away again before the page has turned.
func case_the_page_turns_for_somebody_else() -> void:
	for how in 3:
		var it: Pastime = await ashore_for("chamber")
		it.enter(main.shore)
		await wait([0.05, 0.3, 0.6][how])
		await close_and_open()
		await wait(3.0)
		check_outside("chamber, closed after %d" % how)


## Somebody who went up right after the third picture never heard the crab answer. It was never told again.
func case_the_answer_is_not_lost() -> void:
	var it: Pastime = await ashore_for("chamber", func() -> void: Calm.part(sim, "chamber").told = 2)
	await begin(it)
	await wait(2.0)
	it._strike()
	await until(func() -> bool: return it._told() == 3, "the third picture", 20.0)
	await wait(1.0)
	it.leave()
	await wait(2.0)
	await begin(it)
	await wait(8.0)
	it._strike()
	await until(func() -> bool: return main.hud.toast_text().contains(sim.state.crab.name), "the crab answers the next time", 20.0)
	check(not main.hud.is_open(), "before anybody is asked about the bell")
	await wait(8.0)
	it._strike()
	await until(func() -> bool: return main.hud.is_open(), "and then it is asked", 20.0)


## A picture whose words nobody had seen yet counted as told.
func case_a_picture_is_told_with_its_words() -> void:
	var it: Pastime = await ashore_for("chamber")
	await begin(it)
	await wait(2.0)
	it._strike()
	await until(func() -> bool: return it._row == 1, "the worms begin", 20.0)
	it.leave()
	await wait(1.0)
	check(it._told() == 0, "it waits where it was left")


## A story seen to its end was only counted by the door. With the phone put away or closed inside, Nell's never began.
func case_a_story_counts_however_they_leave() -> void:
	var ends := {"hut": ["told:hut", "long_sand"], "boathouse": ["told:boathouse", "river_mouth"], "bath": ["told:bath", "river_mouth"], "house": ["told:shell", "grass_shoulder"], "chamber": ["told:below", "sounding_caves"]}
	var all_seen := func(id: String) -> void: Calm.part(sim, id).merge({"told": 3, "seen": true} if id == "boathouse" else {"told": 3}, true)
	for id: String in ends:
		await calm([], [], ends[id][1])
		sim.state.steps_seen.erase(ends[id][0])
		await go_ashore()
		var it := pastime(id)
		it.start()
		await wait(0.5)
		all_seen.call(id)
		check(not sim.seen(ends[id][0]), id + ": not while they are still inside")
		await put_away(1.0)
		await wait(1.0)
		check(not it.on and sim.seen(ends[id][0]), id + ": it counts when the phone is put away in there")
	await calm()
	for id: String in ends:  # A home that was left like that by an earlier build.
		sim.state.steps_seen.erase(ends[id][0])
		all_seen.call(id)
	await close_and_open()
	for id: String in ends:
		check(sim.seen(ends[id][0]), id + ": and it is made good when the home opens")
	check(not pastime("chamber")._answered(), "the crab can still be heard down there")


## Back from the steamed-up wall, a touch on it said the tiles were plain, and the wiping couldn't go on.
func case_a_steamed_wall_can_be_gone_back_to() -> void:
	await calm([], [], "river_mouth")
	Calm.part(sim, "bath").erase("told")
	await go_ashore()
	var it := pastime("bath")
	await begin(it)
	await wait(1.0)
	it._turn_tap()
	await until(func() -> bool: return it._wiping and not it._busy, "the tiles steam up", 20.0)
	it.back()
	await wait(3.0)
	check(it.on and not it._wiping, "one step back")
	main.hud.hush()
	await tap_at(on_screen(it._root.global_transform * BathModels.WALL))
	await wait(1.0)
	check(it._wiping and it._told() == 0, "a touch on the wall goes on with it")
	check(main.hud.toast_text() not in [it.words.dry] + it.words.pictures, "and nothing is told before it is wiped")
	it.leave()


<<<<<<< HEAD
<<<<<<< HEAD
=======
>>>>>>> 1f80be6 (The door lamp lights itself at home even if the game was closed while ashore)
## The lamp from the old shell goes out while they are ashore. If the game was closed there, it never lit itself again.
func case_the_door_lamp_welcomes_them_after_a_break() -> void:
	for how: String in ["put away", "closed"]:
		await calm([["door_lamp", 3, 4]], [], "grass_shoulder")
		Calm.part(sim, "house").lamp = true
		check(sim.is_on(thing("door_lamp")), "it is lit")
		await go_ashore()
		check(not sim.is_on(thing("door_lamp")), "it is out while they are ashore")
		if how == "closed":
			await close_and_open()
		else:
			await put_away(1.0)
		await wait(1.0)
		while main.hud.is_open():
			main.hud.close()
			await wait(0.5)
		await wait(3.0)
		check(sim.is_on(thing("door_lamp")), how + " ashore: it lights itself once they are home")
	sim.switch(thing("door_lamp"))
	await close_and_open()
	await wait(4.0)
	check(not sim.is_on(thing("door_lamp")), "put out by hand at home, it stays out")


<<<<<<< HEAD
=======
>>>>>>> f3fccb5 (A touch on the steamed-up bath tiles goes on with the wiping after stepping back)
=======
>>>>>>> 1f80be6 (The door lamp lights itself at home even if the game was closed while ashore)
## Taken home, and up the steps at once.
func case_the_bell_comes_along() -> void:
	var it: Pastime = await ashore_for("chamber", func() -> void: Calm.part(sim, "chamber").merge({"told": 3, "answered": true}, true))
	await begin(it)
	await wait(1.0)
	it._take()
	await process_frame
	it.leave()
	await wait(2.0)
	await close_and_open()
	check(sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "deep_bell").size() == 1, "there is one bell")
	check(it._has_bell(), "and none down there")


## Words that open while somebody is on the way there were shut unread when they arrived, and what follows from them never came.
func case_words_are_not_shut_by_arriving() -> void:
	for id: String in ["shell", "string", "plug"]:
		var it: Pastime = await ashore_for(id)
		main.walker.enter(main.shore.free_near(it.STAND + Vector2i(0, 2)) if main.shore.has_method("free_near") else it.STAND, main.shore.at, main.shore.can_walk)
		var read := [false]
		main.walker.go([it.STAND] as Array[Vector2i], false, func() -> void: pass)
		await until(func() -> bool: return not main.walker.is_walking(), "standing there")
		await wait(1.0)
		var at := func() -> Vector2: return on_screen(it._mouth() if id == "shell" else it._shore.to_global(it.POOL) if id == "plug" else it._shore.to_global(it._foot() + Vector3(0, 0.6, 0)))
		main.walker.enter(it.STAND + Vector2i(0, 1), main.shore.at, func(_t: Vector2i) -> bool: return true)
		await bring(at)
		await tap_at(at.call())
		main.hud.open_talk("", ["Words."], func() -> void:
			read[0] = true
			main.hud.close())
		await wait(5.0)
		check(main.hud.is_open() and not it.on, "%s: the words stay" % id)
		main.hud.close()


## Homes in which the slab had already rolled aside.
func case_an_open_door_leads_down() -> void:
	for file: String in DirAccess.get_files_at("res://tests/homes/"):
		if not file.ends_with(".json"):
			continue
		var was := SaveFile.decode(FileAccess.get_file_as_string("res://tests/homes/" + file))
		if "water" not in was.steps_seen or not was.places.has("sounding_caves") and file < "20261222.2117":
			continue
		if "s_marks" not in was.secrets:
			was.secrets.append("s_marks")
		was.crab.place = "sounding_caves"
		was.crab.next_place = sim.content.neighbours("sounding_caves")[0]
		was.crab.merge({"state": "resting", "walk_started_utc": null, "arrived_utc": GameClock.time() - 60.0, "leaves_utc": GameClock.time() + 90000.0, "rest_until_utc": GameClock.time() - 10.0}, true)
		was.test_skip_seconds = 0.0
		was.last_seen_utc = GameClock.time() - 5.0
		await open_home(was)
		while main.hud.is_open():
			main.hud.close()
			await wait(0.5)
		if sim.state.crab.place != "sounding_caves" or sim.is_walking():
			check(false, "%s: the crab is at %s" % [file, sim.state.crab.place])
			continue
		await go_ashore()
		check(main.shore.extras.way_light.visible, file + ": light comes up the steps")
		var steps: Array = main.stories.points(main.shore).filter(func(p: Array) -> bool: return p[0] == "marks")
		var at := func() -> Vector2: return on_screen(steps[0][1])
		await bring(at)
		await tap_at(at.call())
		await until(func() -> bool: return pastime("chamber").on, file + ": a touch goes down", 30.0)
		await wait(2.0)
		check(pastime("chamber")._bell != null, file + ": the bell hangs there")
		main.pastimes.now.back()
		await until(func() -> bool: return main.mode == main.Mode.SHORE, "up again", 20.0)
		check(main.shore.can_walk(main.walker.tile), file + ": on the ground")


## Somebody had just pulled at the cup of the last home, and the next home's cup counted that as being quick.
func case_a_pull_stays_with_its_home() -> void:
	await quiet_home()
	var cup: Pastime = pastime("cup")
	cup._quick = true
	cup._again = 5.0
	cup._bite._go(Bite.PULLING)
	await quiet_home()
	check(not cup._quick and cup._again <= 0.0 and not cup._bite.in_time() and cup._bite.stage != Bite.PULLING, "it starts afresh")


## The crab answered the bell over a page that had been opened meanwhile.
func case_the_answer_waits_for_nobody_reading() -> void:
	await quiet_home([["deep_bell", 2, 3]])
	main.uses._bell(thing("deep_bell"))
	await wait(0.5)
	main.hud.open_talk("", ["Words."], main.hud.close)
	await wait(2.5)
	check(main.hud.is_open() and not main.hud.toast_text().contains(sim.state.crab.name), "nothing is said over it")
	main.hud.close()


## The bell struck, the way up touched twice, and the phone put away, all while the page turns.
func case_the_chamber_is_left_in_a_hurry() -> void:
	var it: Pastime = await ashore_for("chamber", func() -> void: Calm.part(sim, "chamber").merge({"told": 3, "answered": true}, true))
	for how in 3:
		await begin(it)
		await wait(1.5)
		it.back()
		await wait([0.0, 0.1, 0.4][how])
		it.back()
		it._strike()
		if how == 2:
			await put_away(30.0)
		await until(func() -> bool: return not it.on and main._page <= 0.0, "up the steps", 20.0)
		await wait(8.0)
		check(not main.hud.is_open(), "nobody is asked about the bell up here")
		main.hud.close()
		check_outside("in a hurry, %d" % how)
		if main.mode != main.Mode.SHORE:
			await go_ashore()
