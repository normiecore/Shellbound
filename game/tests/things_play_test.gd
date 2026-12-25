extends "res://tests/build_play_test.gd"
## The Things tab of the Build tray, by touch: choosing several, dragging, turning and putting them away, layouts, Undo.


func _init() -> void:
	if OS.get_environment("ONLY").get_slice_count(",") != 1:  # The file this goes on from has asked for its own.
		OS.set_environment("ONLY", ",".join(["several_are_dragged_together", "a_finger_draws_over_several", "they_turn_and_are_put_away", "a_layout_is_kept_and_gone_back_to", "a_layout_is_forgotten", "inside_a_hut", "it_fits_with_large_words", "a_finger_is_taken_away"]))


func picture(called: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], called])


func chip(id: String) -> void:
	var i: int = main.build.choices().find(id)
	check(i >= 0, "%s is offered: %s" % [id, main.build.choices()])
	if i >= 0:
		await tap_at(main.build._chip_box(i).get_center())
		await wait(0.6)


func open_things() -> void:
	await open_tray()
	if not main.rooms.on():
		await tap_at(main.build._tab_box(BuildTray.THINGS).get_center())
	check(main.build.tab == BuildTray.THINGS, "the Things tab is open")
	await wait(0.5)


func pick(item: Dictionary) -> void:
	await tap_at(await spot(int(item.uid)))
	await wait(0.2)


func undo() -> void:
	check(main.build._undo_box().has_area(), "Undo is there")
	await tap_at(main.build._undo_box().get_center())
	await wait(0.6)


## From one thing until it would land on a tile.
func drag_to(item: Dictionary, tile: Vector2i) -> void:
	var at := await spot(int(item.uid))
	touch(at, true)
	await process_frame
	for i in 4:
		slide_to(at + Vector2(0, 4.0 * (i + 1)), at + Vector2(0, 4.0 * i))
		await process_frame
	check(main.hands.busy(), "it is in the hand")
	if main.hands.busy():
		await carry_to(tile)
		await picture("carried_%d" % int(item.uid))
		await let_go()
	await wait(0.5)


func at(id: String) -> Vector2i:
	return Sim.tile_of(thing(id))


func set_out() -> Dictionary:
	return begun([["table", 1, 2], ["pot", 3, 2]], [["taro", 3, 2, 1], ["sea_spinach", 2, 3, 1]])


func case_several_are_dragged_together() -> void:
	await open_home(set_out())
	await open_things()
	await picture("things")
	var walker: Vector2i = main.walker.tile
	await pick(thing("table"))
	check(main.build.things.chosen == [int(thing("table").uid)], "a touch chooses it")
	await pick(sim.state.home.plants[0])
	check(int(thing("pot").uid) in main.build.things.chosen, "a plant in a pot is the pot")
	await pick(sim.state.home.plants[1])
	check(main.build.things.chosen.size() == 3 and main.walker.tile == walker, "three, and nobody goes anywhere")
	await picture("chosen")
	await drag_to(thing("table"), Vector2i(1, 3))
	check(at("table") == Vector2i(1, 3) and at("pot") == Vector2i(3, 3), "all go along: %s, %s" % [at("table"), at("pot")])
	check(Sim.tile_of(sim.state.home.plants[0]) == Vector2i(3, 3) and Sim.tile_of(sim.state.home.plants[1]) == Vector2i(2, 4), "with what grows")
	check(main.build.on and main.build.things.chosen.size() == 3, "and are still chosen")
	await undo()
	check(at("table") == Vector2i(1, 2) and at("pot") == Vector2i(3, 2) and Sim.tile_of(sim.state.home.plants[1]) == Vector2i(2, 3), "Undo puts them all back")
	await pick(thing("table"))
	check(main.build.things.chosen.size() == 2, "another touch lets one go")
	await tap_at(main.build._done_box().get_center())
	await wait(1.0)
	check(main.build.things.chosen.is_empty() and not is_instance_valid(main.build.things._marks), "and closing the tray all of them")


func case_a_finger_draws_over_several() -> void:
	await open_home(set_out())
	await open_things()
	await draw([Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)])
	await lift_finger(Vector2i(3, 2))
	check(main.build.things.chosen.size() == 2, "the table and the pot: %d" % main.build.things.chosen.size())
	await tap_at(ground(Vector2i(4, 4)))
	check(main.build.things.chosen.size() == 2, "a touch on bare ground changes nothing")


