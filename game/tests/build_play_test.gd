extends "res://tests/faults_arranging_test.gd"
## The Build button and its tray, by touch.


## Only what is in this file. The rest has a test of its own.
func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_new_home_has_no_button_yet", "ground_is_drawn_and_taken_away", "two_fingers_are_for_the_view", "the_phone_is_put_away_while_drawing",
			"what_stands_in_the_garden_is_left_alone", "drawn_ground_is_not_picked_up_by_hand", "large_words_fit", "a_room_is_drawn_and_walked_into", "doors_go_where_a_wall_is_touched", "nobody_walks_through_a_wall", "somebody_comes_for_a_patch"]))


func begun(items := [], plants := []) -> Dictionary:
	var s := garden(items + [["lantern", 0, 0], ["lantern", 1, 0], ["bench", 2, 0], ["lantern", 4, 0], ["lantern", 0, 1], ["lantern", 5, 0]], plants)
	return s


func open_tray() -> void:
	await until(func() -> bool: return main.build.is_shown() and main.build._here > 0.9, "the button is there", 6.0)
	await tap_at(main.build.middle())
	await until(func() -> bool: return main.build.on and main.build._out >= 1.0, "a touch on it opens the tray", 4.0)
	await wait(1.0)


func choose(what: String) -> void:
	var i: int = main.build.choices().find(what)
	await tap_at(main.build._remove_box().get_center() if i < 0 else main.build._chip_box(i).get_center())
	check(main.build.what == what, "%s is chosen" % what)


func draw(tiles: Array) -> void:
	var from := ground(tiles[0])
	touch(from, true)
	await process_frame
	for tile: Vector2i in tiles.slice(1):
		var to := ground(tile)
		for i in range(1, 5):
			slide_to(from.lerp(to, i / 4.0), from.lerp(to, (i - 1) / 4.0))
			await process_frame
		from = to


func lift_finger(tile: Vector2i) -> void:
	touch(ground(tile), false)
	await wait(0.5)


func case_a_new_home_has_no_button_yet() -> void:
	await open_home(garden([["bench", 1, 1]]))
	await wait(1.0)
	check(not main.build.is_shown(), "with one bench there is no Build button")


func case_ground_is_drawn_and_taken_away() -> void:
	await open_home(begun())
	await open_tray()
	check(not main.hud.satchel_shown() and main.home._stakes != null, "string shows where the garden can go on")
	await choose("sand")
	var row := [Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3)]
	await draw(row)
	check(main.build.stroke != null and main.build.stroke.cost() == {"stone": 3} and int(sim.state.bag.materials.stone) == 40, "three stones, not paid yet: %s" % [main.build.stroke.cost() if main.build.stroke else {}])
	check(main.build._ghosts.size() == 3, "and it is there to be seen")
	await lift_finger(row[-1])
	check(row.all(func(t: Vector2i) -> bool: return Groundwork.what_is(sim, t) == "sand") and int(sim.state.bag.materials.stone) == 37, "then it is sand, and paid")
	check(main.build._ghosts.is_empty() and main.build.on, "and the next can be drawn")
	await choose(Groundwork.REMOVE)
	await draw(row)
	await lift_finger(row[-1])
	check(int(sim.state.bag.materials.stone) == 40 and Land.map(sim).is_empty(), "Remove hands it all back")
	await tap_at(main.build._done_box().get_center())
	await wait(1.0)
	check(not main.build.on and main.hud.satchel_shown() and main.home._stakes == null, "Done puts the tray away")
	check(absf(main.view.zoom - 1.0) < 0.02, "and the view goes back")


func case_two_fingers_are_for_the_view() -> void:
	await open_home(begun())
	await open_tray()
	var had := JSON.stringify(sim.state.home.items)
	touch(ground(Vector2i(3, 3)), true)
	await process_frame
	touch(ground(Vector2i(4, 4)), true, 1)
	await process_frame
	check(main.build.stroke == null and main.build._ghosts.is_empty() and main.fingers_down() == 2, "a second finger ends the drawing")
	touch(ground(Vector2i(4, 4)), false, 1)
	touch(ground(Vector2i(3, 3)), false)
	await wait(0.4)
	check(JSON.stringify(sim.state.home.items) == had and int(sim.state.bag.materials.driftwood) == 40, "and nothing was drawn")


func case_the_phone_is_put_away_while_drawing() -> void:
	await open_home(begun())
	await open_tray()
	touch(ground(Vector2i(3, 3)), true)
	await process_frame
	await put_away()
	check(main.build.stroke == null and main.build._ghosts.is_empty(), "the stroke is let go of")
	check(int(sim.state.bag.materials.driftwood) == 40, "and nothing is paid")
	await choose("moss")


