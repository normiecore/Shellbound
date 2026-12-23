extends SceneTree
## Four phones in one room, without phones or Apple: hosting, visiting, gifts, bad lines, leaving and coming back.
##   godot --headless --path game -s res://tests/friends_test.gd

var failures := PackedStringArray()
var phones := {}
var wire: Array = []  ## {at, from, to, text}
var now := 0.0
var lag := 0.12
var cut := {}  ## Phones nobody can hear, and who hear nobody.
var asleep := {}  ## Phones whose game is in the background. What is sent to them waits.
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 5
	for test: String in ["pack", "visit", "gifts_once", "too_many", "drop", "host_goes", "comes_back", "early_words", "other_version", "big_home",
			"told", "presents", "private", "tidy", "parcels", "together",
			"nap", "long_nap", "host_naps", "line_blinks", "goodnight_with_present", "late_words"]:
		phones.clear()
		wire.clear()
		cut.clear()
		asleep.clear()
		lag = 0.12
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
		var due := wire.filter(func(w: Dictionary) -> bool: return w.at <= now and not asleep.has(w.to))
		wire = wire.filter(func(w: Dictionary) -> bool: return w.at > now or asleep.has(w.to))
		for w: Dictionary in due:
			if phones.has(w.to) and not cut.has(w.to) and not cut.has(w.from):
				phones[w.to].party.hear(w.from, w.text)
		for id: String in phones:
			if not asleep.has(id):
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


# --- What visits are made of --------------------------------------------------------------------------------------


func a_sim() -> Sim:
	var sim := Sim.new(Content.new())
	sim.resume(old_home(), 1766400000.0)
	return sim


## Anything the game passes on arrives once with each, or only with whoever it was for.
func test_told() -> void:
	phone("ann", true)
	phone("bob")
	phone("cat")
	var heard := {"ann": [], "bob": [], "cat": []}
	for id: String in phones:
		phones[id].party.told.connect(func(who: String, what: String, with: Dictionary) -> void: heard[id].append([who, what, with.get("id")]))
	phones.ann.party.me = {"name": "n_fern"}
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	check(phones.bob.party.people.ann.me.get("name") == "n_fern", "the card comes with the hello")
	phones.bob.party.tell("gesture", {"id": "wave"})
	phones.cat.party.tell("hand", {"id": "x"}, "bob")
	phones.ann.party.change_me({"name": "n_wren"})
	run(1.0)
	check(heard.ann == [["bob", "gesture", "wave"]], "Ann hears one wave: %s" % [heard.ann])
	check(heard.bob == [["cat", "hand", "x"]], "a hand is offered to one person: %s" % [heard.bob])
	check(heard.cat == [["bob", "gesture", "wave"]], "Cat hears one wave: %s" % [heard.cat])
	check(phones.cat.party.people.ann.me.name == "n_wren", "a new name reaches everybody")
	for junk: String in ["", "[]", "{", "7", '{"k":"x"}', '{"k":"x","x":3,"w":[]}', '{"k":"present"}', '{"k":"present","n":1,"gift":"x"}', '{"k":"me","me":4}', '{"k":"got","n":99}', '{"k":"walk"}', '{"k":"walk","tile":[1]}']:
		phones.ann.party.hear("bob", junk)
	check(heard.ann.size() == 1 and phones.ann.party.people.size() == 2, "nonsense changes nothing")


## A present on a slow line is taken once, and the giver hears so once.
func test_presents() -> void:
	phone("ann", true)
	phone("bob")
	meet("ann", "bob")
	run(2.0)
	var taken := []
	var answers := []
	phones.ann.party.take = func(who: String, gift: Dictionary, _with: Dictionary) -> bool:
		taken.append([who, gift.id])
		return gift.id != "too_big"
	phones.bob.party.present_answered.connect(func(n: int, ok: bool) -> void: answers.append([n, ok]))
	lag = 4.0
	var first: int = phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
	var second: int = phones.bob.party.present("ann", {"kind": "stored", "id": "too_big"})
	run(20.0)
	lag = 0.12
	run(10.0)
	check(taken == [["bob", "ginger"], ["bob", "too_big"]], "each is taken once: %s" % [taken])
	check(answers.size() == 2 and [first, true] in answers and [second, false] in answers, "and answered once: %s" % [answers])


