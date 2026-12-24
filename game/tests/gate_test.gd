extends "res://tests/together_test.gd"
## Who may come in, and what a stranger learns who isn't let in. First the gate by itself, then whole games: two homes
## that share a number at Apple, somebody who comes by invite, and one more than there is room for.

const CODE := "K7QF2MW2"


func _initialize() -> void:
	codes()
	proofs()
	attacks()
	losses()
	old_builds()
	if not failures.is_empty():
		finish("Gate test")
		return
	await set_up(["ann", "ben", "cat"])
	doorman.on = false
	await play([stranger, by_invite, sent_home, turned_away, one_too_many, long_look])
	finish("Gate test")


# --- By itself ----------------------------------------------------------------------------------------------------


## Two or more gates that hear each other. `lost` says which messages fall.
class Lane:
	var gates := {}
	var said := []  ## [from, to, text]
	var let := []
	var kind := true  ## Whether hosts let in everybody who knocks.
	var no := {}
	var lost := func(_n: int) -> bool: return false
	var _queue := []

	func add(id: String, host: bool, code: String) -> Gate:
		var g := Gate.new()
		g.post = func(to: String, _sure: bool, text: String) -> void:
			said.append([id, to, text])
			if not lost.call(said.size()):
				_queue.append([id, to, text])
		g.let_in.connect(func(who: String, _name: String) -> void: let.append(id + " lets in " + who))
		g.sent_home.connect(func(who: String) -> void: let.erase(id + " lets in " + who))
		g.knocked.connect(func(who: String, _name: String) -> void:
			if kind:
				g.open(who))
		g.refused.connect(func(why: String) -> void: no[id] = why)
		g.begin(host, code)
		gates[id] = g
		return g

	func meet() -> void:
		for a: String in gates:
			for b: String in gates:
				if a != b:
					gates[a].met(b, "Name of " + b)
		run()

	func run(seconds := 0.0) -> void:
		var left := seconds
		while not _queue.is_empty() or left > 0.0:
			while not _queue.is_empty():
				var m: Array = _queue.pop_front()
				if gates.has(m[1]):
					gates[m[1]].hear(m[0], m[2])
			left -= 0.5
			for g: Gate in gates.values():
				g.step(0.5 if left > 0.0 else 0.0)


func codes() -> void:
	var had := {}
	var groups := {}
	for i in 3000:
		var code := Gate.new_code()
		had[code] = true
		groups[Gate.group_of(code)] = true
		check(code.length() == 8 and Gate.read_code(code) == code and Gate.read_code(" " + Gate.written(code).to_lower()) == code, "a code can be read back: " + code)
		check(Gate.group_of(code) >= 100000 and Gate.group_of(code) < 1 << 31, "Apple's number fits")
	check(had.size() == 3000 and groups.size() >= 2999, "none comes twice")
	check(Gate.read_code(CODE) == CODE, "the one in the hint is a real one")
	var slips := 0
	for i in 8:
		for c in Visits.LETTERS:
			if c != CODE[i] and Gate.read_code(CODE.left(i) + c + CODE.substr(i + 1)) != "":
				slips += 1
	check(slips == 0, "one wrong letter is always noticed")
	for bad: String in ["", "1234", "123 456", Visits.new_code(), "K7QF 2MW", "K7QF-2MW!"]:
		check(Gate.read_code(bad) == "", "not a code: " + bad)


