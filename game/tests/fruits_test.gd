extends SceneTree
## Every home's own fruit: how it comes, that it can't be lost, that two friends always have something to swap, and what
## another island's is good for.
##   godot --headless --path game -s res://tests/fruits_test.gd

const NOW := 1798000000.0

var content := Content.new()
var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json"))
var fails := 0
var news := []


func check(good: bool, what: String) -> void:
	if not good:
		fails += 1
		printerr("FAILED: " + what)


func _init() -> void:
	it_comes()
	never_lost()
	the_same_one()
	at_a_friends()
	nobody_else_gives_it()
	in_the_pot()
	broken()
	print("Fruits test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func home(of := 7) -> Sim:
	var sim := Sim.new(content, of)
	sim.start_new(NOW)
	sim.resume(sim.state, NOW)
	sim.happened.connect(func(kind: String, id: String) -> void:
		if kind == "fruit":
			news.append(id))
	return sim


func with_fruit(id: String) -> Sim:
	var sim := home()
	sim.state.fruits.own = [id]
	sim.state.fruits.visit = int(sim.state.visit.number)
	return sim


func planted(id: String) -> Dictionary:
	return {"uid": 900, "id": id, "tile": [4, 4], "planted_utc": NOW, "from_place": "long_sand", "stage": 2, "stage_ready_utc": null, "cared_this_stage": false, "gift_ready_utc": NOW - 1.0}


func it_comes() -> void:
	var sim := home()
	Fruits.step(sim)
	check(Fruits.own(sim).is_empty(), "not before its turn")
	var kinds := {}
	for i in 40:
		sim = home(i)
		news.clear()
		sim.state.unfold.known[Fruits.PART] = {"t": NOW}
		Fruits.step(sim)
		Fruits.step(sim)
		var mine := Fruits.own(sim)
		check(mine.size() == 1 and news == mine and sim.state.bag.seeds.get(mine[0]) == 1, "one, once, as a seed, and it is said: %s %s" % [mine, news])
		kinds[mine[0]] = true
	check(kinds.size() == Fruits.ALL.size(), "each of them is some home's: %s" % [kinds.keys()])
	var id: String = Fruits.own(sim)[0]
	var asks := func() -> Array: return Tasks.all(sim, words).filter(func(t: Dictionary) -> bool: return t.id == "fruit_" + id)
	check(asks.call().size() == 1 and not asks.call()[0].done, "it is among what the player has in mind")
	sim.state.home.plants.append(planted(id))
	check(asks.call()[0].done, "until it is planted")
	check(sim.pick(sim.state.home.plants[-1], NOW).get("gift") == id, "it can be picked")


func never_lost() -> void:
	var sim := with_fruit("fig")
	Fruits.step(sim)
	check(not sim.state.bag.seeds.has("fig"), "not twice in one visit")
	sim.state.visit.number = int(sim.state.visit.number) + 1
	Fruits.step(sim)
	check(sim.state.bag.seeds.get("fig") == 1, "a home whose last one has gone has another by the next visit")
	for where: String in ["seed", "garden", "potted", "field", "dunes"]:
		sim = with_fruit("fig")
		MakeSpace.ensure(sim)
		match where:
			"seed": sim.state.bag.seeds.fig = 1
			"garden": sim.state.home.plants.append(planted("fig"))
			"potted": sim.state.bag.potted.append({"id": "fig"})
			"field": sim.state.fields.at.long_sand = {"rows": 1, "beds": {"0_0": {"id": "fig", "t": NOW}}}
			"dunes": sim.state.revive.dunes.planted.plot_1 = {"id": "fig", "t": NOW}
		var had := int(sim.state.bag.seeds.get("fig", 0))
		sim.state.visit.number = int(sim.state.visit.number) + 1
		Fruits.step(sim)
		check(int(sim.state.bag.seeds.get("fig", 0)) == had, "no more while there is one: %s" % where)


func the_same_one() -> void:
	var sim := with_fruit("mango")
	check(Fruits.saw(sim, [planted("taro")]) == "" and Fruits.saw(sim, [planted("fig")]) == "" and Fruits.saw(sim, [planted("mango"), planted("fig")]) == "", "nothing while there is something to swap")
	news.clear()
	var other := Fruits.saw(sim, [planted("mango")])
	check(other not in ["", "mango"] and news == [other] and sim.state.bag.seeds.get(other) == 1, "two homes with one fruit get another between them: " + other)
	check(Fruits.saw(sim, [planted("mango")]) == "" and Fruits.own(sim).size() == Fruits.MOST_OWN, "only once")
	sim = with_fruit("mango")
	Fruits.sent(sim, [{"kind": "gift", "id": "taro"}])
	check(not sim.state.fruits.gave, "a root isn't our fruit")
	Fruits.sent(sim, [{"kind": "seed", "id": "mango"}])
	check(Fruits.saw(sim, [planted("mango")]) == "", "theirs may have come from us")
	check(Fruits.from_afar(sim, [{"kind": "gift", "id": "mango"}, {"kind": "gift", "id": "taro"}]) == "" and Fruits.from_afar(sim, [{"kind": "seed", "id": "papaya"}]) == "papaya", "what is from another island is known")
	var gift := Presents.tidy(content, {"kind": "gift", "id": "papaya"})
	Presents.receive(sim, gift)
	check(sim.state.bag.gifts.get("papaya") == 1 and Fruits.own(sim) == ["mango"], "a friend's is ours to use, and still theirs")


func at_a_friends() -> void:
	var sim := with_fruit("mango")
	var pal := {}
	Fruits.note(sim, pal, [planted("fig")])
	check(pal.is_empty(), "nobody in particular isn't remembered")
	pal = {"uid": 1}
	Fruits.note(sim, pal, [planted("taro")])
	check(Fruits.of_friend(pal) == "", "nothing is known before one is seen")
	Fruits.note(sim, pal, [planted("mango"), planted("fig")])
	check(Fruits.of_friend(pal) == "fig", "theirs, and not the one we may have given them")
	Fruits.note(sim, pal, [])
	check(Fruits.of_friend(pal) == "fig", "it is still known once it has been picked up")
	pal.fruit = 7
	check(Fruits.of_friend(pal) == "", "and nonsense is nothing")


func nobody_else_gives_it() -> void:
	for place: String in content.places:
		var about: Dictionary = content.places[place]
		check("home" not in about.get("seed_areas", [about.area]), "no beach has one: " + place)


func in_the_pot() -> void:
	for id: String in Fruits.ALL:
		check(Kitchen.about(Kitchen.dish_from([id])).from == [id], "%s has a dish of its own" % id)
	check(Kitchen.dish_from(["mango", "taro"]) == "island_crumble" and Kitchen.dish_from(["taro", "fig", "coconut"]) == "island_crumble", "one island's, with anything")
	check(Kitchen.dish_from(["mango", "fig"]) == "two_island_tart" and Kitchen.dish_from(["mango", "taro", "fig"]) == "two_island_tart", "two islands'")
	check(Kitchen.dish_from(["mango", "fig", "papaya"]) == "far_shores_punch", "three islands'")
	check(Kitchen.dish_from(["mango", "fig"], true) == "two_island_tart", "in an oven too")
	check(Kitchen.dish_from(["taro", "coconut", "banana"]) == "pot_luck", "and the rest as before")
	var sim := with_fruit("mango")
	sim.state.bag.gifts = {"mango": 5, "fig": 1, "taro": 9}
	check(Kitchen.untried(sim) == ["mango", "fig"], "two islands' together is what to try first: %s" % [Kitchen.untried(sim)])
	check(Kitchen.cook(sim, ["mango", "fig"], NOW) == "two_island_tart", "it cooks")
	check(Kitchen.untried(sim) != ["mango", "fig"], "and is known then")


func broken() -> void:
	var sim := home()
	sim.state.fruits = {"own": ["mango", 3, "later_fruit"], "visit": "x"}
	var said := Mend.home(sim.state, content, NOW)
	check(sim.state.fruits == {"own": ["mango", "later_fruit"], "visit": 0, "gave": false}, "broken pieces go and later fruits stay: %s, %s" % [sim.state.fruits, said])
	check(Fruits.own(sim) == ["mango"], "a later one isn't asked for")
	sim.state.erase("fruits")
	sim.resume(sim.state, NOW)
	check(sim.state.fruits.own.is_empty(), "a home from before has none yet")