## Nothing a player has typed is in the home friends get.
func test_private() -> void:
	var sim := a_sim()
	sim.state.crab.name = "Typed One"
	sim.state.save_id = "who-i-am"
	sim.state.bag.gifts["ginger"] = 4
	sim.crabs.data.mine.append({"uid": 1, "kind": "biscuit", "glaze": 0, "name": "Typed Two", "age": "little", "shell": "", "shared": 0, "out": true})
	var out := JSON.stringify(Friends.for_friends(sim.state))
	for secret: String in ["Typed One", "Typed Two", "who-i-am", "ginger\":4"]:
		check(not secret in out, secret + " stays at home")
	check(sim.state.crab.name == "Typed One" and int(sim.state.bag.gifts.ginger) == 4, "and the home itself is as it was")
	check(Friends.for_friends(sim.state).home.items.size() == sim.state.home.items.size(), "all that stands there can be seen")


## Cards from other phones hold only what this phone knows.
func test_tidy() -> void:
	var sim := a_sim()
	for bad: Variant in [null, 3, "x", [], {"worn": 4, "crab": []}, {"worn": {"head": {"id": "nothing"}, "body": 5}, "crab": {"kind": "dragon"}}]:
		var card := Friends.tidy_card(bad, sim)
		check(card.worn.is_empty() and card.crab.is_empty(), "%s is nobody in particular" % [bad])
	check(Friends.tidy_card({"name": "Rude Word"}, sim).name == "Rude Word" and Friends.name_of("Rude Word") != "Rude Word", "a name that isn't in the list is never shown")
	check(Friends.phrase("Rude Word") == "" and not Friends.is_gesture("Rude Word"), "nor words, nor gestures")
	check(Friends.tidy_names(["n_fern", "Rude Word", 4, "n_wren"]) == ["n_fern", "n_wren"], "nor names on what was built")
	check(Friends.tidy_crab({"kind": "moss", "age": "grand", "shell": "gold", "glaze": 99, "name": "Rude Word"}, sim).name == "", "nor a crab's name")
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/friends.json")).words
	var used := RegEx.create_from_string("[\\s.(]say\\(\"(\\w+)\"[,)]")
	for file: String in ["friends/together.gd", "friends/away.gd", "friends/door.gd", "friends/neighbours.gd", "core/visits.gd", "play/satchel.gd"]:
		for hit: RegExMatch in used.search_all(FileAccess.get_file_as_string("res://" + file)):
			check(words.has(hit.get_string(1)), "%s says %s" % [file, hit.get_string(1)])
	for why: String in ["left", "dropped", "full", "version", "unreadable"]:
		check(words.has("over_" + why), "a visit that ends says why: " + why)
	check(Friends.gestures().size() == 10 and Friends.phrases().size() == 20 and Friends.builds().size() == 4, "ten gestures, twenty phrases, four things to build")


