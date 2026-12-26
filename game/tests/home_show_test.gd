extends "res://tests/home_base.gd"
## Uses everything in the show set by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_show_test.gd


func look_of(id: String, key: String) -> Variant:
	return HomeSet.own(thing(id), key)


func clear() -> void:
	main.hud.hush()
	sim.state.home.items = []
	main.home.refresh()
	await wait(0.5)


func said(some: String, what: String) -> void:
	await until(func() -> bool: return some in main.hud.toast_text(), "%s (it says: %s)" % [what, main.hud.toast_text()])


func play() -> void:
	await signs()
	await clock_and_cabinet()
	await pictures_()
	await picture_line()
	await water_and_notes()
	kept_small()
	await in_front_of_the_cabinet()


func signs() -> void:
	sim.state.crab.name = "Barnaby"
	put("name_sign", Vector2i(1, 2))
	put("welcome_sign", Vector2i(3, 2))
	put("flag", Vector2i(3, 4))
	put("crab_statue", Vector2i(1, 4))
	await tap_thing("name_sign", Vector3(0, 1.04, 0))
	await said("Barnaby", "the sign is read")
	check(main.travel._felt > 0.0, "and the giant crab looks round")
	await wait(1.5)
	await picture("sign")
	for name: String in ["Þórr", "O'Shea-7", "WWWWWWWWWWWW", ""]:
		sim.state.crab.name = name
		main.home.refresh()
		check(CarvedLetters.can_write(name) == (name in ["O'Shea-7", "WWWWWWWWWWWW"]), "it knows whether it can write %s" % name)
		var board: MeshInstance3D = main.home.things[int(thing("name_sign").uid)].get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)[1]
		check(board.mesh.get_aabb().size.x < 1.0 and board.mesh.get_aabb().size.y < 0.36, "%s fits on the board: %s" % [name, board.mesh.get_aabb().size])
	sim.state.crab.name = "Barnaby"
	main.home.refresh()
	await tap_thing("welcome_sign", Vector3(0.12, 0.98, 0))
	await until(func() -> bool: return look_of("welcome_sign", "picture") == "crab", "the sign shows the next picture")
	await tap_thing("flag", Vector3(-0.37, 1.2, 0))
	await until(func() -> bool: return look_of("flag", "picture") == "sun", "the flag has the next picture")
	sim.crabs.data.book = {}
	await wait(1.0)
	await tap_thing("crab_statue", Vector3(0, 0.6, 0))
	await said("Nipper", "with nobody met yet it is Nipper")
	sim.crabs.data.book = {"frost": {}, "button": {}}
	await wait(1.0)
	await tap_thing("crab_statue", Vector3(0, 0.6, 0))
	await until(func() -> bool: return look_of("crab_statue", "kind") == "frost", "then somebody they have met")
	await tap_thing("crab_statue", Vector3(0, 0.6, 0))
	await until(func() -> bool: return look_of("crab_statue", "kind") == "button", "and the next, round to the first again")
	sim.put_away(thing("flag"))
	check(sim.state.bag.stored_items[-1].look.picture == "sun", "the flag keeps its picture in the satchel")
	await clear()


