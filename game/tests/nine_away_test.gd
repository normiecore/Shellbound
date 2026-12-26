extends "res://tests/evening_kit.gd"
## A message is answered or a call taken with the game still open. Under half an hour later the player goes on where they
## were, and only time has caught up. After longer they begin at home, as when the game is opened.
##   scripts/test.py nine_away

const MINUTE := 1.0 / 60.0


## Away for so many minutes, and the game has had a moment to notice.
func away(minutes: float) -> void:
	await put_away(minutes * MINUTE)
	await wait(1.5)


func case_on_a_beach() -> void:
	await quiet_home([], [["pigface", 2, 2, 0]], "long_sand")
	sim.state.home.plants[0].stage_ready_utc = main.clock.now() + 600.0
	await go_ashore()
	main.set_light("night" if main.light_now() != "night" else "day")
	var light: String = main.light_override
	var tile: Vector2i = main.walker.tile
	main.open_settings()
	await wait(0.5)
	var page: Node = main.hud._sheet
	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	check(main.save_file.read().last_seen_utc >= main.clock.now() - 2.0, "the home is saved at once")
	await away(29.0)
	check(main.mode == main.Mode.SHORE and main.shore != null and sim.ashore and main.walker.tile == tile, "the player is where they were on the sand")
	check(main.hud.is_open() and main.hud._sheet == page, "with the same page open")
	check(main.light_override == light and light != "", "in the light they chose")
	check(int(sim.state.home.plants[0].stage) == 1, "and what was due to grow has grown")
	check(sim.state.last_seen_utc > main.clock.now() - 3.0, "time has caught up")
	main.hud.close()
	await go_home()
	check(main.mode == main.Mode.HOME, "they can go home as always")
	await go_ashore()
	await away(31.0)
	check(main.mode == main.Mode.HOME and main.shore == null and not sim.ashore and main.light_override == "", "after longer they begin at home")


func case_closed_by_the_phone() -> void:
	await quiet_home([], [], "long_sand")
	await go_ashore()
	main.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	main.swap_home(main.clock.skipped + 600.0)  # Nothing is saved again.
	sim = main.sim
	await wait(3.0)
	check(main.mode == main.Mode.HOME and main.shore == null, "a game that was closed opens at home")


## It is due to go and gets there, or is still on its way, or got there while they were in the seat.
func case_the_crab_walks_on() -> void:
	for how: Array in [["home", 1.0, 20.0], ["home", 18.5, 20.0], ["page", 1.0, 20.0], ["seat", 1.0, 20.0]]:
		await quiet_home([["bench", 2, 4]], [], "long_sand")
		var to: String = sim.state.crab.next_place
		if how[0] == "seat":
			main.travel.go()
			await until(func() -> bool: return main.travel.seated, "in the seat")
			await wait(4.0)
		elif how[0] == "page":
			main.satchel.open()
			await wait(1.0)
		main.hud.hush()
		sim.state.crab.leaves_utc = main.clock.now() + how[1] * 60.0
		await put_away(how[2] * MINUTE)
		await process_frame
		var rest: Array = main.crab_pose()
		check(main.crab.position.distance_to(rest[0]) < 1.0, "%s: the crab is where it has got to" % how[0])
		await wait(1.0)
		if how[1] < 5.0:
			check(sim.state.crab.place == to and not sim.is_walking(), "%s: it has arrived at %s" % [how[0], to])
			check(main.content.name_of(to).to_lower() in main.hud.toast_text().to_lower() or main.hud.toast_text() == main.words.arrive.get(to, "?"), "%s: which is said once: %s" % [how[0], main.hud.toast_text()])
		else:
			check(sim.is_walking() and main.crab_is_moving(), "it is on its way")
			check(main.content.place_in(to) in main.hud.toast_text(), "and that is said: " + main.hud.toast_text())
		check(main.travel.seated == (how[0] == "seat") and main.hud.cloth.open == (how[0] == "page"), "%s: the player is as they were" % how[0])
		if how[0] == "seat":
			main.travel.leave()
		main.hud.close()
		if how[0] == "seat":
			await go_ashore()
			check(main.ashore.land().place == to and main.ashore.is_dressed(), "%s: and they can step off there" % how[0])


## A quiet thing goes on, and is left as always.
func case_a_quiet_thing_goes_on() -> void:
	for id: String in ["shell", "chamber"]:
		var it := await ashore_for(id)
		await go_in(it, 1)
		await away(20.0)
		check(it.on and main.pastimes.is_on(), id + " goes on")
		it.leave()
		await until(func() -> bool: return not main.pastimes.is_on() and main.mode == main.Mode.SHORE, id + ": out again", 40.0)
		await wait(1.0)
		check_outside(id)