func test_parcels() -> void:
	var sim := a_sim()
	var gift := {"kind": "gift", "id": "ginger"}
	var had := Friends.held(sim, gift)
	var item := Friends.leave_parcel(sim, gift, Vector2i(3, 3), "n_wren", 1766400000.0)
	check(not item.is_empty() and Friends.held(sim, gift) == had, "a parcel waits to be opened")
	var state := SaveFile.decode(SaveFile.encode(sim.state))
	var later := Sim.new(Content.new())
	later.resume(state, 1766500000.0)
	item = later.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)[0]
	check(Friends.open_parcel(later, item).id == "ginger" and Friends.held(later, gift) == had + 1, "also after closing the game")
	check(Friends.open_parcel(later, item).is_empty() and Friends.held(later, gift) == had + 1, "and is opened once")
	for i in 40:
		Friends.leave_parcel(sim, gift, Vector2i(3, 3), "n_wren", 1766400000.0)
	check(sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL).size() <= Friends.MOST_PARCELS, "a home is never buried in them")
	for bad: Variant in [null, {}, {"kind": "gift", "id": "gold"}, {"kind": "stored", "id": "parcel"}, {"kind": "coat", "id": "x"}, {"kind": "gift", "id": 4}]:
		check(not Friends.can_be_given(sim.content, bad), "%s is no present" % [bad])


func test_together() -> void:
	for b: Dictionary in Friends.builds():
		var sim := a_sim()
		var tile: Variant = Friends.room_for(sim, b.id, Vector2i(3, 3))
		check(tile != null, "an old home has room for a " + b.id)
		if tile == null:
			continue
		var site := Friends.new_site(b.id, tile)
		for i in 50:
			Friends.help(site, "ann")
		check(not Friends.is_done(site), b.id + " can't be finished alone")
		check(Friends.help(site, "bob") and Friends.is_done(site) and not Friends.help(site, "bob"), "a friend finishes it")
		var made := Friends.finish(sim, site, ["n_fern", "n_wren", "Rude Word"], 1766400000.0)
		check(made.by == ["n_fern", "n_wren"] and made in sim.state.home.items, b.id + " stands there with their names")
		var again := Sim.new(Content.new())
		again.resume(SaveFile.decode(SaveFile.encode(sim.state)), 1766500000.0)
		check(again.state.home.items.any(func(i: Dictionary) -> bool: return i.id == b.id and i.get("by", []).size() == 2), "also after closing the game")


# --- Vanishing, sleeping and leaving in the middle ----------------------------------------------------------------


## Gives everybody a satchel with one ginger in it, which goes from hand to hand as it does in the game.
func satchels() -> Dictionary:
	var has := {}
	for id: String in phones:
		has[id] = 1
		var p: Party = phones[id].party
		p.take = func(_from: String, _gift: Dictionary, _with: Dictionary) -> bool:
			has[id] += 1
			return true
		p.present_answered.connect(func(_n: int, ok: bool) -> void: has[id] -= int(ok))
		if p.has_signal("arrived_after_all"):
			p.connect("arrived_after_all", func(_to: String, _gift: Dictionary, _with: Dictionary) -> void: has[id] -= 1)
	return has


func three_at_anns() -> Dictionary:
	phone("ann", true)
	phone("bob")
	phone("cat")
	meet("ann", "bob")
	meet("ann", "cat")
	meet("bob", "cat")
	run(2.0)
	return satchels()


func see_each_other(who: Array) -> void:
	for a: String in who:
		for b: String in who:
			check(a == b or phones[a].party.people.has(b) and phones[a].party.people[b].greeted, "%s sees %s" % [a, b])


func nap(who: String, seconds: float, knows := true) -> void:
	asleep[who] = true
	run(seconds)
	asleep.erase(who)
	phones[who].party.woke.callv([seconds] if knows and phones[who].party.woke.get_argument_count() else [])


## A short sleep is a short silence, whoever it is and whatever was on its way.
func test_nap() -> void:
	for sleeper: String in ["bob", "ann"]:
		for seconds: float in [5.0, 20.0]:
			phones.clear()
			wire.clear()
			var has := three_at_anns()
			phones.ann.party.present("bob", {"kind": "gift", "id": "ginger"})
			phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
			nap(sleeper, seconds)
			run(5.0)
			see_each_other(["ann", "bob", "cat"])
			check(has == {"ann": 1, "bob": 1, "cat": 1}, "each has the other's ginger after %s slept %d s: %s" % [sleeper, seconds, has])
			check(phones.bob.went.is_empty() and phones.bob.over == "" and phones.ann.went.is_empty(), "and nobody was thought to have gone")


