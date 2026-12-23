extends "res://tests/pastime_kit.gd"
## Sitting down and doing nothing: words fade, the view goes round, nothing is missed, and one touch brings it all back.


func play() -> void:
	var quiet: Quiet = main.quiet
	light("dusk")
	await settle("bench")
	var from: float = main.view.turn
	main.nipper.say("Something not at all urgent.")
	check(main.hud.toast_text() == "", "nobody is spoken to while resting")
	await wait(4.0)
	check(main.hud.satchel.self_modulate.a < 0.05 and main.hud.dial.self_modulate.a < 0.05 and main.hud._goal.self_modulate.a < 0.05 and not main.hud.note.visible, "words and buttons are gone")
	check(main.view.turn != from, "the view drifts")
	var seen := {}
	for i in 200:  # Four minutes. The person stays put and the view goes elsewhere now and then.
		await wait(1.2)
		seen[quiet._view.get("id", "")] = true
		if quiet.veil < 0.05 and quiet._open <= 0.0 and quiet._spoilt == 0.0:
			check(main.view.global_position.y > 0.3, "the camera is above the water (%s)" % quiet._view.get("id"))
	check(seen.size() >= 3, "it looks at different things: %s" % [seen.keys()])
	check(quiet.resting(), "and rests all the while")
	check(main.look._rest > 0, "with fewer pictures")
	# A finger that slides looks round. A tap only says hello.
	await stroke([Vector2(100, 400), Vector2(260, 400)], 0.4)
	check(quiet.resting(), "looking round does not end it")
	# The phone takes the finger away, as for a call. Nothing is held on to, and it counts as no touch.
	touch(Vector2(195, 500), true)
	await wait(0.1)
	var gone := InputEventScreenTouch.new()
	gone.index = 5
	gone.position = Vector2(-1, -1)
	gone.canceled = true
	Input.parse_input_event(gone)
	Input.flush_buffered_events()
	await wait(0.1)
	check(quiet.resting() and quiet._fingers.is_empty(), "a finger taken away does not end it")
	var tile: Vector2i = main.walker.tile
	var news: String = main.hud.kept[0]  # Nipper's words, or whichever animal called since.
	await tap_at(Vector2(195, 600))
	await wait(0.2)
	check(not quiet.resting() and main.look._rest == 0, "a touch wakes it")
	check(main.hud.toast_text() == news, "what was said meanwhile is said now (\"%s\")" % main.hud.toast_text())
	await wait(2.0)
	check(main.walker.tile == tile and not main.hud.is_open(), "and does nothing else")
	check(main.hud.satchel.self_modulate.a > 0.95 and main.hud.note.there > 0.95 and main.view.shot == "home", "everything is back")

	# Soon after settling a touch does what it always does.
	await settle("bench")
	await wait(3.0)
	await tap_at(main.hud.cog.get_global_rect().get_center())
	await until(func() -> bool: return main.hud.is_open(), "an early touch goes straight through")
	main.hud.close()
	await wait(9.0)

	# Standing about: they find a seat by themselves.
	quiet.wake()
	main.walker.enter(Vector2i(2, 2), main.home.tile_middle, main.open_at_home)
	main.travel.touched()
	await until(func() -> bool: return quiet.resting(), "someone left standing sits down and rests", 90.0)

	# Something new does not begin while nobody looks, something known may.
	check(not quiet.is_watched(), "nobody has touched it for a while")

	# After two hours like this a new visit has begun.
	var visit := int(sim.state.visit.number)
	sim.state.visit.started_utc = main.clock.now() - 3.0 * 3600.0
	await until(func() -> bool: return int(sim.state.visit.number) > visit, "a new visit begins by itself", 400.0)
	check(quiet.resting(), "without waking anybody")

	# How long the phone stays awake.
	main.gauge.phone = {"charging": false}
	main.travel.untouched = 3000.0
	quiet._keep_awake(true)
	check(not quiet.keeps_awake(), "on its battery the phone may lock in the end")
	main.gauge.phone = {"charging": true}
	quiet._keep_awake(true)
	check(quiet.keeps_awake(), "while it charges it stays on")
	quiet._keep_awake(false)
	check(not quiet.keeps_awake(), "a page left open locks as usual")
	quiet.wake()
	await wait(1.0)
	check(quiet.keeps_awake(), "back in play it stays on")

	# With less movement the view stands still.
	main.view.still = true
	await settle("bench")
	from = main.view.turn
	await wait(5.0)
	check(main.view.turn == from, "less movement: no drift")
	quiet.wake()
	main.view.still = false

	# On a beach, in the front seat, and looking at the whole crab.
	await stand_on("long_sand")
	await until(func() -> bool: return quiet.resting(), "on a beach too", 90.0)
	await tap_at(Vector2(195, 500))
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(1.0)
	main.travel.go()
	await until(func() -> bool: return quiet.resting(), "in the front seat too", 60.0)
	check(quiet._view.id == "front", "looking ahead first")
	quiet.wake()
	main.travel.leave()
	main.set_mode(main.Mode.LOOKING)
	await until(func() -> bool: return quiet.resting(), "looking at the crab too", 60.0)
	quiet.wake()

	# In the hammock, no answer to when to get up means looking at the sky.
	main.set_mode(main.Mode.HOME)
	sim.state.home.items = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "lantern")
	sim.state.home.plants = []
	main._lie_down(put("hammock", Vector2i(3, 3)))
	await until(func() -> bool: return main.hud.is_open(), "they are asked when to get up", 30.0)
	await until(func() -> bool: return main.pastimes.now == main.pastimes.named("stars"), "and left to look up", 30.0)
	check(not main.hud.is_open() and main.person.action == "lie", "lying as they were")
	main.pastimes.leave()

	# An old home knows nothing of all this.
	sim.state.erase("quiet")
	Calm.ensure(sim)
	await through_file()
	check(Calm.of(sim).brought is Array, "an old home opens")


func settle(on: String) -> void:
	main.uses.sit(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == on)[0])
	await until(func() -> bool: return main.quiet.resting(), "someone who sits comes to rest", 40.0)
