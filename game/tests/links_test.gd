extends "res://tests/pastime_kit.gd"
## What goes on by itself at home once two things suit each other, and what the quieter pastimes and the garden lead to:
## the rules, then the same in the real game.
## godot --headless --path game -s res://tests/links_test.gd

const T0 := 1782000000.0


func play() -> void:
	bees()
	pond()
	beaches()
	clouds()
	old_home()
	await seen()


func fresh() -> Sim:
	var s := Sim.new(main.content, 7)
	s.start_new(T0)
	s.state.home.plants.clear()
	s.state.home.items.clear()
	return s


func grown(s: Sim, id: String, tile: Vector2i) -> Dictionary:
	var plant := {"id": id, "uid": s._uid(), "tile": [tile.x, tile.y], "from_place": "long_sand", "planted_utc": T0, "stage": s.content.rules.growth_stages,
		"stage_ready_utc": null, "gift_ready_utc": T0, "cared_this_stage": false}
	s.state.home.plants.append(plant)
	return plant


func water(s: Sim, at: Vector2i) -> void:
	for t: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		s.state.home.items.append({"id": Groundwork.WATER, "uid": s._uid(), "tile": [at.x + t.x, at.y + t.y], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": T0, "memory": null})


func bees() -> void:
	var s := fresh()
	var one := grown(s, "pigface", Vector2i(1, 2))
	check(Links.bee_pairs(s).is_empty() and Links.wants_a_neighbour(s), "one flower has no bees")
	check(int(s.pick(one, T0).n) == 1, "and gives one")
	var same := grown(s, "pigface", Vector2i(2, 2))
	check(not Links.has_bees(s, same), "two of the same are not enough")
	same.id = "sea_daisy"
	check(Links.bee_pairs(s).size() == 1 and Links.has_bees(s, one) and Links.has_bees(s, same), "two sorts side by side are")
	check(int(s.pick(same, T0).n) == 2 and int(s.state.bag.gifts.sea_daisy) == 2, "and give two")
	same.tile = [4, 2]
	check(not Links.has_bees(s, one), "not from two steps off")
	same.tile = [2, 3]
	same.stage = 1
	check(not Links.has_bees(s, one), "and not before both have grown")
	same.merge({"stage": s.content.rules.growth_stages, "id": "sea_spinach"}, true)
	check(not Links.has_bees(s, one), "greens have nothing for a bee")
	same.id = "finger_lime"
	check(Links.has_bees(s, same), "fruit beside a flower has")
	Links.step(s, T0)
	check(Links.has(s, "bees"), "it is written down")


func pond() -> void:
	var s := fresh()
	water(s, Vector2i(0, 2))
	Links.step(s, T0)
	check(Links.seed_tile(s) == null and Links.of(s).seed_utc == null, "a pond alone brings nothing")
	grown(s, "taro", Vector2i(2, 2))
	Links.step(s, T0)
	check(Links.has(s, "pond") and Links.seed_tile(s) == null, "with taro beside it a bird will come")
	Links.step(s, T0 + Links.SOON + 1.0)
	var tile: Variant = Links.seed_tile(s)
	check(tile != null, "and leaves a seed soon")
	if tile == null:
		return
	var again := Sim.new(main.content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 40.0 * 86400.0)
	Links.step(again, T0 + 40.0 * 86400.0)
	check(Links.seed_tile(again) == tile, "one waits, however long, and it is kept")
	grown(s, "pigface", tile)
	Links.step(s, T0 + 200.0)
	check(Links.seed_tile(s) != null and Links.seed_tile(s) != tile, "something planted on it moves it over")
	var id: String = Links.of(s).seed.id
	var had := int(s.state.bag.seeds.get(id, 0))
	check(Links.take_seed(s, T0 + 200.0) == id and int(s.state.bag.seeds[id]) == had + 1, "it goes into the satchel")
	Links.step(s, T0 + 3600.0)
	check(Links.seed_tile(s) == null, "the next is not at once")
	Links.shift(s, -3600.0)
	Links.step(s, T0 + 200.0 + Links.BETWEEN - 3500.0)
	check(Links.seed_tile(s) != null, "but the day after, also when the clock was put back")


func beaches() -> void:
	var s := fresh()
	check(Wildlife.room(s, "long_sand") == Links.AT_FIRST and Wildlife.room(s, "iceberg") == Wildlife.HOW_MANY.iceberg, "a beach is quiet at first")
	check(not Links.fuller(s, "long_sand", 2), "nothing is said about the first time")
	for id: String in ["pigface", "sea_daisy"]:
		s._event("grown", id, T0)
	check(Wildlife.room(s, "long_sand") == 3 and Wildlife.room(s, "sounding_caves") == 2, "every two plants from there bring one more sort")
	check(Links.fuller(s, "long_sand", 3) and not Links.fuller(s, "long_sand", 3), "and that is noticed once")
	for id: String in s.content.plants:
		s._event("grown", id, T0)
	for place: String in Wildlife.HOW_MANY:
		check(Wildlife.room(s, place) == Wildlife.HOW_MANY[place], "%s is never fuller than it was" % place)


func clouds() -> void:
	var s := fresh()
	check(not Links.cloud(s) and not Links.cloud(s) and Links.cloud(s), "three clouds are enough for rain")
	check(not Links.cloud(s) and Links.rained(s) and not Links.rained(s), "which comes once")


func old_home() -> void:
	for had: Variant in [null, {"found": {"bees": T0}, "seed": null}]:  # From before there was any, and with less of it.
		var state: Dictionary = SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
		if had != null:
			state.links = had
		var s := Sim.new(main.content, 5)
		s.resume(state, float(state.last_seen_utc) + 60.0)
		check(s.state.links.has("shells_utc") and Links.has(s, "bees") == (had != null), "a home from before this opens and has it")


## The first terrace is cleared, so that there is room for all of it.
func seen() -> void:
	sim.state.home.plants.clear()
	sim.state.home.items.clear()
	light("day")
	Weather.want = ""
	var a := grown(sim, "coast_rosemary", Vector2i(2, 1))
	var b := grown(sim, "sea_daisy", Vector2i(3, 1))
	for p: Dictionary in [a, b]:
		p.gift_ready_utc = main.clock.now() - 5.0
	water(sim, Vector2i(0, 2))
	grown(sim, "taro", Vector2i(2, 3))
	main.home.refresh()
	await wait(1.5)
	check(main.links._bees.multimesh.visible_instance_count == LinkPlay.BEES, "bees go between them")
	Links.of(sim).seed_utc = main.clock.now() - 1.0
	await until(func() -> bool: return main.links._seed.visible, "a seed lies by the pond", 10.0)
	check(main.links._bird.visible, "with whoever brought it")
	sim.state.steps_seen.erase("picked")  # Somebody new, who has never picked anything.
	sim.state.visit.number = 1
	main.links._look_round()
	main.travel.untouched = 60.0
	await until(func() -> bool: return main.links._stars.multimesh.visible_instance_count > 0, "what is ripe glints", 12.0)
	check(Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "pick"), "and picking is an idea until it is known")
	sim.mark_seen("picked")
	main.links._look_round()
	check(main.links._ripe.is_empty() and not Guide.ideas(sim, main.clock.now()).any(func(i: Dictionary) -> bool: return i.id == "pick"), "after that flowers are left to be looked at, and nothing asks for them")
	main.walker.enter(Vector2i(4, 4), main.home.tile_middle, main.open_at_home)
	await wait(0.5)
	main.hud.hush()
	await picture("links")
	var id: String = Links.of(sim).seed.id
	var had := int(sim.state.bag.seeds.get(id, 0))
	check(main.links.tap_home(main.view.unproject_position(main.links._seed.global_position + Vector3(0, 0.12, 0))), "it can be touched")
	await until(func() -> bool: return Links.seed_tile(sim) == null, "and is fetched", 20.0)
	check(int(sim.state.bag.seeds.get(id, 0)) == had + 1 and not main.links._seed.visible, "and is in the satchel")
	await until(func() -> bool: return not main.links._bird.visible, "the bird has gone", 15.0)
	await until(func() -> bool: return sim.seen("link:bees"), "Nipper says a word about the bees", 60.0)
	check(Tasks.finished(sim, main.words).any(func(t: Dictionary) -> bool: return t.id == "link_bees"), "and it is on the page of what is done")
	for i in Links.CLOUDS:
		Links.cloud(sim)
	main.weather.kind = "clear"
	main.weather.rain = 0.0
	await until(func() -> bool: return main.weather.is_raining(), "the clouds from the kettle rain at home", 120.0)
	check(not Links.of(sim).rain, "once")