## The others have let go of whoever sleeps for a minute. On waking they are either properly out or properly back in,
## never standing in a home where nobody can see them, and a present for them is in one satchel only.
func test_long_nap() -> void:
	for knows: bool in [true, false]:  # Whether their phone can tell how long it was.
		phones.clear()
		wire.clear()
		var has := three_at_anns()
		phones.ann.party.present("bob", {"kind": "gift", "id": "ginger"})
		nap("bob", 60.0, knows)
		run(8.0)
		check(has.ann + has.bob + has.cat == 3, "no ginger is lost or doubled: %s" % [has])
		if knows:
			check(phones.bob.over == "dropped", "Bob goes home at once")
			see_each_other(["ann", "cat"])
		else:
			see_each_other(["ann", "bob", "cat"])


func test_host_naps() -> void:
	for seconds: float in [23.0, 60.0]:
		phones.clear()
		wire.clear()
		var has := three_at_anns()
		phones.bob.party.present("ann", {"kind": "gift", "id": "ginger"})
		phones.ann.party.present("cat", {"kind": "gift", "id": "ginger"})
		asleep.ann = true  # At once, so neither has been answered.
		nap("ann", seconds)
		run(8.0)
		check(has.ann + has.bob + has.cat == 3, "no ginger is lost or doubled while Ann sleeps %d s: %s" % [seconds, has])
		if seconds > 30.0:
			check(phones.bob.over == "dropped" and phones.cat.over == "dropped" and phones.ann.party.people.values().all(func(p: Dictionary) -> bool: return not p.greeted), "everybody is home, and Ann is by herself")
		else:
			see_each_other(["ann", "bob", "cat"])


## Apple says somebody left who never did, and then that they joined, or says so twice.
func test_line_blinks() -> void:
	three_at_anns()
	phones.ann.party.lost("bob")
	phones.cat.party.lost("bob")
	run(1.0)
	for i in 2:
		phones.ann.party.met("bob", "bob")
		phones.cat.party.met("bob", "bob")
	run(3.0)
	see_each_other(["ann", "bob", "cat"])
	phones.ann.party.lost("bob")  # And without ever saying that he joined again.
	run(3.0)
	see_each_other(["ann", "bob", "cat"])
	check(wire.size() < 40, "and they don't go on greeting each other for ever: %d on the way" % wire.size())
	phones.bob.party.leave()
	run(1.0)
	phones.ann.party.lost("bob")
	run(30.0)
	check(phones.ann.party.people.keys() == ["cat"] and phones.ann.went[-1] == ["bob", "left"], "whoever says goodbye has gone, once: %s" % [phones.ann.went])


## The last words overtake the answer to a present.
func test_goodnight_with_present() -> void:
	for giver: String in ["ann", "bob"]:
		phones.clear()
		wire.clear()
		var has := three_at_anns()
		lag = 0.5
		phones[giver].party.present("bob" if giver == "ann" else "ann", {"kind": "gift", "id": "ginger"})
		run(0.1)
		phones[giver].party.leave()
		run(3.0)
		lag = 0.12
		check(has.ann + has.bob + has.cat == 3, "no ginger is lost or doubled when %s leaves: %s" % [giver, has])


## Words that were still on their way when somebody left don't bring them back.
func test_late_words() -> void:
	three_at_anns()
	phones.ann.party.lost("bob")
	phones.ann.party.hear("bob", JSON.stringify({"k": "bye"}))
	phones.ann.party.hear("bob", JSON.stringify({"k": "here", "tile": [1, 1], "t": 0}))
	check(not phones.ann.party.people.has("bob"), "Bob said goodbye")
	phones.bob.party.lost("ann")
	check(phones.bob.over == "dropped" and phones.bob.went.size() == 2, "a guest who loses the host goes home")
