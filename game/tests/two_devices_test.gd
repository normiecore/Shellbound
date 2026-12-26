extends "res://tests/visits_play_test.gd"
## One player with their home on a phone and on a tablet, both with visits on. What is given up on one is given up on both.
##   scripts/test.py two_devices

var _same := {}  ## Ann's home as it is on her phone, for the tablet.


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([begin, both_keep, let_go_on_one, stopped_on_one])
	finish("Two devices test")


func home_for(who: String) -> Dictionary:
	return _same if who == "pad" else super(who)


func turn_on(who: String) -> void:
	await super(who)
	if who == "pad":
		phones.pad.apple.account = "ann"


func gate() -> Dictionary:
	return JSON.parse_string(shelf.records[Visits.home_record(code("ann"))].text)


func begin() -> void:
	for who: String in ["ann", "ben"]:
		await friends_page(who)
		await type_name(who, "Fern" if who == "ann" else "Pip")
		await press(who, "Let friends visit")
		await press(who, "Close")
	await friends_page("ann")
	await press("ann", "Add a friend")
	await press("ann", "Send an invitation")
	await until(func() -> bool: return phones.ann.apple.said != "", "Ann has an invitation", 40.0)
	await press("ann", "Close")
	near("ben").use_code(Visits.find_code(phones.ann.apple.said))
	await until(func() -> bool: return button("ben", "Visit") != null, "Ben has used it", 40.0)
	await press("ben", "Later")
	await round_of("ben")
	await round_of("ann")
	check(Visits.pals(phones.ann.sim).size() == 1, "they are friends")
	phones.ann.main.save()
	_same = SaveFile.new(phones.ann.path).read()


func both_keep() -> void:
	await turn_on("pad")
	check(code("pad") == code("ann") and Visits.of(phones.pad.sim).kept, "the tablet has the same home")
	for who: String in ["pad", "ann", "pad"]:
		await round_of(who)
	check(Visits.of(phones.pad.sim).key == Visits.of(phones.ann.sim).key and code("pad") == code("ann"), "and both keep it, with one key")
	await round_of("ben")
	check(near("ben").copies.size() == 1, "which Ben can go to")


func let_go_on_one() -> void:
	Visits.let_go(phones.ann.sim, pal("ann"))
	await round_of("ann")
	var at: String = gate().at
	await round_of("pad")
	check(gate().at == at and Visits.of(phones.pad.sim).key == Visits.of(phones.ann.sim).key, "the tablet doesn't put the old key back")
	check(Visits.pals(phones.pad.sim).is_empty(), "and Ben is gone there too")
	check(by("ann").filter(func(id: String) -> bool: return id.begins_with("copy-")).size() == 1 and by("ann").all(func(id: String) -> bool: return not id.begins_with("invite-")), "nothing old is left: %s" % [by("ann")])
	await round_of("ben")
	check(near("ben").copies.is_empty(), "he can't go there any more")


func stopped_on_one() -> void:
	Visits.stop(phones.ann.sim)
	await round_of("ann")
	check(by("ann").is_empty(), "nothing of hers is in iCloud")
	await round_of("pad")
	await round_of("pad")
	check(by("ann").is_empty() and not near("pad").is_open(), "and the tablet doesn't bring it back: %s" % [by("ann")])
	check(shelf.records.keys().all(func(id: String) -> bool: return shelf.records[id].by == "ben"), "what is left is Ben's")
