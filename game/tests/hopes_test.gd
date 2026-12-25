extends SceneTree
## Something to look forward to: what is offered, what it says at the top, and what happens when it comes true.

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func top(sim: Sim, now: float) -> String:
	return Guide.ideas(sim, now)[0].id


func _init() -> void:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
	var t0 := 1782000000.0
	var sim := Sim.new(content, 7)
	sim.start_new(t0)
	for step: String in ["water", "turned", "shore", "made", "planted", "picked", "nudged", "sky", "dressed", "packed", "unpacked", "satchel", "rested"]:
		sim.mark_seen(step)
	sim.state.crab.gifts = 1
	sim.go_ashore(t0)
	sim.come_home(t0)
	check("choosing comes up after the first present", top(sim, t0) == "choose")
	sim.mark_seen("hopes")
	check("and once only", Guide.ideas(sim, t0).all(func(i: Dictionary) -> bool: return i.id != "choose"))
	var offers := Hopes.offers(sim)
	check("a new home has a crab and something to build: %s" % [offers], offers.has("crab:garden") and offers.has("build:hut") and offers.size() <= 3)
	check("picking none changes nothing", Hopes.now(sim).is_empty())

	Hopes.pick(sim, "crab:garden")
	check("a picked crab is the goal, counted", top(sim, t0) == "hope_garden" and Hopes.now(sim).need == 10)
	for id: String in Hopes.RARE:
		check("%s is a crab, is sure to come, and has words" % id, sim.crabs.kinds.has(id) and sim.crabs.kinds[id].has("sure_way") and words.guide.has("hope_" + id))
	check("every rare crab with a sure way is here", sim.crabs.kinds.keys().all(func(id: String) -> bool: return not sim.crabs.kinds[id].has("sure_way") or id in Hopes.RARE))
	var heard := []
	sim.happened.connect(func(kind: String, id: String) -> void:
		if kind == "hope":
			heard.append(id))
	sim.crabs.data.book.garden = {"met_utc": t0, "met_at": "green_pool", "glazes": [0], "stamps": ["little"]}
	sim.tick(t0 + 1)
	check("once met it is crossed off, once", heard == ["crab:garden"] and sim.state.hope == "")
	check("and another is offered", Hopes.offers(sim).has("crab:moonmilk"))

	Favours.ask(sim, "f_line", t0)
	check("a favour somebody has asked for is offered first", Hopes.offers(sim)[0] == "favour:f_line")
	Hopes.pick(sim, "favour:f_line")
	check("picked, its line is the goal", top(sim, t0) == "hope_favour" and Hopes.now(sim).words.line == Favours.open(sim)[0].line)
	for garment: String in Wardrobe.garments().keys().slice(0, 2):
		sim._event("sewed", garment, t0)
	check("done, whoever asked is to be told", Favours.is_met(sim, "f_line") and Hopes.now(sim).id == "hope_tell" and Hopes.now(sim).words.who == "Nell" and int(Hopes.now(sim).need) == 0)
	Favours.finish(sim, "f_line", t0)
	sim.tick(t0 + 2)
	check("done, it is crossed off", sim.state.hope == "" and not Hopes.offers(sim).any(func(h: String) -> bool: return h.begins_with("favour")))
	heard.pop_back()

	Hopes.pick(sim, "build:hut")
	check("a hut is marked out first", Hopes.now(sim).id == "hope_begin" and Hopes.now(sim).show == "site_hut" and Sites.can_begin(sim, "site_hut"))
	sim.state.home.items.append({"uid": sim._uid(), "id": "site_hut", "tile": [0, -4], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": t0, "placed_at": "long_sand", "memory": null, "given": {"driftwood": 4}})
	check("then filled", Hopes.now(sim).id == "hope_build" and Hopes.now(sim).have == 4 and Hopes.now(sim).need == 24)
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), t0 + 60)
	check("it is kept in a save", again.state.hope == "build:hut")
	sim.state.bag.materials = {"driftwood": 30, "stone": 30, "fibre": 30}
	Sites.put_in(sim, Sites.standing(sim), t0 + 100)
	sim.tick(t0 + 101)
	check("and crossed off when it is up", sim.state.hope == "" and heard.size() == 2)
	check("a cottage is next", Hopes.offers(sim).has("build:cottage"))
	sim.state.home.items.append({"uid": sim._uid(), "id": "site_hut", "tile": [3, -4], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": t0, "placed_at": "long_sand", "memory": null, "given": {}})
	Hopes.pick(sim, "build:hut")
	sim.tick(t0 + 101.5)
	check("a second hut stays the goal while it is only marked out", sim.state.hope == "build:hut" and heard.size() == 2 and Hopes.now(sim).get("id", "") == "hope_build")
	sim.state.bag.materials = {"driftwood": 30, "stone": 30, "fibre": 30}
	Sites.put_in(sim, Sites.standing(sim), t0 + 101.6)
	sim.tick(t0 + 101.7)
	check("and is crossed off when it is up", sim.state.hope == "" and heard.size() == 3)
	Hopes.pick(sim, "build:nothing_there")
	sim.tick(t0 + 102)
	check("something this version doesn't know is dropped without a word", sim.state.hope == "" and heard.size() == 3)
	print("%s" % ("all good" if fails == 0 else "%d failed" % fails))
	quit(int(fails > 0))