func proofs() -> void:
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	lane.add("ben", false, CODE)
	lane.add("cat", false, CODE)
	lane.meet()
	check(lane.let.size() == 6, "everybody with the code knows everybody: %s" % [lane.let])
	check(not lane.said.any(func(m: Array) -> bool: return CODE in m[2] and m[0] != "ann"), "and no guest says it")
	# The host has the last word, also when somebody knows the code.
	lane = Lane.new()
	lane.kind = false
	host = lane.add("ann", true, CODE)
	var ben := lane.add("ben", false, CODE)
	var cat := lane.add("cat", false, CODE)
	lane.meet()
	lane.run(30.0)
	check(lane.let.is_empty() and host.is_waiting("ben") and ben.is_expected() and cat.is_expected(), "with the code they may knock, and are told that the host has been asked: %s" % [lane.let])
	check(not lane.said.any(func(m: Array) -> bool: return CODE in m[2] or m[0] == "ann" and "pass" in m[2] or "key" in m[2]), "and learn nothing before that, not even whether the code is right")
	host.open("ben")
	lane.run(30.0)
	check(host.knows("ben") and ben.knows("ann") and not ben.knows("cat") and not cat.knows("ben") and not host.knows("cat"), "one who is in isn't shown to one who waits")
	host.open("cat")
	lane.run(10.0)
	check(lane.let.size() == 6, "until they are both in: %s" % [lane.let])
	host.send_home("cat")
	lane.run(1.0)
	check(not host.knows("cat") and not ben.knows("cat") and host.knows("ben") and ben.knows("ann"), "whoever is sent home is out of everybody's sight")
	cat.begin(false, CODE)
	host.gone("cat")
	ben.gone("cat")
	lane.meet()
	lane.run(30.0)
	check(not host.knows("cat") and not ben.knows("cat") and not cat.knows("ann") and not host.is_waiting("cat") and lane.no.get("cat") == "no", "and can't knock again, though they have the code")
	var dee := lane.add("dee", false, CODE)
	lane.meet()
	host.open("dee")
	lane.run(20.0)
	check(ben.knows("dee") and dee.knows("ben") and not dee.knows("cat"), "somebody who comes later meets the others")
	# Two homes with one number.
	lane = Lane.new()
	host = lane.add("ann", true, CODE)
	lane.add("ben", false, "BBBBBBB" + Visits._last_letter("BBBBBBB"))
	lane.meet()
	check(lane.let.is_empty() and lane.no == {"ben": "not_found"}, "another code isn't let in, and looks on: %s %s" % [lane.let, lane.no])
	check(not lane.said.any(func(m: Array) -> bool: return CODE in m[2] or "Name" in m[2]), "and is told nothing")
	# Two who both keep the home. Each says so, and a guest is somebody else.
	lane = Lane.new()
	lane.add("ann", true, CODE)
	lane.add("dee", true, CODE)
	lane.meet()
	lane.run(20.0)
	check(lane.let.is_empty(), "a home's own proof is for its guests: %s" % [lane.let])
	# Every number is for one person.
	for hosting: bool in [true, false]:
		lane = Lane.new()
		var one := lane.add("ann", hosting, CODE)
		one.met("ben", "Ben")
		one.met("cat", "Cat")
		var before := lane.said.size()
		one.hear("ben", "@" + JSON.stringify({"k": "who", "v": Gate.VERSION, "n": one.people.cat.mine, "host": not hosting, "asked": false}))
		check(lane.said.size() == before, "only a number of their own is answered")
	# By invite.
	lane = Lane.new()
	host = lane.add("ann", true, CODE)
	lane.add("ben", false, CODE)
	lane.add("cat", false, "")
	lane.kind = false
	lane.meet()
	host.open("ben")
	lane.run()
	check(host.is_waiting("cat") and not host.knows("cat") and not lane.gates.ben.knows("cat"), "whoever was asked over waits")
	lane.run(20.0)
	check(not host.knows("cat"), "for as long as it takes")
	host.open("cat")
	lane.run(20.0)
	check(host.knows("cat") and lane.gates.cat.knows("ann") and lane.gates.ben.knows("cat") and lane.gates.cat.knows("ben"), "then everybody knows them")


func attacks() -> void:
	# Eve says back whatever she hears, and says she was asked over.
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	host.met("eve", "Eve")
	for i in 5:
		for m: Array in lane.said.duplicate():
			host.hear("eve", m[2])
			var back: Dictionary = JSON.parse_string(m[2].substr(1))
			for with: Dictionary in [{"n": "0".repeat(32)}, {"to": host.people.eve.mine}, {"k": "pass", "to": host.people.eve.mine}, {"k": "who", "asked": false}, {"k": "in", "code": CODE}]:
				host.hear("eve", "@" + JSON.stringify(back.merged(with, true)))
		host.step(5.0)
	check(not host.knows("eve"), "saying things back opens nothing")
	for junk: Variant in ["@", "@{", "@[]", "@null", "@{\"k\":5}", "@{\"k\":\"who\"}", "@{\"k\":\"pass\",\"p\":{},\"to\":[],\"n\":3}", "@" + "[".repeat(5000), "{\"k\":\"hello\"}", ""]:
		host.hear("eve", junk)
		host.hear("nobody", junk)
	check(not host.knows("eve") and host.people.size() <= 2, "nor does nonsense")
	var before := lane.said.size()
	for i in 500:
		host.hear("eve", "@" + JSON.stringify({"k": "who", "v": Gate.VERSION, "n": "1".repeat(32), "host": false, "asked": false}))
	check(lane.said.size() - before <= 21, "and nobody can keep the phone busy: %d" % (lane.said.size() - before))
	for i in 100:
		host.hear("eve%d" % i, "@" + JSON.stringify({"k": "who", "v": Gate.VERSION, "n": "1".repeat(32), "host": false, "asked": true}))
	check(host.people.size() <= Gate.MOST_PEOPLE, "or fill it")
	# Eve stands between a guest who knows the code and the host, and hands on what each says to the other.
	lane = Lane.new()
	lane.kind = false
	host = lane.add("ann", true, CODE)
	var guest := lane.add("ben", false, CODE)
	host.met("eve", "Eve")
	guest.met("eve", "Eve")
	for i in 40:
		for m: Array in lane.said.slice(-6):
			(guest if m[0] == "ann" else host).hear("eve", m[2])
		host.step(1.0)
		guest.step(1.0)
	check(not host.knows("eve") and not guest.knows("eve"), "handing things on opens nothing by itself")
	check(host.is_waiting("eve"), "the host is asked, and sees Eve's own name")
	# A guest isn't turned away by anybody once they are in.
	lane = Lane.new()
	lane.add("ann", true, CODE)
	var ben := lane.add("ben", false, CODE)
	lane.meet()
	ben.met("eve", "Eve")
	for k: String in ["no", "full", "in", "out", "wait"]:
		ben.hear("eve", "@" + JSON.stringify({"k": k, "code": "BBBBBBB", "key": "0".repeat(32), "id": "ann"}))
	check(lane.no.is_empty() and ben.code == CODE and ben.knows("ann") and not ben.knows("eve") and ben._key != "0".repeat(32), "a stranger can't end somebody's visit")