func case_what_stands_in_the_garden_is_left_alone() -> void:
	await open_home(begun([], [["taro", 3, 3, 2]]))
	await open_tray()
	await choose("boards")
	var walker: Vector2i = main.walker.tile
	await tap_at(ground(Vector2i(2, 0)))
	await wait(0.5)
	check(not main.hands.busy() and main.walker.tile == walker, "a touch on a bench draws under it, and nobody sits down")
	check(Groundwork.what_is(sim, Vector2i(2, 0)) == "boards" and Sim.tile_of(thing("bench")) == Vector2i(2, 0), "the bench stays")
	await choose("stone")
	await tap_at(ground(Vector2i(3, 3)))
	check(Groundwork.what_is(sim, Vector2i(3, 3)) == "grass" and main.hud.toast_text() != "", "nothing is paved over a plant, and it is told: %s" % main.hud.toast_text())


func case_drawn_ground_is_not_picked_up_by_hand() -> void:
	await open_home(begun())
	await open_tray()
	await choose("moss")
	await draw([Vector2i(6, 2), Vector2i(7, 2)])
	await lift_finger(Vector2i(7, 2))
	await tap_at(main.build._done_box().get_center())
	await wait(1.0)
	touch(ground(Vector2i(7, 2)), true)
	await wait(1.0)
	check(not main.hands.busy(), "held, it stays where it is")
	touch(ground(Vector2i(7, 2)), false)
	await wait(0.3)
	await tap_at(ground(Vector2i(7, 2)))
	await until(func() -> bool: return main.walker.tile == Vector2i(7, 2), "and it can be walked on", 8.0)
	await open_tray()
	await choose(Groundwork.REMOVE)
	await draw([Vector2i(7, 2)])
	await lift_finger(Vector2i(7, 2))
	await wait(1.0)
	check(sim.terrace_of(main.walker.tile) != "", "nobody is left hanging in the air")


func case_large_words_fit() -> void:
	await open_home(begun())
	var was := Paper.text
	Paper.text = Paper.SIZES[-1]
	await open_tray()
	check(main.build._remove_box().position.x > 40.0, "both buttons are on the screen")
	check(not main.build._remove_box().intersects(main.build._done_box()), "beside each other")
	Paper.text = was
	await tap_at(main.build._done_box().get_center())


func open_tab(i: int) -> void:
	await tap_at(main.build._tab_box(i).get_center())
	check(main.build.tab == i, "the %s tab opens" % main.build.TABS[i])


func case_a_room_is_drawn_and_walked_into() -> void:
	await open_home(begun())
	await open_tray()
	await open_tab(1)
	await choose("wall_stone")
	var room := [Vector2i(2, 3), Vector2i(3, 3), Vector2i(3, 4), Vector2i(2, 4)]
	await draw(room)
	check(main.build.stroke != null and main.build.stroke.cost() == {"driftwood": 4, "stone": 8}, "walls and a roof, not paid yet: %s" % [main.build.stroke.cost() if main.build.stroke else {}])
	await lift_finger(room[-1])
	check(House.map(sim).size() == 4 and int(sim.state.bag.materials.stone) == 32, "a room of four squares")
	check(not main.home.houses._groups.values()[0].roof.visible, "drawing walls, one looks in from above")
	await open_tab(2)
	check(main.home.houses._groups.values()[0].roof.visible, "and the roof is there to be drawn on")
	await choose("roof_turf")
	var on: Vector3 = main.home.to_global(main.home.tile_middle(room[2]) + Vector3(0, HouseView.STOREY + 0.3, 0))
	await tap_at(main.view.unproject_position(on))
	await wait(0.4)
	check(House.at(sim, room[2]).roof == "turf" and House.at(sim, room[0]).roof == "shingle", "a roof changes where it is touched")
	await tap_at(main.build._done_box().get_center())
	await wait(1.2)
	var seat: Vector2i = main.walker.tile
	check(seat not in room and main.home.houses._groups.values()[0].roof.visible, "the roof is on")
	var wall: Vector3 = main.home.to_global(main.home.tile_middle(room[2]) + Vector3(0, 1.4, 0.5))
	await tap_at(main.view.unproject_position(wall))
	await until(func() -> bool: return main.walker.tile in room, "a touch on the house goes in", 10.0)
	await wait(0.3)
	check(not main.home.houses._groups.values()[0].roof.visible, "and then it is open to look into")
	await open_tray()
	await open_tab(1)
	await choose(House.REMOVE)
	await draw(room)
	await lift_finger(room[-1])
	check(House.map(sim).is_empty() and int(sim.state.bag.materials.stone) == 40 and int(sim.state.bag.materials.driftwood) == 40, "Remove hands it all back")


