extends "res://tests/home_base.gd"
## Evenings in a cottage: curtains by touch, rain on the glass and grey sky in the window, and a tale and a record that
## whoever is in the room comes to hear.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_evenings_test.gd


func play() -> void:
	put("cottage", Vector2i(1, 1))
	put("water_bowl", Vector2i(0, 5))
	put("flat_stone", Vector2i(5, 5))
	sim.state.kin = {"mine": [], "next_uid": 1, "news": [], "came": true}
	Kin.arrive(sim, main.clock.now()).merge({"met": true, "name": "Pocket", "age": "grown", "cared": 20, "shared": 20, "made": {"bowl": {}, "nest": {}}}, true)
	Kin.step(sim, main.clock.now())
	main.home.refresh()
	main.kin.begin()
	main.uses.touch(thing("cottage"), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "through the door", 40.0)
	await wait(0.5)
	await curtains()
	await rain()
	await kept()
	await company()


func pane() -> Vector2:
	var side := ""
	for each: String in main.home._panes:
		if main.home._walls[each].visible:
			side = each
	return on_screen(main.home._walls[side].global_transform * RoomModels.window_at(side, main.home._long(side)))


func curtains() -> void:
	main.light_override = "night"
	await recentre()
	check(not main.home.is_drawn(), "the curtains of a new room are open")
	await tap_at(pane())
	await wait(1.0)
	check(main.home.is_drawn() and sim.state.home.curtains, "a touch on the window draws them")
	check(main.hud.toast_text() == main.content.said.indoors.curtains_dark, "and there is a line the first time")
	check(not main.home._spill.visible, "no moonlight on the floor behind them")
	for side: String in main.home._halves:
		var wide: float = main.home._halves[side][0].scale.x + main.home._halves[side][1].scale.x
		check(wide >= RoomModels.window_of(side, main.home._long(side)).x + 2.0 * Curtains.OVER, "they meet in the middle on the %s wall" % side)
	await picture("drawn")
	await tap_at(pane())
	await wait(1.0)
	check(not main.home.is_drawn() and main.hud.toast_text() == main.content.said.indoors.window_night, "another opens them and looks out")
	check(main.home._spill.visible, "with the light on the floor again")
	check(not main.hud.cloth.open, "and never lays out the looks for the walls")


func rain() -> void:
	main.weather.set_process(false)
	for i in 30:
		main.weather.rain = 0.8
		main.weather.cover = 0.9
		await process_frame
	check(main.home._grey and main.home._wet.values().all(func(n: Node3D) -> bool: return n.visible), "in a shower the sky is grey and the glass is wet")
	check(main.sound.nature._asked.has("rain_roof"), "and it is heard on the roof")
	await picture("rain")
	main.weather.rain = 0.0
	main.weather.cover = 0.0
	await wait(0.2)
	check(not main.home._grey and main.home._wet.values().all(func(n: Node3D) -> bool: return not n.visible), "afterwards it is dry")


func kept() -> void:
	main.home.draw_curtains(true)
	await wait(1.0)
	main.rooms.dress(2)
	await wait(1.0)
	check(main.home.is_drawn() and main.home._halves.back[0].scale.x > 0.8, "new walls leave them as they were")
	main.save()
	var saved: Dictionary = main.save_file.read()
	var n: String = saved.rooms.keys()[0]
	check(saved.rooms[n].curtains == true, "they are saved with the room")
	saved.rooms[n].curtains = "half"
	var other := Sim.new(sim.content, 4)
	other.resume(saved, main.clock.now())
	check(not saved.rooms[n].has("curtains"), "and nonsense there means open")


## Only with the animals that come indoors (play/housemates.gd).
func company() -> void:
	var said: Dictionary = main.content.said.indoors
	for key: String in ["tale", "tale_two", "record", "record_two", "tale_asleep", "record_asleep"]:
		check(said[key].all(func(l: String) -> bool: return "{name}" in l and ("{other}" in l) == key.ends_with("_two")), "whoever listened is named in %s" % key)
	put("bookcase", Vector2i(32, 0))
	put("gramophone", Vector2i(29, 2))
	await wait(0.5)
	if main.get("housemates") == null:
		check(Evenings.gather(main).is_empty(), "nobody comes in yet, so nobody is called over")
		return
	Tides.of(sim).letters = 3
	await until(func() -> bool: return not main.housemates.inside().is_empty(), "somebody is in", 90.0)
	await wait(20.0)
	var one: Critters.One = main.housemates._one_of(int(main.housemates.inside()[0].uid))
	for asleep: bool in [true, false]:
		if not asleep:  # Up again, as after a nap.
			main.light_override = "dusk"
			main.housemates._get_up(one)
			one.asleep = false
			await until(func() -> bool: return main.housemates.inside().any(func(c: Dictionary) -> bool: return c.free), "it is up again", 30.0)
		one.own.done = false
		var was: bool = one.asleep
		await read()
		await wait(4.0)
		var gap: float = one.node.position.distance_to(main.person.position)
		check(was or gap < 2.2, "whoever is awake comes over to hear it (%.1f)" % gap)
		await picture("tale_%s" % was)
		while main.hud.is_open():
			await tap_at(Vector2(195, 760))
			await wait(0.4)
		check("Pocket" in main.hud.toast_text(), "there is a line about it: %s" % main.hud.toast_text())
		check(one.own.done, "it counts as time together")
		await wait(8.0)
	main.furniture.sets.play._next_record(thing("gramophone"))
	await wait(10.0)
	check("Pocket" in main.hud.toast_text(), "and about a record: %s" % main.hud.toast_text())


func read() -> void:
	main.furniture.sets.indoors.touch(thing("bookcase"), Vector2.ZERO)
	await until(func() -> bool: return main.hud.is_open(), "a tale is read", 20.0)
