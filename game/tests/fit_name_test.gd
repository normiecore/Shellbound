extends SceneTree
## What players call themselves, as others get to see it: fit to be read, on both phones, and nothing else they typed.

var fails := 0
var content := Content.new()


func check(ok: bool, name: String) -> void:
	if not ok:
		printerr("FAILED: " + name)
	fails += int(not ok)


func _init() -> void:
	content.give_words(JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json")))
	names()
	from_afar()
	what_is_sent()
	reported()
	print("Fit name test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func names() -> void:
	for name: String in ["Zoë", "José", "Anne-Marie", "O'Brien", "Sam 2", "Class of 99", "Mr. T", "李雷", "Ольга", "Анна", "Мария", "ليلى", "Cassie", "Dickson", "Hancock",
			"Essex", "Titania", "Nanette", "Assam", "Hello", "Peacock", "Grape", "Bassett", "Matt", "Emma", "Aaron", "Scott", "Buttons", "Cockle", "Skipper"]:
		check(FitName.is_fit(name), "%s is a good name" % name)
	for offered: Array in Friends.offered():
		check(FitName.is_fit(offered[1]), "%s is on our own list" % offered[1])
	for name: String in ["", " ", "...", "12", "0412 345 678", "sam@home", "sam.com", "www sam", "sam dot com", "a/b", "Sam\n", "{crab}", "a".repeat(17), " Sam"]:
		check(not FitName.is_fit(name), "\"%s\" isn't for others to see" % name.c_escape())
	for i in FitName._rude.inside.size():
		var word: String = FitName._rude.inside[i]
		for way: String in [word, word.to_upper(), " ".join(word.split("")), "x" + word, word.replace("i", "1").replace("o", "0"), word + word[-1]]:
			check(not FitName.is_fit(way.left(16)) or way.length() > 16, "rude word %d, written another way" % i)
	for i in FitName._rude.whole.size():
		var word: String = FitName._rude.whole[i]
		for way: String in [word, word.capitalize(), "Big " + word, "-".join(word.split(""))]:
			check(not FitName.is_fit(way), "rude word %d by itself" % i)


func home() -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(1782000000.0)
	return sim


## The other phone may say anything.
func from_afar() -> void:
	var rude: String = Friends.TYPED + FitName._rude.inside[0]
	check(Friends.name_of("=Zoë") == "Zoë" and Friends.known_name("=Zoë") == "=Zoë", "a typed name comes through")
	for bad: String in [rude, "=sam.com", "=" + "a".repeat(9000), "=", "=\n", "=0412345678"]:
		var seen := Friends.name_of(bad)
		check(Friends.offered().any(func(n: Array) -> bool: return n[1] == seen) and Friends.name_of(bad) == seen, "one off the list instead, always the same: " + seen)
		check(not Friends.is_said_name(bad.trim_prefix("=")), "nor in a sentence")
	check(Friends.tidy_names(["=Zoë", "n_fern", 3, "who"]) == ["=Zoë", "n_fern"], "on what was built")
	check(Friends.tidy_sewers(["=Zoë", "who", "n_fern"]) == ["=Zoë", "", "n_fern"], "and sewn")


func what_is_sent() -> void:
	var sim := home()
	sim.state.crab.name = "Giantname"
	sim.state.crabs = {"mine": [{"uid": 1, "kind": "moss", "name": "Smallname", "age": "little", "glaze": 0, "out": true, "shell": "", "shared": 0, "met_utc": 0.0, "met_at": "long_sand",
		"last_day": "", "extra_day": "", "ready_utc": null, "for_uid": -1, "keeps": []}]}
	Kin._new(sim, "tree_frog", "settled", 1782000000.0, {"creature": "tree_frog", "name": "Animalname"})
	Friends.call_me(sim, "Zoë")
	check(Friends.shown(sim) == "", "nobody gets it before the player has been told who sees it")
	Visits.of(sim)
	check(not _sent(sim).contains("Zoë"), "not in anything")
	sim.state.friends.shown = true
	check(Friends.shown(sim) == "=Zoë", "then friends do")
	check(JSON.parse_string(Visits.copy_of(sim)).name == "=Zoë", "with the home they may visit")
	check(Friends.outside(sim).begins_with("n_") and JSON.parse_string(Visits.gate_of(sim)).name == Friends.outside(sim), "and whoever only has the code gets one off the list")
	for own: String in ["Giantname", "Smallname", "Animalname"]:
		check(not _sent(sim).contains(own), "%s stays here" % own)
	Friends.call_me(sim, FitName._rude.inside[0])
	check(Friends.shown(sim) == Friends.outside(sim), "one that isn't fit never leaves")


## Everything that goes to iCloud for friends, and the home as it goes to those who are here.
func _sent(sim: Sim) -> String:
	var pal := Visits.add_pal(home(), Visits.new_code(), "n_fern", 1782000000.0)
	var copy := Visits.copy_of(sim)
	return Visits.gate_of(sim) + copy + JSON.stringify(Party.unpack(JSON.parse_string(copy).home)) + Visits.note(sim, pal, sim.crabs.mine()[0]) + SaveFile.encode(Friends.for_friends(sim.state))


func reported() -> void:
	var sim := home()
	Friends.hide(sim, "=Unkind")
	check(Friends.name_of("=Unkind") != "Unkind" and not Friends.is_typed("=Unkind"), "a reported name isn't seen again")
	Friends._hidden = []
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), 1782000060.0)
	check(Friends.name_of("=Unkind") != "Unkind", "nor after the game was closed")
	Friends._hidden = []