func clock_and_cabinet() -> void:
	put("harbour_clock", Vector2i(1, 2))
	put("cabinet", Vector2i(3, 2))
	await tap_thing("harbour_clock", Vector3(0, 1.66, 0))
	await until(func() -> bool: return main.hud.toast_text().ends_with(main.furniture.sets.show.in_words(main.clock.local_hour())), "it tells the time")
	var show: HomeSet = main.furniture.sets.show
	for each: Array in [[0.0, "Twelve o'clock."], [16.0 + 40.0 / 60.0, "Twenty to five."], [9.52, "Just after half past nine."], [23.99, "Nearly twelve o'clock."], [12.75, "Quarter to one."], [10.05, "Nearly five past ten."]]:
		check(show.in_words(each[0]) == each[1], "%.2f is %s: %s" % [each[0], each[1], show.in_words(each[0])])
	var hand: Node3D = main.home.part_of(int(thing("harbour_clock").uid), "hour")
	var ought := -fposmod(main.clock.local_hour(), 12.0) / 12.0 * TAU
	check(absf(angle_difference(hand.rotation.z, ought)) < 0.02, "the hour hand is where it should be: %.2f, not %.2f" % [hand.rotation.z, ought])
	var before := hand.rotation.z
	main.clock.skipped += 3600.0
	await wait(2.0)
	hand = main.home.part_of(int(thing("harbour_clock").uid), "hour")
	check(absf(angle_difference(hand.rotation.z, before - TAU / 12.0)) < 0.03, "and an hour later it has moved on")
	var finds := ["s_teapot", "s_hook", "s_steps", "s_old_shell", "s_marks", "s_sock", "s_doorway", "k_spoon", "k_key"]
	sim.state.bag.keepsakes = finds.duplicate()
	await tap_thing("cabinet", Vector3(-0.42, 0.9, 0))
	await tap_on_cloth("keepsake", "s_teapot")
	await until(func() -> bool: return Shelf.shows(thing("cabinet")) == ["s_teapot"], "the teapot stands in the cabinet")
	for id: String in finds.slice(1):
		check(main.uses.lay(thing("cabinet"), "keepsake", id) == (id != "k_key"), "eight fit and no more: %s" % id)
	await wait(1.0)
	await picture("cabinet")
	sim.put_away(thing("cabinet"))
	check(sim.state.bag.keepsakes.size() == 9, "putting it away gives all of them back")
	await clear()


func pictures_() -> void:
	put("picture_frame", Vector2i(2, 2))
	await tap_thing("picture_frame", Vector3(0, 0.76, 0.05))
	await until(func() -> bool: return Paintings.all(sim).size() == 1 and look_of("picture_frame", "shows") == "p1", "a touch keeps the view")
	await wait(1.0)
	await tap_thing("picture_frame", Vector3(0, 0.76, 0.05))
	await until(func() -> bool: return look_of("picture_frame", "shows") == "p2" and Paintings.ids(sim) == ["p2"], "another paints over it")
	var other := Paintings.add(sim, Paintings.sight(main.look), 0.0)
	await wait(1.0)
	await tap_thing("picture_frame", Vector3(0, 0.76, 0.05))
	await until(func() -> bool: return look_of("picture_frame", "shows") == other, "with others about, it shows them in turn")
	await picture("frame")


func picture_line() -> void:
	put("photo_line", Vector2i(1, 4))
	check(main.open_at_home(Vector2i(2, 4)) and not main.open_at_home(Vector2i(1, 4)), "you can walk under the middle of the line")
	await tap_thing("photo_line", Vector3(-1.02, 1.94, 0))
	await tap_on_cloth("painting")
	await until(func() -> bool: return str(look_of("photo_line", "pegs")).contains("painting:"), "a painting is pegged up")
	var had := int(sim.state.bag.gifts.taro)
	await wait(1.0)
	await tap_thing("photo_line", Vector3(-0.61, 1.90, 0))
	await tap_on_cloth("gift", "taro")
	await until(func() -> bool: return look_of("photo_line", "pegs")[1] == "flower:taro", "a flower goes beside it")
	check(int(sim.state.bag.gifts.get("taro", 0)) == had - 1, "out of the satchel")
	await wait(1.0)
	await tap_thing("photo_line", Vector3(-0.20, 1.88, 0))
	await tap_on_cloth("view")
	await until(func() -> bool: return look_of("photo_line", "pegs")[2].begins_with("painting:"), "and what there is to see now")
	await wait(1.0)
	await picture("line")
	await tap_thing("photo_line", Vector3(-0.61, 1.90, 0))
	await touch_button("take")
	await until(func() -> bool: return look_of("photo_line", "pegs")[1] == "" and int(sim.state.bag.gifts.taro) == had, "the flower can be taken down again")
	check(main.furniture.given(thing("photo_line"), "gift", "taro") and look_of("photo_line", "pegs")[1] == "flower:taro", "a flower let go over it is pegged up")
	# Saved and opened again, all of it is there.
	var again := Sim.new(sim.content, 3)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), main.clock.now())
	var line_: Dictionary = again.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "photo_line")[0]
	check(line_.look.pegs == look_of("photo_line", "pegs") and Paintings.ids(again) == Paintings.ids(sim), "the line is saved as it was")
	check(Paintings.colours(Paintings.all(again)[0]) == Paintings.colours(Paintings.all(sim)[0]), "and so are the paintings")
	main.furniture.put_away(thing("photo_line"))
	sim.put_away(thing("photo_line"))
	check(int(sim.state.bag.gifts.taro) == had, "put away, it gives the flower back")
	check(sim.state.bag.stored_items[-1].look.pegs[0].begins_with("painting:"), "and remembers its paintings")
	await clear()


