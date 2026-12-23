extends SceneTree
## Friend codes, copies of homes and what visitors leave: the rules, between two homes and a shelf that stands in for iCloud.
##   godot --headless --path game -s res://tests/visits_test.gd

const NOW := 1766500000.0

var failures := PackedStringArray()
var content := Content.new()
var ann: Sim
var ben: Sim


func _initialize() -> void:
	Visits.switched_on = true
	for test: String in ["codes", "old_home", "private", "pair", "glow", "round_trip", "found", "one_gift", "no_room", "too_many", "goodbye", "stopping", "clock", "nonsense", "tide", "same_beach", "alone", "newer_copy", "newer_gift"]:
		ann = home("ann", "n_fern")
		ben = home("ben", "n_wren")
		var before := failures.size()
		call("test_" + test)
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	print("Visits test passed" if failures.is_empty() else "Visits test failed")
	quit(0 if failures.is_empty() else 1)


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)


## A home from before there was any of this.
func home(who: String, name: String) -> Sim:
	var sim := Sim.new(content, hash(who))
	var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	state.save_id = "id-" + who
	state.crab.name = "Secret " + who
	sim.resume(state, NOW)
	sim.state.friends.name = name
	sim.crabs.data.mine.append({"uid": 1, "kind": "biscuit", "glaze": 0, "name": "Private " + who, "age": "little", "shell": "", "shared": 4, "out": true,
		"ready_utc": null, "for_uid": -1, "extra_day": "", "last_day": "", "met_utc": 0.0, "met_at": "long_sand"})
	Visits.of(sim).code = Visits.new_code()
	return sim


## Ben has typed Ann's code. Returns [Ben's friend Ann, what Ann's phone made of his note].
func meet() -> Array:
	var pal := Visits.add_pal(ben, Visits.of(ann).code, "n_fern", NOW)
	Visits.greet(pal, NOW)
	pal.slot = 0
	return [pal, deliver(pal)]


func deliver(pal: Dictionary, now := NOW) -> Dictionary:
	return Visits.read_note(ann, int(pal.slot), Visits.note(ben, pal, {"kind": "moss"}), now)


func copy() -> Dictionary:
	return Visits.read_copy(Visits.copy_of(ann), ben, Visits.of(ann).code)


func through_disk(sim: Sim, now: float) -> Sim:
	var again := Sim.new(content, 3)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now)
	return again


func test_codes() -> void:
	var seen := {}
	for i in 500:
		var code := Visits.new_code()
		check(code.length() == 9 and Visits.read_code(code) == code, "a new code is a code: " + code)
		seen[code] = true
	check(seen.size() == 500, "no two are the same")
	var code := Visits.new_code()
	check(Visits.read_code(Visits.written(code).to_lower()) == code, "small letters and spaces are fine")
	check(Visits.read_code(" " + code.insert(3, "-") + "\n") == code, "so are dashes")
	for i in 9:
		for letter: String in Visits.LETTERS:
			if letter != code[i]:
				var slip := code.substr(0, i) + letter + code.substr(i + 1)
				if Visits.read_code(slip) != "":
					check(false, "one wrong letter is noticed: %s for %s" % [slip, code])
	for bad: String in ["", "hello", code.left(8), code + "2", "AAAAAAAAA", "?".repeat(9)]:
		check(Visits.read_code(bad) == "", "\"%s\" is no code" % bad)


func test_old_home() -> void:
	var state := SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	var things: int = state.home.items.size()
	var sim := Sim.new(content, 4)
	sim.resume(state, NOW)
	check(sim.state.home.items.size() == things, "everything still stands")
	check(Visits.pals(sim).is_empty() and Visits.of(sim).code == "", "nobody can visit until it is asked for")
	check(Visits.records(sim).is_empty(), "and nothing is kept in iCloud")
	meet()
	var again := through_disk(ann, NOW + 60.0)
	check(Visits.of(again).code == Visits.of(ann).code and Visits.pals(again).size() == 1, "friends are saved")
	check(Visits.pals(again)[0].slot is int or int(Visits.pals(again)[0].slot) == -1, "and read back as they were")


func test_private() -> void:
	ann.state.options = {"text": 1.2}
	meet()
	Visits.of(ann).pals[0].name = "n_wren"
	var text := Visits.copy_of(ann)
	var all := text + JSON.stringify(Party.unpack(JSON.parse_string(text).home))
	for secret: String in ["Secret", "Private", "id-ann", Visits.of(ben).code, "options"]:
		check(secret not in all, "\"%s\" stays on the phone" % secret)
	var pal: Dictionary = Visits.pals(ben)[0]
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW)
	var note := Visits.note(ben, pal, {"kind": "biscuit", "name": "Private ben"})
	for secret: String in ["Secret", "Private", "id-ben"]:
		check(secret not in note, "\"%s\" stays out of the note" % secret)


