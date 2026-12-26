extends "res://tests/together_test.gd"
## Presents of several things, by touching the screens: Ben wraps some for Ann, who takes what she likes and leaves the rest,
## and Ann wraps some for Cat, whose parcel waits in Cat's own garden.
##   godot --headless --path game -s res://tests/gifts_play_test.gd
## Takes the same extras as together_test.gd.


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([come, one_wraps, some_taken, host_gives, waits_at_home, line_drops])
	finish("Gifts play test")


func come() -> void:
	await gather(["ben", "cat"])
	for p: Phone in phones.values():
		Kitchen.ensure(p.sim)
		MakeSpace.ensure(p.sim)
	var bag: Dictionary = phones.ben.sim.state.bag
	bag.gifts = {"ginger": 4}
	bag.seeds = {"taro": 3, "banksia": 2, "pigface": 1}
	bag.materials = {"driftwood": 57, "stone": 12, "fibre": 9, "glass": 6}
	bag.keepsakes = ["k_glass_float", "s_teapot"]
	bag.potted = [{"id": "taro", "stage": 2, "cared_this_stage": false, "stage_ready_utc": 100.0, "gift_ready_utc": null, "from_place": "long_sand", "planted_utc": 0.0}]
	bag.stored_items = [{"id": "rug", "from_place": "long_sand", "skin": "pigface"}, {"id": "bench", "from_place": "long_sand", "skin": null}, {"id": "lantern", "from_place": "long_sand", "skin": null}, {"id": "deep_bell", "from_place": "long_sand", "skin": null},
		{"id": "clay_vase", "from_place": "long_sand", "skin": null, "look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": "white"})}]


func page(who: String) -> GiftPage:
	return phones[who].main.together.giving.page


func offered(who: String) -> bool:
	return phones[who].main.together.answers.words() == Friends.say("give_back")


func parcels(who: String) -> Array:
	return phones[who].sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)


func wrap_page(who: String) -> void:
	await open_satchel(who)
	var cloth: Cloth = phones[who].main.hud.cloth
	var i := cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == "wrap")
	check(i >= 0, "%s can wrap something" % who)
	cloth.show_page(i) if cloth.has_method("show_page") else null
	await picture(who, "satchel")
	await tap_at(who, cloth.middle_of_page(i))
	await wait(0.5)


func tile(who: String, kind: String, id: String) -> GiftPage.Tile:
	for t: GiftPage.Tile in page(who)._tiles:
		if t.line.kind == kind and t.line.id == id:
			return t
	return null


func tap_tile_of(who: String, kind: String, id: String) -> void:
	var t := tile(who, kind, id)
	check(t != null, "%s sees the %s" % [who, id])
	if t == null:
		return
	var above := t.get_parent()
	while not above is ScrollContainer:
		above = above.get_parent()
	(above as ScrollContainer).ensure_control_visible(t)
	await process_frame
	await process_frame
	await tap_at(who, t.get_global_rect().get_center())
	await wait(0.2)