func water_and_notes() -> void:
	put("fish_bowl", Vector2i(1, 1))
	put("rock_pool", Vector2i(3, 1))
	put("shell_mobile", Vector2i(1, 4))
	put("bottle_tree", Vector2i(4, 4))
	await wait(1.5)
	var fish: Node3D = main.home.part_of(int(thing("fish_bowl").uid), "fish")
	var was := fish.rotation.y
	await wait(1.0)
	check(absf(fish.rotation.y - was) > 0.2, "the fish swims round by itself")
	await tap_thing("fish_bowl", Vector3(0, 0.5, 0))
	await until(func() -> bool: return fish.position.y > 0.65, "and comes up to be fed")
	await tap_thing("rock_pool", Vector3(-0.44, 0.2, 0.05))
	var soft: Node3D = main.home.part_of(int(thing("rock_pool").uid), "left")
	await until(func() -> bool: return soft.scale.x < 0.6, "the anemone shuts")
	await until(func() -> bool: return soft.scale.x > 0.95, "and opens again")
	await tap_thing("shell_mobile", Vector3(0.06, 1.1, 0))
	await said("notes", "the mobile rings")
	await wait(1.0)
	await tap_thing("bottle_tree", Vector3(0, 1.25, 0))
	await said("bottle", "so do the bottles")
	check(sim.seen("used:bottle_tree"), "and Nipper knows it has been used")
	await picture("water")


## However many are painted, only so many are kept, and never one that is hanging up is let go.
func kept_small() -> void:
	sim.state.paintings = []
	var hung := Paintings.add(sim, Paintings.sight(main.look), 0.0)
	sim.state.bag.stored_items.append({"id": "photo_line", "from_place": "long_sand", "skin": null, "look": {"pegs": ["", "painting:" + hung]}})
	for i in Paintings.MOST + 6:
		Paintings.add(sim, Paintings.sight(main.look), 0.0)
	check(Paintings.all(sim).size() == Paintings.MOST and hung in Paintings.ids(sim), "the one on the line is still there")
	check(JSON.stringify(sim.state.paintings).length() < 32000, "they are small in the save: %d" % JSON.stringify(sim.state.paintings).length())
	var broken := PaintingModels.mesh({"id": "x", "w": 24, "h": 18, "dabs": "AAAA"}, 0.8, 0.6)
	check(broken.get_surface_count() == 1, "a damaged one can still be drawn")


## The player and a tall shelf in front of a cabinet are left out of the picture from close by, and nothing else is.
func in_front_of_the_cabinet() -> void:
	await clear()
	put("cabinet", Vector2i(2, 2))
	put("keepsake_shelf", Vector2i(2, 4))
	put("log_stool", Vector2i(5, 2))
	main.person.position = main.home.things[int(thing("cabinet").uid)].position + Vector3(0.2, 0, 1.0)
	var seen := func(id: String) -> bool: return main.home.things[int(thing(id).uid)].visible
	main.shelf.open(thing("cabinet"))
	await until(func() -> bool: return main.close.has_view() and main.view.held == 0.0 and main.hud.cloth.out > 0.95, "the cabinet is seen from close by")
	await picture("cabinet_clear")
	check(not main.person.visible, "the player does not stand in front of it")
	check(not seen.call("keepsake_shelf"), "nor does anything tall")
	check(seen.call("cabinet") and seen.call("log_stool"), "what is beside it stays")
	main.home.refresh()
	check(not seen.call("keepsake_shelf"), "also when something is put there")
	main.hud.cloth.open = false
	await until(func() -> bool: return not main.close.has_view() and main.view.held == 0.0, "and back")
	await wait(0.5)
	check(main.person.visible and seen.call("keepsake_shelf"), "and all of them are there again")
