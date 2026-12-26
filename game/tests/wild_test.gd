extends "res://tests/pastime_kit.gd"
## A say over what grows ashore by itself, by the rules and by touch: dig up a wild plant, clear one, have it back, let it
## grow again. With a folder it keeps pictures:
##   godot --path game --fixed-fps 30 -s res://tests/wild_test.gd -- FOLDER [touch]

const FLOWER := "patch_flower"
const GRASS := "patch_grass"


func play() -> void:
	light("day")
	if wants("rules"):
		by_the_rules()
	if wants("touch"):
		await by_touch()


func by_the_rules() -> void:
	var now: float = main.clock.now()
	var before: String = JSON.stringify([sim.state.bag, sim.state.wild])
	sim.mark_seen("made")
	for place: String in Patches.AT:
		sim.state.places.get_or_add(place, {"refills_utc": now + 9e6, "spots": [], "visits": 1})
		for id: String in Patches.AT[place]:
			var kind: String = Patches.AT[place][id]
			if not sim.content.plants.has(kind) and kind != Wild.GRASS:
				check(Wild.clear(sim, place, id, now).is_empty() and Wild.dig_up(sim, place, id, now).is_empty(), "%s at %s stays" % [kind, place])
				continue
			for how: Callable in [Wild.dig_up, Wild.clear]:
				var step: Dictionary = how.call(sim, place, id, now)
				if step.is_empty():
					check(kind == Wild.GRASS and how == Callable(Wild.dig_up), "%s at %s can be dug up and cleared" % [kind, place])
					continue
				check(not Patches.of(sim, place).has(id) and Patches.take(sim, place, id, now).is_empty(), "%s at %s is gone" % [kind, place])
				check(Names.known(sim, kind) and not place in Patches.places_of(sim, kind), "it keeps its name, and nobody is sent there for it")
				check(Wild.undo(sim, step) and Patches.is_ready(sim, place, id, now), "Undo brings it back as it was")
	check(JSON.stringify([sim.state.bag.potted, sim.state.wild]) == JSON.stringify([JSON.parse_string(before)[0].potted, JSON.parse_string(before)[1]]), "with nothing left over")

	# Picked, dug up, put back: it bears again when it would have.
	Patches.take(sim, "long_sand", FLOWER, now)
	var due := Patches.back_at(sim, "long_sand", FLOWER)
	Wild.dig_up(sim, "long_sand", FLOWER, now)
	check(sim.state.bag.potted[-1].from_place == "long_sand" and sim.is_grown(sim.state.bag.potted[-1]), "it is a grown plant that knows where it is from")
	check(Wild.put_back(sim, "long_sand", FLOWER, now) and absf(Patches.back_at(sim, "long_sand", FLOWER) - due) < 1.0, "put back, it is as far on as it was")

	# Let grow again it takes as long as at home, also when the clock is moved.
	Wild.clear(sim, "long_sand", FLOWER, now)
	check(not Wild.can_put_back(sim, "long_sand", FLOWER) and Wild.let_grow(sim, "long_sand", FLOWER, now), "with none in the satchel it can be let grow")
	var takes: float = sim.content.plants.pigface.grow_hours * 3600.0
	check(Wild.stage(sim, "long_sand", FLOWER, now) == 0 and Wild.stage(sim, "long_sand", FLOWER, now + takes * 0.6) == 1, "it comes up bit by bit")
	check(Wild.dig_up(sim, "long_sand", FLOWER, now).is_empty(), "and no plant is had from it before that")
	Patches.shift(sim, -50.0)
	check(Wild.look_after(sim, now + takes - 60.0).is_empty() and Wild.look_after(sim, now + takes) == ["long_sand"], "it is there when it should be")
	check(Patches.is_ready(sim, "long_sand", FLOWER, now + takes), "and can be picked")

	# Every bit of grass on the island gone: whoever needs some is still told where there is any.
	for place: String in Patches.AT:
		for id: String in Patches.AT[place]:
			Wild.clear(sim, place, id, now)
	sim.state.bag.materials.fibre = 0
	for place: String in sim.content.landings():
		sim.state.crab.place = place
		var where := sim.where_is("fibre", now)
		check(where.how != "later" or not where.when.contains("inf") and where.place != "", "grass can be had, asked at %s: %s" % [place, where])
	sim.state.wild = {}
	sim.state.bag.potted.clear()
	for place: Dictionary in sim.state.places.values():
		place.erase("picked")


# --- By touch -------------------------------------------------------------------------------------------------------