func case_in_a_room() -> void:
	await quiet_home([["hut", 1, 1]], [], "long_sand")
	sim.state.crab.leaves_utc = main.clock.now() + 120.0
	var to: String = sim.state.crab.next_place
	main.stories.go_in(thing("hut"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "going into the hut", 40.0)
	await away(20.0)
	check(main.rooms.on() and main.mode == main.Mode.HOME, "they are still in the hut")
	check(main.save_file.read().home.items.any(func(i: Dictionary) -> bool: return i.id == "hut"), "and the whole home is what was saved")
	await main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME, "out of the door", 20.0)
	await wait(2.0)
	check(sim.state.crab.place == to and main.crab.position.distance_to(main.crab_pose()[0]) < 1.0 and main.person.is_visible_in_tree(), "the crab has walked on meanwhile")


func case_half_way() -> void:
	await quiet_home([["bench", 2, 4], ["kiln", 0, 0]], [], "long_sand")
	sim.state.bag.materials.clay = 2
	thing("kiln").look = {}
	check(Refine.fill(sim, thing("kiln"), 1, main.clock.now()) > 0, "the kiln is filled")
	main.ashore.go_down()
	await until(func() -> bool: return main.crab.offer > 0.1, "the claw comes up")
	await away(10.0)
	await until(func() -> bool: return main.mode == main.Mode.SHORE, "they get down to the beach", 30.0)
	var who: String = main.shore.people.keys()[0] if not main.shore.people.is_empty() else ""
	if who != "":
		main.islanders.talk(who)
		await wait(1.5)
		var said := on_panel()
		await away(10.0)
		check(main.hud.is_open() and on_panel() == said, "a talk waits where it was: " + said)
		check(Refine.is_done(sim, thing("kiln"), main.clock.now()) and Refine.comes_of(thing("kiln")) > 0, "and the bricks are done, and wait in the kiln")
		while main.hud.is_open():
			main.hud.close()
			await wait(0.5)
	else:
		check(false, "somebody is there to talk to")
	await go_home()
	main.uses.sit(thing("bench"))
	await until(func() -> bool: return main.person.action == "sit", "sitting down")
	await away(10.0)
	check(main.person.action == "sit", "they are still sitting")
	await tap_at(on_screen(main.home.to_global(main.home.tile_middle(Vector2i(4, 5)))))
	await wait(2.0)
	touch(on_screen(main.home.things[int(thing("bench").uid)].global_position + Vector3(0, 0.25, 0)), true)
	await until(func() -> bool: return main.hands.busy(), "holding the bench lifts it")
	await away(10.0)
	check(not main.hands.busy() and Sim.tile_of(thing("bench")) == Vector2i(2, 4), "what was in the hand is back where it stood")


func case_whatever_the_clock_does() -> void:
	await quiet_home([], [["pigface", 2, 2, 0]], "long_sand")
	await go_ashore()
	var left: float = sim.state.home.plants[0].stage_ready_utc - main.clock.now()
	await away(-20.0)
	check(main.mode == main.Mode.SHORE and absf(sim.state.home.plants[0].stage_ready_utc - main.clock.now() - left) < 10.0, "set back, the wait is as long as it was")
	await away(20.0)
	check(main.mode == main.Mode.SHORE, "and set right again they are still there")
	await go_home()
	await clock_moves(86400.0 - fposmod(main.clock.now() + GameClock.zone(), 86400.0) - 300.0)
	await go_ashore()
	var visit := int(sim.state.visit.number)
	await away(10.0)
	check(main.mode == main.Mode.SHORE and int(sim.state.visit.number) == visit, "past midnight it is still the same visit")


## Before the first touch nothing goes on without them, as before.
func case_the_opening() -> void:
	await open_home()
	await away(10.0)
	check(main.mode == main.Mode.WAKING and main.clock.now() - sim.state.created_utc < 10.0, "the first morning is still to come")


## Another phone has played on, and that is found out while the player is on a beach. It is asked once they are home.
func case_another_phone_has_played_on() -> void:
	await quiet_home([], [], "long_sand")
	var backup: Node = main.backup
	var had := [backup.apple, backup.on, backup._ask, backup._asked, backup._open_for]
	backup.apple = Node.new()
	backup.on = true
	await go_ashore()
	backup.apple.set_script(preload("res://tests/nine_away_test.gd").quiet_apple())
	var copy: Dictionary = backup.copies.wrap(sim.state.duplicate(true), "iPad")
	backup._ask = copy
	backup._asked = false
	backup._open_for = backup.ASK_WITHIN - 6.0
	await wait(12.0)
	check(not main.hud.is_open(), "nothing is asked on the beach")
	await go_home()
	main.nipper._queue.clear()
	await until(func() -> bool: return main.hud.is_open() and button(main.words.backup.keep_this) != null, "it is asked at home", 60.0)
	main.hud.close()
	backup.apple.free()
	backup.apple = had[0]
	backup.on = had[1]
	backup._ask = had[2]
	backup._asked = had[3]
	backup._open_for = had[4]


static func quiet_apple() -> GDScript:
	var s := GDScript.new()
	s.source_code = "extends Node\nfunc ask(_what: String, _with := {}) -> bool:\n\treturn true\n"
	s.reload()
	return s