func losses() -> void:
	for every in [2, 3, 5]:
		for asked: bool in [false, true]:
			var lane := Lane.new()
			var rng := RandomNumberGenerator.new()
			rng.seed = every
			lane.lost = func(_n: int) -> bool: return rng.randi() % every == 0
			var host := lane.add("ann", true, CODE)
			lane.add("ben", false, "" if asked else CODE)
			lane.meet()
			lane.run(10.0)
			for i in 25:
				host.open("ben")
				lane.run(8.0)
			check(host.knows("ben") and lane.gates.ben.knows("ann"), "they meet although one in %d is lost (asked: %s)" % [every, asked])


func old_builds() -> void:
	var lane := Lane.new()
	var host := lane.add("ann", true, CODE)
	host.met("old", "Old")
	host.hear("old", JSON.stringify({"k": "hello", "v": 3.0, "host": false}))
	var told: Array = lane.said.filter(func(m: Array) -> bool: return not Gate.is_for_me(m[2]))
	check(told.size() == 1 and JSON.parse_string(told[0][2]) == {"k": "hello", "v": float(Party.VERSION), "host": true}, "an older game hears that the versions differ, and no more")
	var guest := lane.add("ben", false, CODE)
	guest.met("old", "Old")
	guest.hear("old", JSON.stringify({"k": "hello", "v": 3.0, "host": true}))
	check(lane.no.get("ben") == "version", "and so do we")


# --- Whole games --------------------------------------------------------------------------------------------------


func door(who: String) -> Door:
	return phones[who].main.together.door


func open_up(who: String) -> void:
	door(who).open_home()
	await until(func() -> bool: return phones[who].main.together.hosting(), who + "'s home is open")
	door(who)._look()


func home(who: String) -> void:
	phones[who].main.together.stop()
	await until(func() -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME and not phones[who].main.together.away.on() and not phones[who].main.together._turning and wire.rooms.get(who, "") == "", who + " is home", 30.0)
	phones[who].main.hud.close()


func is_at(who: String, host: String) -> bool:
	var there: Together = phones[who].main.together
	return phones[who].main.mode == phones[who].main.Mode.VISITING and there.party != null and there.party.host == host and company(host).people.has(who)


func accept(who: String, host: String) -> void:
	phones[who].apple.happened.emit({"e": "accepted", "name": "Real Name"})
	wire.leave(who)
	wire.enter(who, str(Gate.group_of(door(host).code)))