func one_wraps() -> void:
	var ben: Sim = phones.ben.sim
	await wrap_page("ben")
	check(page("ben").is_up(), "the page is up")
	check(page("ben")._main.disabled, "nothing is in it yet")
	await fits("ben", "wrapping")
	var bag: PulledRows = page("ben")._bag  # It comes up as the satchel does, and goes down again.
	var low := bag.slide.size.y
	check(is_equal_approx(low, bag._row * 2.0), "two rows at first: %s" % low)
	if Paper.text < 1.2:  # Larger words leave no room for a third row.
		await tap_at("ben", bag.puller_box().get_center())
		await wait(0.8)
		check(bag.slide.size.y > low + 1.0 and fposmod(bag.slide.size.y, bag._row) < 1.0, "and more when it is pulled up: %s" % bag.slide.size.y)
		await tap_at("ben", bag.puller_box().get_center())
		await wait(0.8)
		check(is_equal_approx(bag.slide.size.y, low), "and as before: %s" % bag.slide.size.y)
	await tap_tile_of("ben", "stored", "deep_bell")
	check(page("ben")._amount.text == Friends.say("stays_once"), "the bell says why it stays: " + page("ben")._amount.text)
	await picture("ben", "stays")
	await tap_tile_of("ben", "material", "driftwood")
	check(page("ben")._amount.text == "Give 1 of 57", page("ben")._amount.text)
	for i in 4:
		await press("ben", "+")
	await press("ben", "−")
	check(page("ben")._amount.text == "Give 4 of 57", "a little more, and one less: " + page("ben")._amount.text)
	await tap_at("ben", page("ben")._kinds.middle_of("material"))
	await wait(0.3)
	check(not tile("ben", "gift", "ginger").visible and tile("ben", "material", "driftwood").chosen == 4, "one kind at a time, and what was chosen stays so")
	await picture("ben", "one_kind")
	await fits("ben", "one kind")
	await tap_tile_of("ben", "material", "glass")
	await press("ben", "All")
	page("ben")._kinds.choose(Shelves.ALL)
	page("ben")._show_kind()
	for each: Array in [["gift", "ginger"], ["keepsake", "k_glass_float"], ["potted", "taro"], ["stored", "clay_vase"], ["stored", "bench"]]:
		await tap_tile_of("ben", each[0], each[1])
	await tap_tile_of("ben", "stored", "bench")  # Second thoughts.
	await fits("ben", "chosen")
	await picture("ben", "wrapping")
	await press("ben", "Give")
	await until(func() -> bool: return parcels("ann").size() == 1, "one parcel stands in Ann's garden")
	await until(func() -> bool: return phones.ben.main.together._giving.is_empty(), "and Ben knows")
	check(int(ben.state.bag.materials.driftwood) == 53 and int(ben.state.bag.materials.glass) == 0 and ben.stored_count("clay_vase") == 0 and ben.stored_count("bench") == 1 and int(ben.state.bag.gifts.ginger) == 3 and MakeSpace.potted(ben, "taro") == 0, "he has what he kept")
	check(Presents.lines(parcels("ann")[0].gift).size() == 6, "six things are in it")


func some_taken() -> void:
	var ann: Sim = phones.ann.sim
	var wood := int(ann.state.bag.materials.driftwood)
	var glass := int(ann.state.bag.materials.get("glass", 0))
	var parcel: Dictionary = parcels("ann")[0]
	await wait(1.0)
	await tap_thing("ann", int(parcel.uid))
	await until(func() -> bool: return page("ann").is_up(), "Ann sees what is in it")
	await picture("ann", "opened")
	await fits("ann", "a parcel")
	check(button("ann", "Take all") != null, "everything is ticked")
	await tap_tile_of("ann", "potted", "taro")
	await tap_tile_of("ann", "material", "driftwood")
	check(button("ann", "Take these 4") != null, "the button says how many")
	await picture("ann", "unticked")
	await press("ann", "Take nothing")
	check(parcels("ann").size() == 1 and int(ann.state.bag.materials.get("glass", 0)) == glass and phones.ann.main.hud.toast_text() == Friends.say("parcel_none"), "she can leave it all")
	await wait(1.0)
	await tap_thing("ann", int(parcel.uid))
	await until(func() -> bool: return page("ann").is_up(), "and look again")
	await wait(0.4)
	await tap_tile_of("ann", "potted", "taro")
	await tap_tile_of("ann", "material", "driftwood")
	await press("ann", "Take these 4")
	check(int(ann.state.bag.materials.glass) == glass + 6 and ann.stored_count("clay_vase") >= 1 and "k_glass_float" in ann.state.bag.keepsakes, "she has what she took")
	check(int(ann.state.bag.materials.driftwood) == wood and Presents.lines(parcels("ann")[0].gift).size() == 2, "and the rest is in the parcel")
	await until(func() -> bool: return offered("ann"), "she can give Ben something back")
	check(phones.ann.main.hud.toast_text() == Friends.say("parcel_some") and not phones.ann.main.hud.is_open(), "with nothing in the way")
	await wait(0.4)
	await picture("ann", "give_back")
	phones.ann.main.together.answers._pill.do.call()
	phones.ann.main.together.answers._pill = {}
	await until(func() -> bool: return page("ann").is_up() and page("ann")._to == "ben", "which wraps for him at once")
	await wait(0.4)
	await press("ann", "Not now")
	await wait(0.4)
	await picture("ann", "the_rest")
	await wait(1.0)
	await tap_thing("ann", int(parcel.uid))
	await until(func() -> bool: return button("ann", "Take all") != null, "which opens again")
	await press("ann", "Take all")
	check(not offered("ann"), "she isn't asked twice about one parcel")
	check(parcels("ann").is_empty() and int(ann.state.bag.materials.driftwood) == wood + 4 and MakeSpace.potted(ann, "taro") >= 1, "until nothing is left in it")