func press(kind: String) -> void:
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == kind and t.at != Vector2.INF) and main.wild._out >= 1.0, "%s lies beside it" % kind, 10.0)
	await wait(0.4)
	for token: Dictionary in main.wild.tokens:
		if token.kind == kind:
			await tap_at(token.at)
			return


func beside(area: Shore, id: String) -> Vector2:
	var tile := area.spot(id)
	for off: Vector2i in [Vector2i(1, 2), Vector2i(0, 2), Vector2i(-1, 2), Vector2i(2, 1), Vector2i(-2, 1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 1)]:
		if main.shore.can_walk(tile + off):
			main.walker.enter(tile + off, main.shore.at, main.shore.can_walk)
			main.view.recentre()
			await wait(1.6)
			var at := on_screen(main.wild._middle(area, id))
			if Rect2(40, 200, 310, 480).has_point(at) and main.screen_gap(main.nipper.head(), at) > 40.0:
				return at
	check(false, "%s can be seen" % id)
	return Vector2.ZERO


func by_touch() -> void:
	sim.mark_seen("made")
	await stand_on("long_sand")
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	for spot: Dictionary in sim.state.places.long_sand.spots:
		spot.taken = true
	sim.state.places.long_sand.refills_utc = main.clock.now() + 9000.0
	main.ashore._lay_out(main.shore)
	var tile: Vector2i = main.shore.spot(FLOWER)
	var at := await beside(main.shore, FLOWER)
	check(main.wild.tokens.is_empty() and not main.shore.can_walk(tile), "nothing lies beside it before it is touched")
	await picture("1_wild")
	main.hud.hush()
	var held := int(sim.state.bag.gifts.get("pigface", 0))
	await tap_at(at)
	await wait(2.0)
	check(int(sim.state.bag.gifts.get("pigface", 0)) == held, "a touch alone picks nothing")
	await picture("2_asks")
	await press("pick")
	await until(func() -> bool: return int(sim.state.bag.gifts.get("pigface", 0)) > held, "Pick picks from it", 8.0)
	await wait(1.2)
	await picture("2_picked")
	var had: int = sim.state.bag.potted.size()
	await press("dig")
	await until(func() -> bool: return sim.state.bag.potted.size() == had + 1, "Dig up puts it in the satchel")
	await wait(1.2)
	check(not main.shore.patches.has(FLOWER) and main.shore.can_walk(tile), "the ground is bare, and can be walked on")
	await picture("3_dug_up")
	await press("back")
	await until(func() -> bool: return sim.state.bag.potted.size() == had and main.shore.patches.has(FLOWER), "Undo sets it back")
	await press("clear")
	await until(func() -> bool: return Wild.is_gone(sim, "long_sand", FLOWER), "Clear takes it away")
	await until(func() -> bool: return main.wild.tokens.is_empty(), "Undo goes by itself", 15.0)

	# Later: the bare ground offers to have it back.
	at = await beside(main.shore, FLOWER)
	main.hud.hush()
	await tap_at(at)
	await until(func() -> bool: return main.wild.tokens.any(func(t: Dictionary) -> bool: return t.kind == "grow"), "touched, bare ground offers to let it grow", 10.0)
	await wait(1.0)
	await picture("4_bare")
	await press("grow")
	await until(func() -> bool: return Wild.is_young(sim, "long_sand", FLOWER) and not main.shore.can_walk(tile), "and it comes up again")
	await wait(1.0)
	await picture("5_coming_up")
	sim.state.wild.long_sand[FLOWER].grows_utc = main.clock.now() + 0.5
	await until(func() -> bool: return main.shore.patches.has(FLOWER) and main.shore.patches[FLOWER].gift.visible, "until it is as it was", 10.0)
	await through_file()
	main.ashore.leave_now()
	main.set_mode(main.Mode.HOME)
	await wait(0.5)

	await stand_on("grass_shoulder")
	for there: Critters in main.wildlife.ashore.values():
		there.clear()
	at = await beside(main.shore, GRASS)
	main.hud.hush()
	await tap_at(at)
	await until(func() -> bool: return main.wild.tokens.size() == 1 and main.wild.tokens[0].kind == "clear", "long grass can only be cleared", 10.0)
	await wait(1.0)
	await picture("6_grass")
	await press("clear")
	await until(func() -> bool: return Wild.is_gone(sim, "grass_shoulder", GRASS), "and is")
	await wait(1.0)
	await picture("7_grass_gone")