func case_they_turn_and_are_put_away() -> void:
	await open_home(set_out())
	await open_things()
	await pick(thing("table"))
	await pick(sim.state.home.plants[0])
	await chip("turn")
	check(absi(at("table").y - at("pot").y) == 2 and at("table").x == at("pot").x, "a quarter turn together: %s, %s" % [at("table"), at("pot")])
	await undo()
	check(at("table") == Vector2i(1, 2) and at("pot") == Vector2i(3, 2), "and back")
	await chip("stow")
	check(sim.stored_count("table") == 1 and sim.stored_count("pot") == 1 and sim.state.bag.potted.size() == 1 and main.build.things.chosen.is_empty(), "all of it into the satchel")
	await undo()
	check(at("table") == Vector2i(1, 2) and sim.plant_at(Vector2i(3, 2)).get("id") == "taro" and sim.state.bag.potted.is_empty(), "and out again")


func case_a_layout_is_kept_and_gone_back_to() -> void:
	await open_home(set_out())
	await open_things()
	await chip("keep")
	check(Layouts.all(sim).size() == 1 and main.build.things.is_lit("layout0") and main.hud.toast_text() != "", "kept, and said so")
	await pick(thing("table"))
	await drag_to(thing("table"), Vector2i(4, 4))
	check(at("table") == Vector2i(4, 4), "the table goes somewhere else")
	await chip("none")
	check(not main.build.things.is_lit("layout0"), "that is another arrangement")
	await chip("keep")
	await picture("layouts")
	await chip("layout0")
	check(at("table") == Vector2i(1, 2) and main.build.things.is_lit("layout0"), "a touch goes back to the first")
	await undo()
	check(at("table") == Vector2i(4, 4), "Undo")
	await chip("layout0")
	await close_and_open(30.0)
	check(Layouts.all(sim).size() == 2 and at("table") == Vector2i(1, 2), "both are still there when the game is opened again")


func case_a_layout_is_forgotten() -> void:
	await open_home(set_out())
	await open_things()
	check(main.build.remover() == "", "nothing to forget yet")
	await chip("keep")
	await tap_at(main.build._remove_box().get_center())
	check(main.build.what == ThingsTab.FORGET, "Remove asks which")
	await chip("layout0")
	check(Layouts.all(sim).is_empty() and main.build.what == "", "and it is gone")
	await undo()
	check(Layouts.all(sim).size() == 1, "Undo brings it back")


func case_inside_a_hut() -> void:
	await open_home(begun([["hut", 1, 2]], []))
	main.rooms.enter(thing("hut"))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME, "they are inside", 10.0)
	await wait(1.5)
	var corner := Content.rect_of("room_hut").position
	for i in 2:
		sim.state.bag.stored_items.append({"id": "lantern", "from_place": "long_sand", "skin": null})
		sim.place_stored("lantern", corner + Vector2i(1 + i, 1), 0, main.clock.now())
	main.home.refresh()
	await open_things()
	check(main.build.tabs() == [BuildTray.THINGS], "the only tab in here")
	await picture("room")
	await chip("keep")
	await chip("all")
	check(main.build.things.chosen.size() == sim.state.home.items.size() and sim.state.home.items.size() == 3, "everything in the room")
	await picture("room_chosen")
	await chip("stow")
	check(sim.state.home.items.is_empty(), "is put away")
	await chip("layout0")
	check(sim.state.home.items.size() == 3, "and is back where it was")
	await tap_at(main.build._done_box().get_center())
	await wait(0.6)
	await main.rooms.leave()
	await wait(1.0)
	await open_tray()
	check(main.build.tab == 0 and main.build.tabs().size() == 5, "outside there is ground to draw")


func case_it_fits_with_large_words() -> void:
	await open_home(set_out())
	var was := Paper.text
	Paper.text = Paper.SIZES[-1]
	await open_things()
	for i in 5:
		check(main.build._bold.get_string_size(BuildTray.TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, main.build._fitting(BuildTray.TABS[i], mini(Paper.pt(16), 20), main.build._tab_box(i).size.x - 8.0)).x <= main.build._tab_box(i).size.x, "%s fits its tab" % BuildTray.TABS[i])
	await chip("keep")
	await picture("large")
	await pick(thing("table"))
	await picture("large_chosen")
	Paper.text = was


func case_a_finger_is_taken_away() -> void:
	await open_home(set_out())
	await open_things()
	await pick(thing("table"))
	await pick(sim.state.home.plants[0])
	var from := await spot(int(thing("table").uid))
	touch(from, true)
	await process_frame
	slide_to(from + Vector2(0, 20), from)
	await process_frame
	check(main.hands.busy(), "in the hand")
	await put_away()
	await wait(0.5)
	check(not main.hands.busy() and at("table") == Vector2i(1, 2) and at("pot") == Vector2i(3, 2), "the phone is put away, and all of it is where it was")
	check(not main.build.undo.can(sim), "with nothing to undo")
