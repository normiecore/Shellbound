extends SceneTree
## Checks what a home gets credit for, without drawing anything. Run with:
## godot --headless --path game -s res://tests/deeds_test.gd

const H := 3600.0
const DAY := 24.0 * H
const START := 1_798_000_000.0
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	for test: String in ["nothing_yet", "firsts", "how_many", "right_now", "dates", "older_home", "short_ways", "patterns", "data_files"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func opening() -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	return sim


func test_nothing_yet() -> void:
	var sim := opening()
	check(Deeds.met(sim, []), "nothing asked for is always so")
	for want: Dictionary in [{"been": "washing_cove"}, {"grown": "pigface"}, {"made": "bench"}, {"made": "lantern"}, {"settled": "gull"}, {"cooked": 1}, {"sewed": 1}, {"found": "k_key"},
			{"secret": 1}, {"wonder": "whale_over"}, {"choice": "c_boat"}, {"tide": "bottle"}, {"letters": 1}, {"talks": "nell"}, {"met": "nell"}, {"crab": "sandy"}, {"crabs": 1},
			{"favour": "x"}, {"told": "x"}, {"milestone": "x"}, {"walks": 1}, {"days": 1}, {"terrace": "terrace_2"}, {"presents": 1}, {"scratches": 1}, {"night": true}, {"worn": "woolly_hat"}]:
		check(not Deeds.met(sim, [want]), "a new home has not done %s" % want)
	check(Deeds.met(sim, [{"placed": "lantern"}, {"terrace": "terrace_1"}, {"visits": 1}]), "but it has what was left behind")


func test_firsts() -> void:
	var sim := opening()
	sim.state.visit.number = 2
	sim._event("place", "washing_cove", START + 5.0)
	sim.state.places.washing_cove = {"visits": 1, "refills_utc": START, "spots": []}
	sim.find_secret("s_sock", START + 6.0)
	sim.choose("c_boat", "move", START + 7.0)
	sim.state.wonders.whale_over = START + 8.0
	sim.talk("nell")
	sim.state.bag.gifts = {"sea_spinach": 2}
	var dish := Kitchen.cook(sim, ["sea_spinach"], START + 9.0)
	check(Deeds.met(sim, [{"been": "washing_cove"}, {"secret": "s_sock"}, {"choice": "c_boat"}, {"choice": "c_boat", "is": "move"}, {"wonder": "whale_over"}, {"met": "nell"}, {"cooked": dish}, {"cooked": 1}]),
			"each first counts, and they all count together")
	check(not Deeds.met(sim, [{"choice": "c_boat", "is": "leave"}]), "the other way was not chosen")
	check(Deeds.met(sim, [{"any": [{"been": "sounding_caves"}, {"been": "washing_cove"}]}]), "one of two will do")
	check(not Deeds.met(sim, [{"any": [{"been": "sounding_caves"}, {"been": "green_pool"}]}]), "but one of them must be so")
	check(Deeds.met(sim, [{"not": [{"been": "green_pool"}]}]) and not Deeds.met(sim, [{"not": [{"been": "washing_cove"}]}]), "and something can be asked not to be")
	sim._event("favour", "nells_kettle", START + 10.0)
	check(Deeds.met(sim, [{"favour": "nells_kettle"}, {"favour": 1}]), "a favour counts once it is written down")
	sim.state.favours = {"told": {"a_story": START + 11.0}}
	check(Deeds.met(sim, [{"told": "a_story"}]), "and so does something that has been told")


func test_how_many() -> void:
	var sim := opening()
	for i in 4:
		sim.state.home.plants.append({"uid": 90 + i, "id": "moonflower", "tile": [i, 0], "planted_utc": START + i, "from_place": "long_sand", "stage": 2, "stage_ready_utc": null, "cared_this_stage": false, "gift_ready_utc": START})
	var want := {"grown": "moonflower", "n": 5}
	check(Deeds.count(sim, want) == 4 and Deeds.need(want) == 5 and not Deeds.holds(sim, want), "four of five moonflowers")
	check(Deeds.count(sim, {"garden": 3}) == 3, "never says more than are needed")
	check(Deeds.count(sim, {"cooked": ["broth", "jam"], "n": 1}) == 0 and Deeds.need({"cooked": ["broth", "jam"], "n": 1}) == 1, "one of a list")
	check(Deeds.need({"been": ["long_sand", "green_pool"]}) == 2, "all of a list unless it says otherwise")
	check(Deeds.need({"cooked": 10}) == 10 and Deeds.need({"cooked": "any", "n": 10}) == 10, "ten of anything, said either way")
	for i in 3:
		sim.talk("ines")
	check(Deeds.count(sim, {"talks": "ines", "n": 5}) == 3, "three talks of five")


func test_right_now() -> void:
	var sim := opening()
	sim.state.bag.materials = {"driftwood": 9, "stone": 9, "fibre": 9}
	sim.make("bench")
	var bench := sim.place_stored("bench", Vector2i(3, 4), 0, START)
	check(not bench.is_empty() and Deeds.met(sim, [{"placed": "bench"}, {"made": "bench"}, {"tag": "seat"}]), "a bench stands on the crab")
	sim.put_away(bench)
	check(not Deeds.holds(sim, {"placed": "bench"}) and Deeds.holds(sim, {"made": "bench"}), "put away, it has still been made")
	var hat := Wardrobe.find(sim, "woolly_hat", START)
	check(not Deeds.holds(sim, {"worn": "woolly_hat"}), "a hat in the basket is not worn")
	Wardrobe.wear(sim, int(hat.uid), START)
	check(Deeds.holds(sim, {"worn": "woolly_hat"}), "a hat on is")
	sim.state.bag.gifts = {"lilly_pilly": 2}
	check(Deeds.count(sim, {"have": "lilly_pilly", "n": 3}) == 2, "two berries of three in the satchel")
	sim.by_night = true
	check(Deeds.holds(sim, {"night": true}) and not Deeds.holds(sim, {"night": false}), "it is night")
	check(Deeds.holds(sim, {"evening": true}), "and that is evening too")
	sim.by_night = false
	sim.by_dusk = true
	check(Deeds.holds(sim, {"evening": true}) and not Deeds.holds(sim, {"night": true}), "dusk is evening, and not night")
	sim.by_dusk = false
	check(not Deeds.holds(sim, {"evening": true}), "by day it is neither")


func test_dates() -> void:
	var sim := opening()
	for i in 3:
		sim._event("made", ["bench", "table", "pot"][i], START + (i + 1) * DAY)
	sim.state.last_seen_utc = START + 9.0 * DAY
	check(Deeds.when(sim, [{"made": "table"}]) == START + 2.0 * DAY, "the day the table was made")
	check(Deeds.when(sim, [{"made": 3}]) == START + 3.0 * DAY, "the day of the third thing")
	check(Deeds.when(sim, [{"made": "bench"}, {"made": "pot"}]) == START + 3.0 * DAY, "both, from the later one")
	check(Deeds.when(sim, [{"any": [{"made": "pot"}, {"made": "table"}]}]) == START + 2.0 * DAY, "either, from the earlier one")
	check(Deeds.when(sim, [{"days": 7}]) == START + 7.0 * DAY and Deeds.holds(sim, {"days": 9}) and not Deeds.holds(sim, {"days": 10}), "days are counted from the first one")
	check(Deeds.when(sim, [{"made": "hut"}]) == 0.0, "no date for what has not happened")


## A home from the first build anybody played, which knew nothing of any of this.
func test_older_home() -> void:
	var sim := Sim.new(content, 5)
	var saved := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	sim.resume(saved, float(saved.last_seen_utc) + 3.0 * DAY)
	check(Deeds.met(sim, [{"grown": "pigface"}, {"made": "tarp_shelter"}, {"made": "lantern"}, {"days": 3}]), "it gets credit for what it did")
	check(Deeds.when(sim, [{"grown": "pigface"}]) > 0.0, "with the day it happened")
	for kind: String in Deeds.LISTS:
		Deeds.count(sim, {kind: "any", "n": 3})
	for kind: String in Deeds.COUNTS:
		Deeds.count(sim, {kind: 3})


## Something that is learnt later can't be made before, says so once, and is never forgotten.
## One thing at a time is asked about by a shorter way than writing down everything there is. Both say the same, in a home with
## everything, a new one and one from the first build.
func test_short_ways() -> void:
	var homes := preload("res://tests/homes.gd")
	for state: Dictionary in [homes.full(content), homes.new_home(content), homes.early()]:
		var sim := Sim.new(content, 7)
		sim.resume(state, GameClock.time())
		for id: String in Named.all():  # Half of everybody's story, some of it told today.
			for i in Named.chapters(id).size() / 2:
				Named._kept(sim, id).told[Named.chapters(id)[i].id] = GameClock.time() - DAY * (i % 3)
		sim.state.get_or_add("favours", {}).get_or_add("told", {})["m_case"] = GameClock.time()
		sim.state.favours.told["m_page"] = GameClock.time() - 3 * DAY
		for kind: String in Deeds.LISTS:
			var done := Deeds._dates(sim, kind)
			for id: String in Deeds._known(content, kind) + done.keys() + ["nobody", "nobody:nothing"]:
				check(Deeds._is_done(sim, kind, id) == done.has(id), "%s %s is %s" % [kind, id, done.has(id)])
		for animal: String in content.creatures:
			for want: Dictionary in content.creatures[animal].needs:
				var here: Array = sim.state.home.items + sim.state.home.plants
				check(Guide.how_many(sim, want) == here.filter(func(t: Dictionary) -> bool: return Names.fits(content, t.id, want)).size(), "as many as there are for the %s" % animal)
				check(content.that_suit(want).keys() == (content.plants.keys() + content.objects.keys()).filter(func(id: String) -> bool: return Names.fits(content, id, want)), "all that suit the %s" % animal)


func test_patterns() -> void:
	var mine := Content.new()
	mine.objects.arbour.after = [{"favour": "nells_kettle"}]
	var sim := Sim.new(mine, 5)
	sim.start_new(START)
	sim.state.bag.materials = {"driftwood": 99, "stone": 99, "fibre": 99}
	var told := []
	sim.happened.connect(func(kind: String, id: String) -> void: if kind == "pattern": told.append(id))
	sim.tick(START + 5.0)
	check(not sim.can_make("arbour") and sim.can_make("bench") and told.is_empty(), "an arbour has to be learnt, a bench does not")
	sim._event("favour", "nells_kettle", START + 9.0)
	sim.tick(START + 10.0)
	sim.tick(START + 11.0)
	check(sim.can_make("arbour") and told == ["arbour"] and Patterns.fresh(sim) == ["arbour"], "it is learnt once, and waits to be shown")
	Patterns.shown(sim, "arbour")
	sim.state.events.clear()
	sim.resume(SaveFile.decode(SaveFile.encode(sim.state)), START + 3.0 * DAY)
	check(sim.can_make("arbour") and Patterns.fresh(sim).is_empty() and float(sim.state.patterns_utc.arbour) == START + 10.0, "and is never lost, even when the reason is")
	# A home that had already earned it before the pattern existed learns it on coming back.
	var older := Sim.new(mine, 5)
	older.start_new(START)
	older._event("favour", "nells_kettle", START + 9.0)
	older.resume(SaveFile.decode(SaveFile.encode(older.state)), START + 3.0 * DAY)
	check(Patterns.knows(older, "arbour"), "an older home gets it for what it did")


## Every condition written in any data file means something. New files that use this language are added here.
func test_data_files() -> void:
	check(Deeds.fault(content, [{"grwon": "fan_palm"}]) != "" and Deeds.fault(content, [{"grown": "fan_plam"}]) != "", "slips are noticed")
	for id: String in content.objects:
		var wrong := Deeds.fault(content, content.objects[id].get("after", []))
		check(wrong == "", "%s in content.json: %s" % [id, wrong])
	for id: String in Wardrobe.garments():
		var wrong := Deeds.fault(content, Wardrobe.about(id).get("after", []))
		check(wrong == "", "%s in clothes.json: %s" % [id, wrong])
