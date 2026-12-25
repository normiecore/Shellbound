extends "res://tests/home_base.gd"
## Whatever stands in the garden can stand in a house too, by touch: in a cottage with something in front of its door, and in
## a room that was drawn. The few things that can't say why.
## godot --headless --path game --fixed-fps 160 -s res://tests/furnish_house_test.gd


func play() -> void:
	await something_at_the_door()
	await everything_goes_in()
	await what_stays_out_says_why()
	await kept()
	await out_again()
	await under_a_drawn_roof()


func floor_at(tile: Vector2i) -> Vector2:
	return on_screen(main.home.to_global(main.home.tile_middle(tile) + Vector3(0, 0.85, 0)))  # As high as it hangs in the hand.


## Out of the satchel and let go over a tile. Returns what stands there now, or {}.
func carry_in(how: String, id: String, tile: Vector2i) -> Dictionary:
	if how == "stored":
		sim.state.bag.stored_items.append({"id": id, "from_place": "long_sand", "skin": null})
	else:
		sim.state.bag.seeds[id] = 1
	main.hud.hush()
	main.hands.finger = floor_at(tile)
	main.hands.take_out(how, id)
	for i in 30:  # The view moves a little when something is lifted.
		main.hands.finger = floor_at(tile) + Vector2(0, main.hands.ABOVE)
		await process_frame
	main.hands.let_go()
	await process_frame
	var there: Array = (sim.state.home.items + sim.state.home.plants).filter(func(t: Dictionary) -> bool: return t.id == id)
	return there[0] if not there.is_empty() else {}


func away(thing: Dictionary) -> void:
	sim.put_away(thing)
	sim.state.bag.stored_items.clear()
	main.home.refresh()


## A tester's cottage stood with a full garden in front of its door, and she never got in to furnish it.
func something_at_the_door() -> void:
	put("cottage", Vector2i(1, 1))
	var step: Vector2i = main.stories.doorstep(thing("cottage"))
	put("table", step)
	check(not main.open_at_home(step), "a table stands on the doorstep")
	await go_in("with something at the door")
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "and out again", 20.0)
	check(main.open_at_home(main.walker.tile), "beside what stands there")
	sim.put_away(thing("table"))
	main.home.refresh()
	for turn in 4:  # Some of these face the edge of the garden.
		sim.move_thing(thing("cottage"), Vector2i(0, 0) if turn % 2 else Vector2i(1, 3), turn)
		main.home.refresh()
		await go_in("turned %d times" % turn)
		if turn < 3:
			main.rooms.leave()
			await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "and out again", 20.0)


func go_in(how: String) -> void:
	main.uses.touch(thing("cottage"), Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "into the cottage " + how, 40.0)


func everything_goes_in() -> void:
	sim.state.home.items = []
	main.home.refresh()
	await wait(0.5)
	for id: String in main.content.objects:
		if House.is_too_big(id) or Hanging.is_hung(id) or main.content.layer_of(id) in [Content.LAND, Content.SURFACE]:
			continue
		var there := await carry_in("stored", id, Vector2i(31, 2))
		if id in Hanging.OVER:  # The windows in there have their own.
			check(there.is_empty() and main.hud.toast_text() == main.content.said.parlour.own_window, "%s stay out of the cottage, and it says why" % id)
			continue
		check(not there.is_empty() and sim.terrace_of(Sim.tile_of(there)) == "room_cottage", "%s goes into the cottage: %s" % [id, main.hud.toast_text()])
		if not there.is_empty():
			away(there)


func what_stays_out_says_why() -> void:
	var hints: Dictionary = main.words.hints
	for one: Array in [["stored", "hut", hints.indoors_house], ["stored", "boards", hints.indoors_ground], ["stored", "grass_seed", hints.indoors_ground], ["seed", "taro", hints.indoors_pot]]:
		check((await carry_in(one[0], one[1], Vector2i(31, 2))).is_empty(), "%s stays out" % one[1])
		check(main.hud.toast_text() == one[2], "and it is said why: %s" % main.hud.toast_text())
	sim.state.bag.stored_items.clear()


func kept() -> void:
	var uids := []
	for one: Array in [["log_edging", Vector2i(30, 1)], ["flag", Vector2i(32, 1)], ["fire_ring", Vector2i(30, 3)]]:
		uids.append(int((await carry_in("stored", one[0], one[1])).get("uid", -1)))
	await picture("cottage")
	main.save()
	check(int(main.save_file.read().save_version) == 3, "older builds leave a home with edging indoors alone")
	main.swap_home(main.clock.skipped)
	await wait(2.0)
	var room: Dictionary = Rooms.all(sim).values()[0]
	check(uids.all(func(uid: int) -> bool: return room.items.any(func(i: Dictionary) -> bool: return int(i.uid) == uid)), "and all of it is there when the game opens again")
	main.nipper.body.visible = false
	main.ideas_on = false
	await go_in("again")


func out_again() -> void:
	main.rooms.leave()
	await until(func() -> bool: return not main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "out again", 20.0)
	sim.state.home.items = []
	main.home.refresh()


func under_a_drawn_roof() -> void:
	sim.state.bag.materials = {"driftwood": 90, "stone": 90, "fibre": 90}
	for x in range(1, 5):
		for y in range(1, 5):
			check(Groundwork.change(sim, "wall_timber+shingle", Vector2i(x, y), main.clock.now()) == "", "a room is drawn")
	House.settle(sim)
	main.home.refresh()
	main.walker.enter(Vector2i(0, 5), main.home.tile_middle, main.open_at_home)
	await wait(1.0)
	for id: String in main.content.objects:
		if House.is_too_big(id) or Hanging.is_hung(id) or main.content.layer_of(id) in [Content.LAND, Content.SURFACE]:
			continue
		var there := await carry_in("stored", id, Vector2i(2, 2))
		check(not there.is_empty() and sim.cells(id, Sim.tile_of(there), int(there.turn)).all(func(t: Vector2i) -> bool: return not House.at(sim, t).is_empty()), "%s goes into a drawn room: %s" % [id, there.get("tile")])
		if there.is_empty():
			continue
		var top := 0.0
		for part: Node in main.home.things[int(there.uid)].get_children():
			if part is MeshInstance3D and part.mesh:
				var box: AABB = part.transform * part.mesh.get_aabb()
				top = maxf(top, box.end.y)
		check(top < House.TALL + 0.12, "%s stays under the roof: %.2f" % [id, top])
		if id in ["lighthouse", "flag"]:
			await picture(id)
		away(there)
