extends "res://tests/faults_arranging_test.gd"
## The Build button and its tray, by touch.


## Only what is in this file. The rest has a test of its own.
func _init() -> void:
	if OS.get_environment("ONLY") == "":
		OS.set_environment("ONLY", ",".join(["a_new_home_has_no_button_yet", "ground_is_drawn_and_taken_away", "two_fingers_are_for_the_view", "the_phone_is_put_away_while_drawing",
			"what_stands_in_the_garden_is_left_alone", "drawn_ground_is_not_picked_up_by_hand", "large_words_fit"]))


func begun(items := [], plants := []) -> Dictionary:
	var s := garden(items + [["lantern", 0, 0], ["lantern", 1, 0], ["bench", 2, 0], ["lantern", 4, 0], ["lantern", 0, 1], ["lantern", 5, 0]], plants)
	return s


func open_tray() -> void:
	await until(func() -> bool: return main.build.is_shown() and main.build._here > 0.9, "the button is there", 6.0)
	await tap_at(main.build.middle())
	await until(func() -> bool: return main.build.on and main.build._out >= 1.0, "a touch on it opens the tray", 4.0)
	await wait(1.0)


func choose(what: String) -> void:
	var i: int = Groundwork.choices(sim).find(what)
	await tap_at(main.build._remove_box().get_center() if what == Groundwork.REMOVE else main.build._chip_box(i).get_center())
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
