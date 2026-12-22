extends SceneTree
## Four phones in one room, without phones or Apple: hosting, visiting, gifts, bad lines, leaving and coming back.
##   godot --headless --path game -s res://tests/friends_test.gd

var failures := PackedStringArray()
var phones := {}
var wire: Array = []  ## {at, from, to, text}
var now := 0.0
var lag := 0.12
var cut := {}  ## Phones nobody can hear, and who hear nobody.
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 5
	for test: String in ["pack", "visit", "gifts_once", "too_many", "drop", "host_goes", "comes_back", "early_words", "other_version", "big_home"]:
		phones.clear()
		wire.clear()
		cut.clear()
		var before := failures.size()
		call("test_" + test)
		print(("ok      " if failures.size() == before else "FAILED  ") + test)
	for f in failures:
		printerr("FAILED: " + f)
	quit(0 if failures.is_empty() else 1)


func check(good: bool, what: String) -> void:
	if not good:
		failures.append(what)


func old_home() -> Dictionary:
	return SaveFile.decode(FileAccess.get_file_as_string("res://tests/home_20261222.json"))


func phone(id: String, hosting := false) -> Dictionary:
	var p := Party.new()
	var d := {"party": p, "came": [], "went": [], "over": "", "things": [], "kept": 0, "moves": {}, "said": []}
	phones[id] = d
	p.post = func(to: String, sure: bool, text: String) -> void:
		for other: String in (phones.keys() if to == "" else [to]):
			if other == id or (not sure and rng.randf() < 0.3):  # Three in ten of the unsure ones go missing.
				continue
			wire.append({"at": now + lag * rng.randf_range(0.5, 1.5) if not sure else now + lag, "from": id, "to": other, "text": text})
	p.person_came.connect(func(who: String) -> void: d.came.append(who))
	p.person_went.connect(func(who: String, why: String) -> void: d.went.append([who, why]))
	p.over.connect(func(why: String) -> void: d.over = why)
	p.thing_came.connect(func(thing: Dictionary, _f: String) -> void: d.things.append(int(thing.uid)))
	p.gift_kept.connect(func(_n: int) -> void: d.kept += 1)
	p.person_moved.connect(func(who: String, tile: Vector2i, _j: bool) -> void: d.moves[who] = tile)
	p.person_said.connect(func(who: String, line: int) -> void: d.said.append([who, line]))
	if hosting:
		p.open_home(old_home())
		p.place = func(what: String, tile: Vector2i) -> Dictionary:
			var uid := int(p.home.home.next_uid)
			p.home.home.next_uid = uid + 1
			var thing := {"id": what, "uid": uid, "tile": [tile.x, tile.y], "turn": 0, "placed_utc": 1766400000.0}
			p.home.home.items.append(thing)
			return thing
	return d


func meet(a: String, b: String) -> void:
	phones[a].party.met(b, b)
	phones[b].party.met(a, a)


func run(seconds: float) -> void:
	var end := now + seconds
	while now < end:
		now += 0.05
		var due := wire.filter(func(w: Dictionary) -> bool: return w.at <= now)
		wire = wire.filter(func(w: Dictionary) -> bool: return w.at > now)
		for w: Dictionary in due:
			if phones.has(w.to) and not cut.has(w.to) and not cut.has(w.from):
				phones[w.to].party.hear(w.from, w.text)
		for id: String in phones:
			phones[id].party.step(0.05)


func things(id: String) -> int:
	return phones[id].party.home.home.items.size()


func test_pack() -> void:
	var home := old_home()
	check(SaveFile.encode(Party.unpack(Party.pack(home))) == SaveFile.encode(home), "a home is the same after the trip")
	check(Party.unpack("").is_empty() and Party.unpack("9:rubbish").is_empty() and Party.unpack("99999999:AAAA").is_empty(), "rubbish is refused")
	check(Party.for_friends(home).crab.name == "" and home.crab.name != "", "typed names stay at home")


func test_visit() -> void:
	phone("ann", true)
	for id: String in ["bob", "cat", "dan"]:
		phone(id)
	for pair: Array in [["ann", "bob"], ["ann", "cat"], ["bob", "cat"], ["ann", "dan"], ["bob", "dan"], ["cat", "dan"]]:
		meet(pair[0], pair[1])
	run(3.0)
	for id: String in ["bob", "cat", "dan"]:
		check(phones[id].party.home.get("home", {}).get("items", []).size() == things("ann"), id + " sees the home")
		check(phones[id].party.host == "ann" and phones[id].came.size() == 3, id + " sees three others")
	phones.bob.party.walk(Vector2i(3, 2))
	phones.cat.party.say(2)
	run(1.0)
	for id: String in ["ann", "cat", "dan"]:
		check(phones[id].moves.get("bob") == Vector2i(3, 2), id + " saw bob walk")
	check(phones.ann.said == [["cat", 2]], "ann heard cat")
	check(phones.ann.party.people.bob.trip >= 0.0, "the trip is timed")