func test_pair() -> void:
	var met := meet()
	check(met[1].get("new") == true, "Ann hears of Ben")
	for sim: Sim in [ann, ben]:
		check(sim.stored_count(Visits.HALF) == 1, "half a shell each")
	var scarf := func(sim: Sim) -> Dictionary: return sim.state.wardrobe.items.filter(func(i: Dictionary) -> bool: return i.id == "scarf")[-1]
	check(scarf.call(ann).dye == scarf.call(ben).dye and scarf.call(ann).dye in Wardrobe.dyes(), "scarves of one colour")
	check(deliver(met[0]).is_empty(), "the same note again is no news")
	check(ann.stored_count(Visits.HALF) == 1, "and brings nothing more")
	Visits.let_go(ben, met[0])
	Visits.add_pal(ben, Visits.of(ann).code, "n_fern", NOW)
	check(ben.stored_count(Visits.HALF) == 1, "making friends again brings no second shell")
	check(Visits.add_pal(ben, Visits.of(ben).code, "n_wren", NOW).is_empty(), "nobody is their own friend")


func test_glow() -> void:
	meet()
	var pal: Dictionary = Visits.pals(ben)[0]
	check(not Visits.shells_glow(ben, NOW), "dark until Ann has been home")
	pal.seen_utc = NOW - 3600.0
	check(Visits.shells_glow(ben, NOW), "it glows when she has")
	check(not Visits.shells_glow(ben, NOW + 86400.0), "and not a day later")


func test_round_trip() -> void:
	var pal: Dictionary = meet()[0]
	var c := copy()
	check(c.get("name") == "n_fern" and c.crabs.size() == 1 and c.state.home.items.size() == ann.state.home.items.size(), "the copy is Ann's home")
	check(c.tide.size() == 3, "with three kinds of crab")
	ben.state.bag.gifts["ginger"] = 2
	var plant: Dictionary = ann.state.home.plants.filter(func(p: Dictionary) -> bool: return ann.can_care(p)).front() if ann.state.home.plants.any(func(p: Dictionary) -> bool: return ann.can_care(p)) else {}
	if plant.is_empty():
		plant = ann.state.home.plants[0]
		plant.merge({"stage": 1, "cared_this_stage": false, "stage_ready_utc": null}, true)
	check(ann.can_care(plant), "something wants water")
	Visits.leave_water(ben, pal, plant, NOW)
	check(Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW), "Ben leaves a present")
	check(int(ben.state.bag.gifts.ginger) == 1, "which was his")
	Visits.leave_print(ben, pal, Vector2i(3, 4), NOW)
	var news := deliver(pal, NOW + 3600.0)
	check(news.get("gifts") == 1 and news.watered.size() == 1 and news.printed, "Ann finds it all: %s" % [news])
	check(not ann.can_care(plant), "the plant has had its water")
	var parcel: Dictionary = ann.state.home.items[-1]
	check(parcel.id == Friends.PARCEL and parcel.from == "n_wren", "the parcel says who from")
	check(Visits.prints(ann, NOW + 3600.0).size() == 1 and Visits.prints(ann, NOW + 5 * 86400.0).is_empty(), "tracks last three days")
	check(deliver(pal, NOW + 7200.0).is_empty(), "nothing comes twice")
	check(int(ann.state.friends.hosted) == 1 and int(ben.state.friends.visits) == 1, "both count one visit")


func test_found() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 2
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	Visits.take_read(ben, pal, copy())
	check(not Visits.can_leave_gift(pal), "it isn't found yet")
	deliver(pal)
	ben = through_disk(ben, NOW + 10.0)
	pal = Visits.pals(ben)[0]
	Visits.take_read(ben, pal, copy())
	check(Visits.can_leave_gift(pal) and pal.acts.is_empty(), "now it is")


func test_one_gift() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 3
	check(Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW), "one")
	check(not Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW), "not two")
	check(int(ben.state.bag.gifts.ginger) == 2, "the second stays with Ben")


func test_no_room() -> void:
	var pal: Dictionary = meet()[0]
	ben.state.bag.gifts["ginger"] = 3
	Visits.leave_gift(ben, pal, {"kind": "gift", "id": "ginger"}, Vector2i(3, 4), NOW)
	var had: Array = ann.state.home.items.duplicate()
	var uid := 9000
	for x in range(-8, 16):
		for y in range(-8, 16):
			uid += 1
			ann.state.home.items.append({"id": "lantern", "uid": uid, "tile": [x, y], "turn": 0, "from_place": "long_sand", "skin": null})
	var full: int = ann.state.home.items.size()
	deliver(pal)
	if ann.state.home.items.size() == full:
		ann.state.home.items = had
		check(deliver(pal).get("gifts") == 1, "a present waits until there is room")