func case_doors_go_where_a_wall_is_touched() -> void:
	var s := begun()
	await open_home(s)
	for t: Vector2i in [Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3)]:
		Groundwork.change(sim, "wall_timber+tile", t, main.clock.now())
	main.home.refresh()
	var wood := int(sim.state.bag.materials.driftwood)
	await open_tray()
	await open_tab(3)
	await choose("side_open")
	var plan: Dictionary = House.plan(sim).sides
	var front: Array = plan[Rims.line(Vector2i(4, 3), 2)]
	check(front[2] in ["wall", "window"], "no opening at that end yet: %s" % [front])
	await tap_at(main.view.unproject_position(main.home.to_global(main.home.tile_middle(Vector2i(4, 3)) + Vector3(0, 1.2, 0.5))))
	check(House.plan(sim).sides[Rims.line(Vector2i(4, 3), 2)][2] == "open", "now there is")
	check(main.build.stroke == null and int(sim.state.bag.materials.driftwood) == wood, "and it costs nothing")


## A minute at home with a room in the middle of it: the player, Nipper and the small crabs all go round by the door.
func case_nobody_walks_through_a_wall() -> void:
	await open_home(begun())
	for t: Vector2i in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]:
		Groundwork.change(sim, "wall_reed+turf", t, main.clock.now())
	main.home.refresh()
	var was := {}
	for i in 1200:
		if i % 150 == 0:
			var goals := [Vector2i(3, 2), Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(4, 3)]
			main.walker.go([goals[i / 150 % goals.size()]] as Array[Vector2i], false)
		await process_frame
		var now := {"player": main.walker.tile, "nipper": main.nipper._tile}
		for p: SmallCrabs.Pal in main.crabs.at_home.pals:
			if p.hop.is_empty() and not p.held and not p.rides:
				now["crab %d" % int(p.c.uid)] = p.tile
		for who: String in now:
			var d: Vector2i = now[who] - was.get(who, now[who])
			if d != Vector2i.ZERO and absi(d.x) <= 1 and absi(d.y) <= 1:
				check(House.can_cross(sim, was[who], d), "%s goes through a wall from %s to %s" % [who, was[who], now[who]])
		was = now


func case_somebody_comes_for_a_patch() -> void:
	await open_home(begun())
	main.light_override = "day"
	await wait(1.0)
	var row := [Vector2i(1, 4), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4)]
	var animals := func() -> Array: return main.wildlife.at_home.ones.filter(func(o: Critters.One) -> bool: return o.on != "" and not o.flight.get("away", false))
	for what: String in ["sand", "moss"]:
		await open_tray()
		main.build.show_tab(0)
		await choose(what)
		await draw(row)
		await lift_finger(row[-1])
		await tap_at(main.build._done_box().get_center())
		await until(func() -> bool: return animals.call().any(func(o: Critters.One) -> bool: return o.on == what), "somebody comes for the %s" % what, 8.0)
		await wait(1.0)
		for one: Critters.One in animals.call():
			check(one.on != what or one.tile in row, "%s is on the %s, not at %s" % [one.id, what, one.tile])
	await open_tray()
	await choose("water")
	var pond := [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 2), Vector2i(3, 2)]
	await draw(pond)
	await lift_finger(pond[-1])
	await tap_at(main.build._done_box().get_center())
	await until(func() -> bool: return animals.call().any(func(o: Critters.One) -> bool: return o.on == "water"), "somebody comes for the pond", 8.0)
	check(not Groundwork.is_wet(sim, main.walker.tile) and not main.open_at_home(Vector2i(2, 3)), "and nobody stands in it")
	for i in 40:
		await wait(0.5)
		for one: Critters.One in main.wildlife.at_home.ones:
			check(one.spot in Critters.SWIMS or not Groundwork.is_wet(sim, one.tile) or one.flight.get("away", false), "%s keeps its feet dry" % one.id)
	for tile: Vector2i in [Vector2i(0, 5), Vector2i(1, 5), Vector2i(0, 4), Vector2i(2, 5), Vector2i(3, 5)]:  # Round where they are looked for from.
		Groundwork.change(sim, "soil", tile, main.clock.now())
	main.home.refresh()
	await until(func() -> bool: return animals.call().any(func(o: Critters.One) -> bool: return o.on == "soil"), "somebody comes for the soil behind the pond", 8.0)
	for tile: Vector2i in pond:
		Groundwork.change(sim, Groundwork.REMOVE, tile, main.clock.now())
	main.home.refresh()
	await wait(4.0)
	check(main.wildlife.at_home.ones.all(func(o: Critters.One) -> bool: return o.spot not in Critters.SWIMS), "whoever swam has gone with the water")