func test_gifts_once() -> void:
	phone("ann", true)
	phone("bob")
	phone("cat")
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	var before := things("ann")
	lag = 4.0  # Slower than the giver's patience, so every gift is sent more than once.
	phones.bob.party.give("lantern", Vector2i(1, 1))
	phones.cat.party.give("pot", Vector2i(2, 1))
	phones.ann.party.give("pot", Vector2i(3, 1))
	run(20.0)
	lag = 0.12
	run(10.0)
	for id: String in phones:
		check(things(id) == before + 3, "%s has %d new things, not 3" % [id, things(id) - before])
		check(phones[id].things.size() == 3 and phones[id].kept == 1, id + " was told once")
	check(phones.bob.party.gifts_waiting() == 0, "bob has his receipt")


func test_too_many() -> void:
	phone("ann", true)
	for id: String in ["bob", "cat", "dan", "eve"]:
		phone(id)
		meet("ann", id)
		run(1.0)
	check(phones.eve.over == "full", "the fifth is told the home is full")
	check(phones.dan.over == "" and phones.ann.came.size() == 3, "the others stay")


func test_drop() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	cut.bob = true
	run(6.0)
	check(phones.ann.party.is_quiet("bob") and phones.ann.went.is_empty(), "a short silence only looks far away")
	cut.clear()
	run(3.0)
	check(not phones.ann.party.is_quiet("bob") and phones.bob.over == "", "and it mends itself")
	phones.bob.party.give("pot", Vector2i(1, 1))
	cut.bob = true
	run(8.0)
	cut.clear()
	run(5.0)
	check(phones.bob.kept == 1 and phones.ann.things.size() == 1, "a gift sent into the silence still arrives")
	cut.bob = true
	run(27.0)
	check(phones.ann.went == [["bob", "dropped"]], "a long silence counts as leaving")
	check(phones.bob.over == "dropped" and things("bob") == things("ann"), "the guest keeps the copy")


func test_host_goes() -> void:
	phone("ann", true)
	phone("bob")
	phone("cat")
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	phones.ann.party.leave()
	run(1.0)
	check(phones.bob.over == "left" and phones.cat.over == "left", "goodnight ends the visit for everyone")
	check(phones.bob.party.people.is_empty() and phones.bob.went.size() == 2, "and everyone goes")


func test_comes_back() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	phones.bob.party.give("pot", Vector2i(1, 1))
	run(2.0)
	phone("bob")  # The app was closed and opened again before anyone noticed.
	phones.bob.party.met("ann", "ann")
	run(3.0)
	check(phones.bob.party.home.get("home", {}).get("items", []).size() == things("ann"), "whoever comes back gets the home again")
	phones.bob.party.give("lantern", Vector2i(2, 1))
	run(2.0)
	check(phones.ann.things.size() == 2 and phones.bob.kept == 1, "and can give again")


func test_early_words() -> void:
	phone("ann", true)
	phone("bob")
	phones.ann.party.met("bob", "Bob")
	run(1.0)
	phones.bob.party.met("ann", "Ann")
	run(1.0)
	check(phones.bob.party.home.has("home") and phones.bob.party.people.ann.name == "Ann", "words that come before the meeting are not lost")


func test_other_version() -> void:
	phone("bob")
	phones.bob.party.met("ann", "Ann")
	phones.bob.party.hear("ann", JSON.stringify({"k": "hello", "v": 99, "host": true, "s": 1}))
	check(phones.bob.over == "version", "a home from a different version is turned down kindly")


func test_big_home() -> void:
	phone("ann", true)
	var home: Dictionary = phones.ann.party.home
	for i in 1500:
		home.home.items.append({"id": "pot", "uid": 1000 + i, "tile": [rng.randi() % 50, rng.randi() % 50], "turn": rng.randi() % 4, "placed_utc": 1766400000.0 + rng.randi() % 90000})
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	check(things("bob") == things("ann"), "a very full home arrives whole")
	print("        %d things travel as %.0f KB" % [things("ann"), Party.pack(home).length() / 1024.0])