func test_too_many() -> void:
	for i in 20:
		Visits.add_pal(ann, Visits.new_code(), "n_wren", NOW)
	check(Visits.pals(ann).size() == Visits.PLACES, "twelve and no more")
	check(Visits.called(ann, Visits.pals(ann)[1]) == "the other Wren", Visits.called(ann, Visits.pals(ann)[1]))


func test_goodbye() -> void:
	var pal: Dictionary = meet()[0]
	Visits.let_go(ann, Visits.pals(ann)[0])
	Visits.leave_print(ben, pal, Vector2i(3, 3), NOW + 5.0)
	check(deliver(pal).is_empty() and Visits.pals(ann).is_empty(), "somebody let go can't call")
	check(Visits.of(ann).prints.is_empty(), "or leave tracks")


func test_stopping() -> void:
	var pal: Dictionary = meet()[0]
	var code: String = Visits.of(ben).code
	Visits.stop(ben)
	check(Visits.of(ben).gone.has(Visits.home_record(code)) and Visits.of(ben).gone.has(Visits.door_record(pal.code, 0)), "all Ben kept in iCloud is to go: %s" % [Visits.of(ben).gone])
	check(Visits.of(ben).code == "" and ben.stored_count(Visits.HALF) == 1, "he keeps the shell")
	check(Visits.records(ben) == Visits.of(ben).gone, "and nothing else is left there")


func test_clock() -> void:
	meet()
	var pal: Dictionary = Visits.pals(ben)[0]
	pal.seen_utc = NOW
	Visits.shift(ben, -5000.0)
	check(is_equal_approx(pal.seen_utc, NOW - 5000.0), "a clock put back moves these too")
	var fresh := Sim.new(content, 9)
	fresh.start_new(NOW)
	fresh.state.erase("friends")
	Visits.shift(fresh, 5.0)


func test_nonsense() -> void:
	meet()
	var good: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	for bad: String in ["", "[]", "{}", "{\"v\":1}", "{\"v\":1,\"home\":\"99999999999:xx\"}", "{\"v\":2,\"home\":\"\"}"]:
		check(Visits.read_copy(bad, ben, "x").is_empty(), "no home in " + bad)
	var state := Party.unpack(good.home)
	state.home.items.append_array([{"id": "no_such_thing", "uid": 1, "tile": [1, 1], "turn": 0}, {"id": "lantern"}, 7, {"id": "lantern", "uid": 5, "tile": [9999, 0], "turn": 0}])
	state.home.plants.append({"id": "fern", "uid": 3, "tile": [0, 0]})
	state.secrets = "x"
	state.erase("creatures")
	state.crab.erase("whims")
	good.home = Party.pack(state)
	good.crabs = [{"kind": "dragon"}, 3, null]
	good.tide = ["dragon", 5]
	good.name = 12
	var c := Visits.read_copy(JSON.stringify(good), ben, "x")
	check(not c.is_empty() and c.state.home.items.size() == ann.state.home.items.size(), "what can't be drawn is left out")
	check(c.crabs.is_empty() and c.tide.size() == 3 and c.tide.all(func(k: String) -> bool: return ben.crabs.kinds.has(k)), "and strange crabs")
	check(c.state.secrets is Array and c.state.creatures is Dictionary and c.state.crab.whims is Dictionary, "gaps are filled")
	var code := Visits.new_code()
	for acts: Variant in [5, [5], [{"n": "x"}], [{"n": 5, "do": "gift", "gift": {"kind": "gift", "id": "gold"}}], [{"n": 6, "do": "gift", "gift": 4, "tile": "a"}], [{"n": 7, "do": "water", "uid": "q"}], [{"n": 8, "do": "print", "tile": {}, "at": 9e30}], [{"n": 9, "do": "gift"}]]:
		var things: int = ann.state.home.items.size()
		Visits.read_note(ann, 3, JSON.stringify({"v": 1, "from": code, "name": 4, "crab": [], "acts": acts}), NOW)
		check(ann.state.home.items.size() == things, "nothing comes of %s" % [acts])
	check(Friends.name_of(str(Visits.find_pal(ann, code).name)) != "4", "a name that isn't on the list is not shown")


