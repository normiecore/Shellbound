extends "res://tests/play_test.gd"
## Opens a home saved before there were small crabs and plays with them using only taps and drags: meeting one and
## leaving it, meeting it again and bringing it home, the book, petting, feeding, carrying, the nook and a bigger shell.
##   godot --headless --path game -s res://tests/crab_play_test.gd

var rules: Crabs


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	await process_frame
	root.size = Vector2i(390, 844)
	Engine.time_scale = 8.0
	Engine.max_fps = 0
	var path := "user://crab_play_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	file.close()
	await open(path)
	if failures.is_empty():
		var place: String = sim.state.crab.place
		check(rules.mine().is_empty(), "an older home starts with no small crabs")
		await meet(place)
		await at_home()
		await shell_line()
		await into_nook()
		var kept := SaveFile.encode(sim.state)
		main.save()
		main.queue_free()
		await process_frame
		await process_frame
		await open(path)
		check(str(SaveFile.decode(kept).crabs) == str(SaveFile.decode(SaveFile.encode(sim.state)).crabs), "the crabs are the same after closing and opening")
		await at_pool()
	for f in failures:
		printerr("FAILED: " + f)
	print("Crab play test passed" if failures.is_empty() else "Crab play test failed")
	quit(0 if failures.is_empty() else 1)


func open(path: String) -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new(path)
	root.add_child(main)
	sim = main.sim
	rules = sim.crabs
	await until(func() -> bool: return main.mode == main.Mode.HOME, "the home opens")
	await wait(3.0)


## Looks towards something ashore, then taps it.
func tap_shell() -> void:
	for i in 14:
		var at := on_screen(main.crabs.shell.global_position + Vector3(0, 0.15, 0))
		if in_view(at) and not main.view.is_position_behind(main.crabs.shell.global_position):
			break
		await drag(Vector2(120, 380), Vector2(200, 380))
		await wait(1.0)
	await tap_at(on_screen(main.crabs.shell.global_position + Vector3(0, 0.15, 0)))


func meet(place: String) -> void:
	rules.data.waiting[place] = {"kind": "garden", "glaze": 1, "from_utc": main.clock.now(), "met": false, "shell": "shell_ridged"}
	await go_ashore()
	if main.shore == null:
		return
	await wait(3.0)
	check(main.crabs.shell != null, "a shell is waiting on the beach")
	if main.crabs.shell == null:
		return
	await tap_shell()
	await until(func() -> bool: return button("Not now") != null, "the crab comes out", 30.0)
	await press("Not now")
	await wait(2.0)
	check(rules.mine().is_empty() and main.crabs.shell.visible and not main.crabs.busy(), "it goes back in its shell and stays")
	await tap_shell()
	await until(func() -> bool: return button("Bring it home") != null, "it comes out again", 30.0)
	await press("Bring it home")
	await wait(3.0)
	check(rules.mine().size() == 1 and main.crabs.shell == null, "it comes along")
	await go_home()


## Up the river on foot, where another one is waiting. The one on the beach is still there afterwards.
func at_pool() -> void:
	check(sim.state.crab.place == "river_mouth", "the crab is still at the river")
	if sim.state.crab.place != "river_mouth":
		return
	for place: String in ["river_mouth", "green_pool"]:
		rules.data.waiting[place] = {"kind": sim.crabs.kinds.keys().filter(func(id: String) -> bool: return place in sim.crabs.kinds[id].where)[0],
			"glaze": 0, "from_utc": main.clock.now(), "met": false, "shell": "shell_smooth"}
	var had := rules.mine().size()
	await go_ashore()
	if main.shore == null:
		return
	await wait(2.0)
	var on_sand: Node3D = main.crabs.shell
	await walk_to_pool()
	if sim.here() != "green_pool":
		return
	await wait(1.0)
	if rules.mine().size() == had:  # It may have been met already, on the way in.
		check(main.crabs.shell != null and main.crabs.shell != on_sand and main.crabs.waiting_tile().y < 0, "a shell is waiting by the pool")
		if main.crabs.shell == null:
			return
		await bring(func() -> Vector2: return on_screen(main.crabs.shell.global_position))
		await tap_at(on_screen(main.crabs.shell.global_position + Vector3(0, 0.15, 0)))
		await until(func() -> bool: return button("Bring it home") != null, "the crab by the pool comes out", 30.0)
		await press("Bring it home")
		await wait(3.0)
	check(rules.mine().size() == had + 1 and rules.mine()[-1].met_at == "green_pool", "it comes along from the pool")
	check(is_instance_valid(on_sand) and rules.data.waiting.river_mouth.kind != "", "the one on the beach still waits")
	await go_home()


func pal() -> SmallCrabs.Pal:
	return main.crabs.at_home.pals[0]


func show_pal() -> void:
	await bring(func() -> Vector2: return on_screen(pal().middle()))


## Holds a finger on it, carries it to a place and lets go.
func lift_to(place: Callable) -> void:
	await recentre()
	await show_pal()
	touch(on_screen(pal().middle()), true)
	await wait(0.9)
	check(main.hands.busy(), "holding a finger on it lifts it")
	var finger: Vector2 = on_screen(place.call()) + Vector2(0, Hands.ABOVE * 0.8)
	await carry(main.hands.finger, finger)
	await wait(0.5)
	touch(finger, false)
	await wait(0.6)