func host_gives() -> void:
	var ann: Sim = phones.ann.sim
	var cat: Sim = phones.cat.sim
	ann.state.bag.stored_items.append({"id": "lantern", "from_place": "long_sand", "skin": null})
	var had := ann.stored_count("lantern")
	var cats := cat.stored_count("lantern")
	var before := parcels("cat").size()
	await wrap_page("ann")
	await picture("ann", "who_for")
	await press("ann", phones.ann.main.together.called("cat"))
	await tap_tile_of("ann", "stored", "lantern")
	await tap_tile_of("ann", "material", "glass")
	await press("ann", "Give")
	await until(func() -> bool: return page("cat").is_up(), "Cat's window opens by itself")
	await wait(0.4)
	check(parcels("cat").size() == before + 1 and parcels("ben").is_empty(), "the parcel is safe in Cat's own garden, and only there")
	check(not away("cat").sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == "parcel"), "and not in Ann's")
	await picture("cat", "given")
	await tap_tile_of("cat", "material", "glass")
	await press("cat", "Take it")
	check(cat.stored_count("lantern") == cats + 1 and ann.stored_count("lantern") == had - 1, "the lantern has changed hands")
	check(offered("cat") and Presents.lines(parcels("cat")[-1].gift) == [{"kind": "material", "id": "glass"}], "and the rest is at home")


func waits_at_home() -> void:
	phones.cat.main.together.go_home()
	await until(func() -> bool: return phones.cat.main.mode == phones.cat.main.Mode.HOME, "Cat walks home")
	var glass := int(phones.cat.sim.state.bag.materials.get("glass", 0))
	await wait(1.0)
	check(phones.cat.main.home.things.has(int(parcels("cat")[-1].uid)), "the parcel stands in her garden")
	await calm("cat")
	await tap_thing("cat", int(parcels("cat")[-1].uid))
	await until(func() -> bool: return button("cat", "Take it") != null, "she opens it there")
	await press("cat", "Take it")
	check(int(phones.cat.sim.state.bag.materials.glass) == glass + 1 and parcels("cat").is_empty(), "and has the glass")


## The line goes while a present is on its way, and nothing is lost or there twice.
func line_drops() -> void:
	var ben: Sim = phones.ben.sim
	var wood := int(ben.state.bag.materials.driftwood)
	var there := parcels("ann").size()
	wire.cut["ben"] = true
	phones.ben.main.together.giving.give_to(phones.ben.main.together.party.host, {"kind": "bundle", "id": "bundle", "holds": [{"kind": "material", "id": "driftwood", "many": 20}, {"kind": "stored", "id": "bench"}]})
	check(int(ben.state.bag.materials.driftwood) == wood - 20 and ben.state.friends.on_way.size() == 2, "it is on its way, and saved as that")
	await wait(8.0)
	wire.cut.erase("ben")
	await until(func() -> bool: return phones.ben.main.together._giving.is_empty(), "it is settled", 60.0)
	var gone := wood - int(ben.state.bag.materials.driftwood)
	check(gone == 20 * (parcels("ann").size() - there) and ben.stored_count("bench") == 1 - (parcels("ann").size() - there), "%d wood went, and %d parcels came" % [gone, parcels("ann").size() - there])
	# Ben goes out of reach with a present from Ann on its way. She hears both that he has gone and that she has it back.
	var ann: Node = phones.ann.main
	await until(func() -> bool: return ann.together.party.people.has("ben") and not ann.together.party.has_slipped("ben"), "Ben is there again", 40.0)
	var wood_of_ann := int(ann.sim.state.bag.materials.driftwood)
	wire.cut["ben"] = true
	ann.together.giving.give_to("ben", {"kind": "bundle", "id": "bundle", "holds": [{"kind": "material", "id": "driftwood", "many": 1}]})
	check(int(ann.sim.state.bag.materials.driftwood) == wood_of_ann - 1, "a piece of wood is on its way")
	ann.together.party.lost("ben")
	check(int(ann.sim.state.bag.materials.driftwood) == wood_of_ann, "and back again")
	check(Friends.say("gift_back") in ann.nipper._queue, "which she hears once there is a moment")
	wire.cut.erase("ben")