## Ben's and Ann's beaches: three kinds more often, none kept from anybody.
func test_tide() -> void:
	var told := Visits.home_tide(ann)
	for id: String in told:
		check(ann.crabs.kinds[id].rarity in ["common", "uncommon"], id + " isn't a rare one")
	check(Visits.home_tide(ann) == told, "it is the same every time")
	ben.crabs.abroad = {"key": Visits.BEACH + "1", "place": "long_sand", "tide": told}
	var met := {}
	var at := NOW
	for i in 1500:
		at += 40000.0
		var c := ben.crabs.waiting_at(Visits.BEACH + "1", at)
		if c.is_empty():
			continue
		met[c.kind] = int(met.get(c.kind, 0)) + 1
		ben.crabs.data.waiting.erase(Visits.BEACH + "1")
	var most := met.keys()
	most.sort_custom(func(a: String, b: String) -> bool: return met[a] > met[b])
	print("        on Ann's beach Ben meets %s, her tide is %s" % [most.slice(0, 5).map(func(k: String) -> Array: return [k, met[k]]), told])
	check(told.filter(func(k: String) -> bool: return k in most.slice(0, 6)).size() >= 2, "her kinds are the ones he sees most")
	check(met.size() > 6, "and others too")


## A shell waiting on a friend's beach doesn't change what waits on one's own.
func test_same_beach() -> void:
	var own := ben.crabs.waiting_at("long_sand", NOW).duplicate(true)
	ben.crabs.abroad = {"key": Visits.BEACH + "1", "place": "long_sand", "tide": Visits.home_tide(ann)}
	ben.crabs.waiting_at(Visits.BEACH + "1", NOW)
	ben.crabs.abroad = {}
	check(ben.crabs.waiting_at("long_sand", NOW).hash() == own.hash(), "my own beach is as it was")


func test_alone() -> void:
	check(Tides.all().has(Visits.HALF), "half a shell can wash up")
	ben.by_night = true
	check(Visits.shells_glow(ben, NOW), "and with no friends it glows after dark")
	ben.by_night = false
	check(not Visits.shells_glow(ben, NOW), "not by day")


## Ann's game is newer than Ben's.
func test_newer_copy() -> void:
	var things: int = ann.state.home.items.size()
	ann.state.crab.place = "new_place"
	ann.state.home.items.append({"id": "new_chair", "uid": 901, "tile": [4, 4], "turn": 0, "new_part": 1})
	ann.state.home.items.append({"id": "table", "uid": 902, "tile": [3, 4], "turn": 0, "holds": {"kind": "dish", "id": "new_soup"}})
	ann.state.home.plants.append({"id": "new_flower", "uid": 903, "tile": [5, 5], "stage": 1})
	ann.state.creatures["new_bird"] = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	ann.state.crab["new_part"] = 1
	ann.state.friends.name = "n_new_name"
	var whole: Dictionary = JSON.parse_string(Visits.copy_of(ann))
	whole.merge({"new_part": [1], "read": {"0": {"new_part": 1}}})
	whole.crabs.append({"kind": "new_crab", "age": "new_age"})
	var c := Visits.read_copy(JSON.stringify(whole), ben, "x")
	check(not c.is_empty() and c.state.crab.place in Island.ORDER, "Ben can go over")
	check(c.state.home.items.size() == things + 1 and not c.state.home.items[-1].has("holds"), "what he knows is there, without the new soup")
	check("new_" not in SaveFile.encode(c.state) and c.crabs.size() == 1, "and nothing he doesn't")
	check(Friends.name_of(c.name) == "A friend", "Ann is a friend")


## A present too new for Ann's game isn't lost. Her phone reads on once it has caught up.
func test_newer_gift() -> void:
	var pal: Dictionary = meet()[0]
	pal.acts.append({"n": Visits._next_n(pal, NOW), "do": "gift", "gift": {"kind": "gift", "id": "new_fruit"}, "tile": [3, 4]})
	Visits.leave_print(ben, pal, Vector2i(3, 4), NOW)
	var things: int = ann.state.home.items.size()
	deliver(pal, NOW + 10.0)
	Visits.take_read(ben, pal, copy())
	check(ann.state.home.items.size() == things and not Visits.can_leave_gift(pal), "it waits at the door")
	content.plants["new_fruit"] = content.plants.ginger
	var news := deliver(pal, NOW + 20.0)
	check(news.get("gifts") == 1 and news.printed and ann.state.home.items[-1].gift.id == "new_fruit", "and comes in later: %s" % [news])
	Visits.take_read(ben, pal, copy())
	check(pal.acts.is_empty(), "once")
	content.plants.erase("new_fruit")
