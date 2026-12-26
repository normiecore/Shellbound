extends "res://tests/home_base.gd"
## Large things built in stages (core/stages.gd): the rules with something made up, then by touch in the garden.
## godot --headless --path game --fixed-fps 160 -s res://tests/stages_test.gd

const T0 := 1782000000.0
const SHED := {"kind": "furniture", "name": "Shed", "size": [2, 1], "phase": 1, "stages": [
	{"name": "The frame", "about": "It stands.", "cost": {"driftwood": 4}},
	{"name": "The roof", "about": "It is dry.", "cost": {"fibre": 5, "stone": 2}},
	{"name": "The door", "about": "It shuts.", "cost": {"driftwood": 1}, "after": [{"seen": "knocked"}]}]}


func play() -> void:
	rules()


func rules() -> void:
	var content := Content.new()
	content.objects.shed = SHED.duplicate(true)
	Sites.add_to(content.objects)
	var s := Sim.new(content, 7)
	s.start_new(T0)
	var happened := []
	s.happened.connect(func(kind: String, id: String) -> void:
		if kind == "built":
			happened.append(id))
	check(content.objects.shed.cost == {"driftwood": 4} and content.objects.has("site_shed"), "it costs its first stage, and can be begun with nothing")
	var shed := {"id": "site_shed", "from_place": "long_sand", "skin": null, "uid": 9001, "tile": [1, 1], "turn": 0}
	s.state.home.items = [shed]
	s.state.bag.materials = {"driftwood": 4, "fibre": 3, "stone": 9}
	check(Stages.built(shed) == 0 and not Stages.is_open(s, shed), "none of it is done while it is marked out")
	Stages.put_in(s, shed, T0)
	check(shed.id == "shed" and Stages.built(shed) == 1 and not shed.has("given"), "the first stage makes it the thing")
	check(Stages.wants(s, shed) == {"fibre": 5, "stone": 2} and Stages.is_open(s, shed), "and then it wants the second")
	check(Stages.put_in(s, shed, T0) == {"fibre": 3, "stone": 2} and int(s.state.bag.materials.stone) == 7, "some of it goes in")
	check(Stages.wants(s, shed) == {"fibre": 2} and Stages.built(shed) == 1 and Stages.put_in(s, shed, T0).is_empty(), "and it says what is left")
	check(not Deeds.met(s, [{"built": "shed", "n": 2}]) and Deeds.met(s, [{"built": "shed", "n": 1}]), "the second isn't done")
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(s.state)), T0 + 60)
	check(Stages.wants(again, again.by_uid(9001)) == {"fibre": 2}, "a save keeps it")
	again.put_away(again.by_uid(9001))
	var stored: Array = again.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id == "shed")
	check(stored.size() == 1 and Stages.given(stored[0], "fibre") == 3, "and so does the satchel")
	s.state.bag.materials.fibre = 2
	Stages.put_in(s, shed, T0)
	check(Stages.built(shed) == 2 and happened == ["shed:2"] and Deeds.met(s, [{"built": "shed", "n": 2}]), "the second is done, and heard of")
	check(not Stages.is_open(s, shed) and Stages.standing(s).is_empty() and Stages.put_in(s, shed, T0).is_empty(), "nobody hears of the third yet")
	s.mark_seen("knocked")
	check(Stages.standing(s, "shed") == shed, "until they can")
	Stages.put_in(s, shed, T0)
	s.state.bag.materials.driftwood = 1
	Stages.put_in(s, shed, T0)
	check(Stages.is_whole(content, shed) and Stages.next(content, shed).is_empty(), "then it is whole")
	check(Stages.tidy(content, "shed", {"built": 99, "given": {"stone": 5}}) == {"built": 3}, "a friend's phone can't make it more than that")
	check(Stages.tidy(content, "shed", {"built": 1, "given": {"stone": 50, "gold": 3}}) == {"built": 1, "given": {"stone": 2}}, "nor put in what it doesn't want")
	for bad: Variant in ["x", 0, [], null]:
		var broken := {"id": "shed", "built": bad, "given": {"stone": "x", "fibre": 1}}
		Stages.mend(broken, PackedStringArray())
		check(Stages.built(broken) == 1 and broken.given == {"fibre": 1}, "a damaged one is mended: %s" % [bad])
	PartBuilt.many.erase("shed")