func at_home() -> void:
	await wait(2.0)
	check(main.crabs.at_home.pals.size() == 1, "it lives in the garden")
	if main.crabs.at_home.pals.is_empty():
		return
	var c: Dictionary = pal().c
	# A pat.
	await recentre()
	await show_pal()
	c.extra_day = ""
	var was := float(c.shared)
	await until(func() -> bool: return main.beckon._here.all(func(each: Dictionary) -> bool: return main.beckon._spot(each).distance_to(on_screen(pal().middle()) - BeckonMarks.MIDDLE) > Beckon.REACH + 6.0), "nobody's bubble is in front of it", 40.0)
	await tap_at(on_screen(pal().middle()))
	await wait(1.0)
	check(float(c.shared) > was, "a pat counts as time together: %s" % c)
	check(main.close.is_on() and main.hud.has_bubble(), "it answers")
	await tap_at(Vector2(200, 780))
	await until(func() -> bool: return not main.close.is_on() and main.view.shot == "home", "one touch beside it goes back")
	await wait(1.5)
	# Lifted and put somewhere else.
	await lift_to(func() -> Vector3: return main.home.global_transform * main.home.tile_middle(main.crabs.at_home.free_near(Vector2i(3, 3), pal())))
	check(not main.hands.busy() and not pal().held, "letting go puts it down")
	check(main.crabs.at_home.pals.size() == 1 and main.open_at_home(pal().tile), "it stands on open ground: %s %s" % [pal().tile, pal().node.position])
	# Something to eat.
	sim.state.bag.gifts["pigface"] = 2
	main.hud.refresh() if main.hud.has_method("refresh") else null
	if await pick_from_cloth("gift", "pigface"):
		await carry(main.hands.finger, on_screen(pal().middle()) + Vector2(0, Hands.ABOVE))
		touch(on_screen(pal().middle()) + Vector2(0, Hands.ABOVE), false)
		await wait(1.0)
		check(int(sim.state.bag.gifts.get("pigface", 0)) == 1, "it eats a flower: %s" % sim.state.bag.gifts)
	# The book.
	if await tap_cloth("book"):
		await until(func() -> bool: return main.crabs.book != null, "the book opens")
		await wait(0.5)
		check(main.hud.is_open(), "the book is a page like the others")
		main.crabs.book.show_kind("garden")
		await wait(0.5)
		main.crabs.close_book()
		await wait(0.5)
		check(main.crabs.book == null and not main.hud.is_open() and main.mode == main.Mode.HOME, "the book closes")


## Opens the satchel and taps one of the things that are not carried.
func tap_cloth(id: String) -> bool:
	var cloth: Cloth = main.hud.cloth
	if not cloth.open:
		await tap_at(main.hud.satchel.get_global_rect().get_center())
	await until(func() -> bool: return cloth.open and cloth.out > 0.95, "the cloth rolls out")
	for i in cloth.pages.size():
		if cloth.pages[i].id == id:
			await tap_at(cloth.middle_of_page(i))
			return true
	for i in cloth.things.size():
		if cloth.things[i].id == id or cloth.things[i].kind == id:
			for n in 12:
				var x := cloth.middle_of(i).x
				if x > 50.0 and x < 340.0:
					break
				var by := clampf(195.0 - x, -250.0, 250.0)
				await drag(Vector2(195 - by * 0.5, cloth.middle_of(i).y), Vector2(195 + by * 0.5, cloth.middle_of(i).y))
				await wait(0.2)
			await tap_at(cloth.middle_of(i))
			return true
	check(false, "%s is on the cloth: %s" % [id, cloth.things.map(func(t: Dictionary) -> String: return "%s %s" % [t.kind, t.id])])
	return false


## A bigger shell is put down, and next time somebody has moved in.
func shell_line() -> void:
	if main.crabs.at_home.pals.is_empty():
		return
	var c: Dictionary = pal().c
	c.shared = 30.0
	sim.state.bag.stored_items.append({"id": "shell_ridged", "from_place": "long_sand", "skin": null})
	var tile: Vector2i = main.free_tile_near(Vector2i(3, 4))
	if not sim.place_stored("shell_ridged", tile, 0, main.clock.now()):
		check(false, "the shell can be put down")
		return
	main.home.refresh()
	await wait(3.0)
	check(c.get("ready_utc") != null and int(c.for_uid) >= 0, "it has chosen the shell: %s" % c)
	c.ready_utc = main.clock.now() - 1.0
	var age: String = c.age
	await until(func() -> bool: return c.age != age and not main.crabs.busy(), "it moves in", 60.0)
	await wait(1.0)
	check(not pal().whole.bare and pal().whole.visible, "it is one crab again")


func into_nook() -> void:
	if main.crabs.at_home.pals.is_empty():
		return
	sim.state.bag.stored_items.append({"id": "crab_nook", "from_place": "", "skin": null})
	var item: Dictionary = sim.place_stored("crab_nook", main.free_tile_near(Vector2i(3, 4)), 0, main.clock.now())
	check(not item.is_empty(), "the nook can be put down")
	if item.is_empty():
		return
	main.home.refresh()
	await wait(1.5)
	await lift_to(func() -> Vector3: return main.home.things[int(item.uid)].global_position)
	check(main.crabs.at_home.pals.is_empty() and rules.mine().size() == 1, "it rests in the nook at %s: %s" % [main.home.things[int(item.uid)].position, main.crabs.at_home.pals.map(func(p: SmallCrabs.Pal) -> String: return "%s %s %s" % [p.c, p.node.position, p.tile])])