## Cat types a code that Apple can't tell from Ann's.
func stranger() -> void:
	for who: String in ["ann", "ben", "cat"]:
		phones[who].sim.state.friends.name = {"ann": "n_fern", "ben": "n_wren", "cat": "n_pip"}[who]
	await open_up("ann")
	wire.log.clear()
	phones.cat.main.together.visit("BBBBBBB" + Visits._last_letter("BBBBBBB"))
	await until(func() -> bool: return wire.rooms.get("cat", "") != "", "Cat looks")
	wire.leave("cat")
	wire.enter("cat", wire.rooms.ann)
	await until(func() -> bool: return wire.rooms.get("cat", "") != wire.rooms.ann, "she lets go again, and her place is free")
	check(not wire.log.is_empty() and wire.log.all(func(t: String) -> bool: return Gate.is_for_me(t) and t.length() < Gate.LONGEST), "nothing of anybody's was sent: %s" % [wire.log.filter(func(t: String) -> bool: return not Gate.is_for_me(t)).map(func(t: String) -> String: return t.left(80))])
	check(phones.ann.main.together.party.people.is_empty() and phones.cat.main.together.party.people.is_empty(), "and neither game was told of the other")
	await until(func() -> bool: return wire.rooms.get("cat", "") == str(Gate.group_of("BBBBBBB" + Visits._last_letter("BBBBBBB"))), "she looks on for her own friend")
	await press("cat", "Stop looking")
	await home("cat")
	phones.cat.main.together.visit(door("ann").code)
	await until(func() -> bool: return button("ann", "Let them in") != null, "with the right code Ann is asked about her")
	await until(func() -> bool: return phones.cat.main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("You're at the door")), "and she is told so")
	await picture("cat", "at_door")
	await fits("cat", "the page at the door")
	await wait(Door.LOOK_AGAIN + 3.0)
	check(button("ann", "Let them in") != null and not is_at("cat", "ann"), "she waits for as long as Ann takes")
	await press("ann", "Let them in")
	await until(func() -> bool: return is_at("cat", "ann"), "then she is there", 30.0)


func by_invite() -> void:
	phones.ann.main.together.open_page()
	accept("ben", "ann")
	await until(func() -> bool: return button("ann", "Let them in") != null, "Ann is asked about Ben")
	await picture("ann", "knock")
	await fits("ann", "the question at the door")
	check(not phones.ben.main.together.away.on() and not company("cat").people.has("ben"), "and he waits outside")
	await press("ann", "Let them in")
	await until(func() -> bool: return is_at("ben", "ann") and company("cat").people.has("ben") and company("ben").people.has("cat"), "then he is there, and Cat sees him too", 30.0)


func sent_home() -> void:
	phones.ann.main.together.open_page()
	await picture("ann", "hosting_two")
	await fits("ann", "the page with two friends here")
	await press("ann", "Send somebody home")
	await picture("ann", "who_goes")
	await fits("ann", "who should go")
	await press("ann", phones.ann.main.together.called("ben"))
	await picture("ann", "send_home")
	await fits("ann", "the question before that")
	await press("ann", "Send them home")
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME and not phones.ben.main.together._turning, "Ben is home", 30.0)
	check("said goodnight" in phones.ben.main.hud.toast_text(), "in kind words: " + phones.ben.main.hud.toast_text())
	await until(func() -> bool: return not company("cat").people.has("ben") and not company("ann").people.has("ben"), "and nobody sees him any more")
	check(is_at("cat", "ann"), "Cat is still there")
	phones.ben.main.together.visit(door("ann").code)
	await until(func() -> bool: return phones.ben.main.together.party == null, "he can't come back this evening")
	check(button("ann", "Let them in") == null, "and Ann isn't asked")
	await home("ben")


func turned_away() -> void:
	await home("ann")  # Whoever was let in may come back all evening, so this is another evening.
	await home("cat")
	await open_up("ann")
	accept("ben", "ann")
	await until(func() -> bool: return button("ann", "Not now") != null, "he knocks again")
	await press("ann", "Not now")
	await until(func() -> bool: return phones.ben.main.together.party == null, "and hears that it is no")
	check(phones.ben.main.hud.toast_text().begins_with("Your friend can't open the door"), "in kind words: " + phones.ben.main.hud.toast_text())
	await wait(3.0)
	check(button("ann", "Not now") == null, "Ann isn't asked twice")
	await home("ben")


func one_too_many() -> void:
	door("ann").gate.is_full = func() -> bool: return true
	accept("ben", "ann")
	await until(func() -> bool: return phones.ben.main.together.party == null, "there is no room for Ben")
	check("four people" in phones.ben.main.hud.toast_text(), "and he is told so: " + phones.ben.main.hud.toast_text())
	check(button("ann", "Let them in") == null, "without Ann being asked")
	await home("ben")


func long_look() -> void:
	phones.ben.main.together.visit("BBBBBBB" + Visits._last_letter("BBBBBBB"))
	phones.ben.main.together._looking_for = Together.LONG_LOOK - 3.0  # A slow machine would take minutes over it.
	await until(func() -> bool: return phones.ben.main.hud.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Nobody has answered yet")), "after a while Ben is told what may be wrong")
	await picture("ben", "long_look")
	await fits("ben", "the page while looking")
	await press("ben", "Stop looking")
	await home("ben")
