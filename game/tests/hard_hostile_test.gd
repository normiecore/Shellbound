extends "res://tests/together_test.gd"
## Somebody has changed their copy of the game and sends whatever they like. Eve is no game at all, only a phone that talks:
## first as a guest at Ann's, beside honest Ben, then as the host of a home that Ben goes to. Nobody's game may stumble,
## show or keep a word of hers, or give away or lose anything. The same SEED sends the same nonsense.
##   godot --headless --path game -s res://tests/hard_hostile_test.gd

const RUDE := "RUDE"  ## In everything of Eve's that a careless game could show or keep.

var ears := Ears.new()
var luck := RandomNumberGenerator.new()
var eve_heard := []


## Hears every mistake the game makes in its own code, which otherwise only shows as text in the output.
class Ears extends Logger:
	var mistakes := PackedStringArray()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, _traces: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_SCRIPT and mistakes.size() < 400:
			mistakes.append("%s:%d %s: %s" % [file.get_file(), line, function, rationale if rationale != "" else code])


## Makes sensible messages into nonsense.
class Junk:
	const PLAIN := [null, true, false, "", "RUDE", "[b]RUDE[/b]", "%s %d {name} RUDE", "me", "you", "eve", 0, -1, 1, 3.7, 1e300, -1e300, 9.0e18, -9.0e18, 4294967297.0,
		"@inf", "-@inf", "@nan", "2026-99-99T99:99:99Z", "1e999", [], {}, [1], [1, 2, 3], ["RUDE", null], [[], {}], {"x": 1}, {"id": "RUDE"}]

	static func any(r: RandomNumberGenerator) -> Variant:
		match r.randi() % 24:
			0: return deep(30)
			1: return RUDE.repeat(700)
			2: return range(200)
		var out: Variant = PLAIN[r.randi() % PLAIN.size()]
		return out.duplicate(true) if out is Array or out is Dictionary else out

	static func deep(levels: int) -> Variant:
		var out: Variant = RUDE
		for i in levels:
			out = [out] if i % 2 else {"a": out}
		return out

	## A copy with up to three of its parts, however far down, gone or replaced.
	static func spoil(what: Dictionary, r: RandomNumberGenerator) -> Dictionary:
		var out := what.duplicate(true)
		for i in 1 + r.randi() % 3:
			_spoil_one(out, r)
		return out

	static func _spoil_one(part: Variant, r: RandomNumberGenerator) -> void:
		if part.is_empty():
			return
		var key: Variant = r.randi() % part.size() if part is Array else part.keys()[r.randi() % part.size()]
		if key is String and key in ["k", "x"] and r.randi() % 4:
			return
		if (part[key] is Dictionary or part[key] is Array) and r.randi() % 4:
			_spoil_one(part[key], r)
		elif part is Dictionary and r.randi() % 5 == 0:
			part.erase(key)
		else:
			part[key] = any(r)

	## Numbers that are no numbers can't be written by an honest game, but they can be sent.
	static func text(message: Variant) -> String:
		return JSON.stringify(message).replace("\"-@inf\"", "-1e999").replace("\"@inf\"", "1e999").replace("\"@nan\"", "nan")


const KIN := {"mine": [{"uid": 1, "id": "quokka", "kind": "brown", "met": true, "lives": "home", "from": "alone", "age": "young", "nature": "", "name": "", "who": "little_one"}]}


## What an honest guest says, and what an honest host says.
static func said_by_guests() -> Array:
	return [
		{"k": "hello", "v": Party.VERSION, "host": false, "look": 1, "s": 5, "key": "", "me": card()}, {"k": "me", "me": card()},
		{"k": "here", "tile": [2, 2], "t": 100}, {"k": "back", "t": 100}, {"k": "walk", "tile": [3, 3]}, {"k": "do", "what": "wave"}, {"k": "say", "line": 2},
		{"k": "gift", "id": "pot", "tile": [1, 1], "n": 4}, {"k": "present", "n": 7, "gift": {"kind": "stored", "id": "small_sandcastle", "by": ["n_fern"], "built_utc": 1766400000.0}, "with": {"tile": [2, 2], "why": "parcel"}},
		{"k": "present", "n": 8, "gift": {"kind": "gift", "id": "ginger"}, "with": {"why": "pot"}}, {"k": "got", "n": 1, "ok": true},
		x("hi", {}), x("stance", {"a": "sit", "at": [1.0, 10.0, 1.0], "r": 1.0, "eat": "pot_luck"}), x("gesture", {"id": "wave"}), x("say", {"id": "hello"}),
		x("hand", {"do": "offer"}), x("hand", {"do": "take"}), x("hand", {"do": "drop"}), x("hands", {"l": "you"}), x("hands", {"l": "ben"}),
		x("down", {"on": true}), x("down", {"on": false}), x("water", {"uid": 4}), x("pet", {"uid": 1}), x("help", {})]


static func said_by_hosts() -> Array:
	return [
		{"k": "home", "n": 0, "of": 2, "data": "1000:RUDE"}, {"k": "thing", "thing": {"id": "pot", "uid": 70, "tile": [1, 1], "turn": 0}, "from": "ben", "n": 1},
		x("now", {"put": [{"id": "washing_line", "uid": 60, "tile": [2, 1], "turn": 1, "placed_utc": 1766400000.0, "by": ["n_fern"], "built_utc": 1766400000.0, "shows": ["s_teapot"], "holds": {"kind": "dish", "id": "pot_luck"}, "on": true},
			{"id": "pigface", "uid": 61, "tile": [3, 1], "stage": 1, "cared_this_stage": false, "stage_ready_utc": 1766400000.0, "gift_ready_utc": null}], "gone": [3],
			"parts": {"creatures": {"crablets": {"step": "settled", "since_utc": 1766400000.0, "home_uid": null}, "gull": {"step": "visiting", "since_utc": 1766400000.0}},
				"terraces": ["terrace_1", "terrace_2"], "clothes": [{"uid": 1, "id": "scarf", "dye": null, "at": "line", "line_uid": 60, "peg": 1, "hung_utc": null, "worn_utc": null}, {"uid": 2, "id": "bow", "dye": null, "at": "friend", "who": "gull"}],
				"kin": KIN, "folk": {"visit": 3, "aboard": [{"id": Folk.rides().keys()[0]}], "caller": {"who": Folk.rides().values()[0].who, "visit": 3}},
				"crab": {"place": "long_sand", "next_place": "river_mouth", "state": "walking", "walk_started_utc": 1766400000.0, "leaves_utc": 1766400000.0}}}),
		x("about", {"kin": [[1, 2, 3, 0]], "tea": [2, 4], "wild": [["quokka", 0, "ground", "moss"]]}), x("clock", {"now": 1766400000.0, "hour": 12.5}), x("pals", {"list": [{"uid": 1, "kind": "moss", "age": "grand", "shell": "smooth", "glaze": 1, "tile": [2, 3], "by": "Fern"}, {"uid": 2, "kind": "bell", "age": "little", "shell": "", "glaze": 0, "tile": [1, 3], "by": ""}]}),
		x("pal", {"u": 1, "to": [4, 4], "n": {"pose": "nap", "for": 3.0, "prop": "star", "face": [1.0, 9.0, 1.0], "on": 60}}), x("joy", {"uids": [1, 2], "meet": true}),
		x("site", {"id": "sandcastle", "tile": [2, 2], "turn": 0, "done": 3, "need": 8, "many": 1}), x("built", {"id": "sandcastle", "by": ["n_fern", "n_wren"]}), x("pot", {"name": "Fern", "id": "ginger"}),
		{"k": "present", "n": 9, "gift": {"kind": "dish", "id": "pot_luck"}, "with": {"why": "bowl"}}, {"k": "present", "n": 10, "gift": {"kind": "stored", "id": "small_sandcastle", "by": ["n_fern"], "built_utc": 1766400000.0}, "with": {"why": "copy"}}]


static func x(what: String, with: Dictionary) -> Dictionary:
	return {"k": "x", "x": what, "w": with}


static func card() -> Dictionary:
	return {"name": "n_robin", "rosy": true, "worn": {"neck": {"id": "scarf", "dye": ""}}, "crab": {"kind": "moss", "age": "grand", "shell": "ridged", "glaze": 1}}


func _initialize() -> void:
	OS.add_logger(ears)
	await set_up(["ann", "ben"])
	luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7
	var eve := new_apple()
	eve.who = "eve"
	eve.wire = wire
	wire.links["eve"] = eve
	eve.happened.connect(func(e: Dictionary) -> void:
		if e.e == "heard" and not Gate.is_for_me(e.text):
			var m: Dictionary = JSON.parse_string(e.text)
			m.from = e.from
			eve_heard.append(m))
	await play([come_in, guest_nonsense, claims, flood, gift_flood, help_flood, saved_clean, bad_homes, host_nonsense, host_flood, home_again])
	check(ears.mistakes.is_empty(), "nothing went wrong unseen: " + ", ".join(ears.mistakes))
	finish("Hostile test")


# --- Eve ----------------------------------------------------------------------------------------------------------


func eve_says(to: String, message: Variant) -> void:
	raw(to, Junk.text(message))


## Eve has the code here, so the gate has let her in. Those who haven't are in gate_test.gd.
func raw(to: String, text: String) -> void:
	let_eve_in(to)
	wire.links[to].happened.emit({"e": "heard", "from": "eve", "text": text})


func let_eve_in(to: String) -> void:
	var gate: Gate = phones[to].main.together.door.gate
	if not gate.knows("eve") and gate._meet("eve", "Eve"):
		gate.people.eve.in = true


## As if all of it had come over a long time, so that every word is looked at.
func forget_pace() -> void:
	for p: Phone in phones.values():
		if p.main.together.party:
			p.main.together.party._paces.clear()
			p.main.together.party._had.clear()


func hello(host := false, trip := 5) -> Dictionary:
	return {"k": "hello", "v": Party.VERSION, "host": host, "look": 0, "s": trip, "key": "", "me": card()}


## No mistakes since last asked, and none of Eve's words on anybody's screen or on their way to anybody else.
func clean(what: String) -> void:
	var kinds := {}
	for m in ears.mistakes:
		kinds[m] = true
	check(kinds.is_empty(), "%s: %s" % [what, "\n        ".join(PackedStringArray(kinds.keys()))])
	ears.mistakes.clear()
	for who: String in phones:
		var main: Node = phones[who].main
		for c: Node in main.hud.find_children("*", "", true, false):
			if (c is Label or c is Button) and RUDE in c.text:
				check(false, "%s: %s's screen says %s" % [what, who, c.text.left(60)])
		check(is_finite(main.person.global_position.length()) and is_finite(main.view.global_position.length()), "%s: %s is still somewhere" % [what, who])
	for text: String in wire.log:
		if RUDE in text:
			check(false, "%s: Eve's words are passed on: %s" % [what, text.left(200)])
			break
	wire.log.clear()


func belongings(who: String) -> String:
	return JSON.stringify([phones[who].sim.state.bag, phones[who].sim.state.kitchen.dishes])


# --- Eve comes to Ann's -------------------------------------------------------------------------------------------


func come_in() -> void:
	phones.ann.sim.state.friends.name = "n_fern"
	phones.ben.sim.state.friends.name = "n_wren"
	phones.ann.main.together.door.open_home()
	await until(func() -> bool: return phones.ann.main.together.hosting(), "Ann's home is open")
	phones.ann.main.together.door.share()
	phones.ann.main.hud.close()
	var code: String = phones.ann.main.together.door.code
	phones.ben.main.together.visit(code)
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "Ben is at Ann's", 40.0)
	wire.enter("eve", str(Gate.group_of(code)))
	await wait(0.5)
	eve_says("ann", hello())
	eve_says("ben", hello(true))
	await until(func() -> bool: return company("ann").people.has("eve"), "Eve is there")
	check(phones.ben.main.together.party.host == "ann", "whoever says they are the host later is not")
	phones.ann.sim.state.bag.gifts["ginger"] = 5
	clean("coming in")


## Every kind of message with parts of it gone or turned into something else, to the host and to a guest.
func guest_nonsense() -> void:
	var ann: Sim = phones.ann.sim
	var had := belongings("ann")
	var bens := belongings("ben")
	var stood: Array = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id != "parcel").map(func(i: Dictionary) -> int: return int(i.uid))
	var kinds := said_by_guests() + said_by_hosts()
	for round in 100:
		forget_pace()
		for i in 14:
			var m := Junk.spoil(kinds[luck.randi() % kinds.size()], luck)
			if m.get("k") is String and m.k == "bye":
				continue
			eve_says("ann" if i % 2 else "ben", m)
		await process_frame
		if round % 20 == 0:
			eve_says("ann", hello())
	for text: String in ["", "[]", "{", "nan", "[".repeat(5000), "{\"k\":\"x\",\"x\":\"now\",\"w\":" + "{\"a\":".repeat(3000) + "1" + "}".repeat(3001), "{\"k\":\"me\",\"me\":{\"name\":\"" + RUDE.repeat(20000) + "\"}}",
			"{\"k\":\"present\",\"n\":3,\"gift\":" + "[".repeat(900) + "]".repeat(900) + "}"]:
		raw("ann", text)
		raw("ben", text)
	await wait(1.0)
	clean("a guest's nonsense")
	check(phones.ben.main.together.away.on(), "Ben is still at Ann's")
	check(stood.all(func(uid: int) -> bool: return not ann.by_uid(uid).is_empty()), "all that stood in Ann's home still does")
	check(ann.state.home.items.all(func(i: Dictionary) -> bool: return int(i.uid) in stood or i.id == "parcel"), "and nothing but parcels has come")
	check(belongings("ben") == bens, "Ben has got and lost nothing")
	check(phones.ann.sim.state.bag.gifts.ginger >= 5 or had == belongings("ann"), "Ann has lost nothing")


## Speaking for somebody else, or as the host.
func claims() -> void:
	eve_says("ben", hello(true, 77))
	eve_says("ben", {"k": "hello", "v": 99, "host": true, "s": 78})
	eve_says("ben", {"k": "full"})
	eve_says("ben", x("now", {"gone": phones.ann.sim.state.home.items.map(func(i: Dictionary) -> int: return int(i.uid)), "parts": {}}))
	eve_says("ben", {"k": "thing", "thing": {"id": "pot", "uid": 70, "tile": [1, 1], "turn": 0}, "from": "ann", "n": 1})
	eve_says("ben", x("site", {"id": "sandcastle", "tile": [2, 2], "done": 1}))
	eve_says("ben", {"k": "present", "n": 700, "gift": {"kind": "stored", "id": "cottage"}, "with": {}})
	await wait(1.0)
	var t: Together = phones.ben.main.together
	check(t.away.on() and t.party != null and t.party.host == "ann", "Ben is still Ann's guest")
	check(away("ben").sim.state.home.items.size() == phones.ann.sim.state.home.items.size(), "and sees her home")
	check(t.site.is_empty() and phones.ben.sim.stored_count("cottage") == 0, "and takes nothing from anybody else")
	clean("claims")


## More than anybody's fingers could do. What matters is how much work it makes.
func flood() -> void:
	forget_pace()
	eve_says("ann", hello())
	eve_says("ben", hello())
	await wait(1.0)
	for who: String in ["ann", "ben"]:
		if not company(who).people.has("eve"):
			check(false, who + " sees Eve")
			continue
		var walker: Walker = company(who).people.eve.walker
		var before: int = walker.errand
		var began := Time.get_ticks_msec()
		for i in 2000:
			eve_says(who, {"k": "walk", "tile": [i % 6, (i / 6) % 6]})
		print("        2000 steps in %d ms on %s's phone" % [Time.get_ticks_msec() - began, who])
		check(walker.errand - before < 120, "%s's phone works out %d ways for one person" % [who, walker.errand - before])
	eve_heard.clear()
	for i in 300:
		eve_says("ann", hello(false, 1000 + i))
	await wait(0.5)
	var homes := eve_heard.filter(func(m: Dictionary) -> bool: return m.k == "home" and int(m.n) == 0).size()
	check(homes <= 12, "Ann sends her home %d times to one who keeps knocking" % homes)
	await wait(1.0)
	clean("a flood")
	check(int(phones.ann.sim.state.friends.hosted) <= 2, "a visit is counted once: %s" % phones.ann.sim.state.friends.hosted)


func gift_flood() -> void:
	await wait(20.0)
	eve_says("ann", hello())
	await wait(0.5)
	check(company("ann").people.has("eve"), "who waits a while can come back in")
	var ann: Sim = phones.ann.sim
	var bag := belongings("ann")
	for i in 3000:
		eve_says("ann", {"k": "present", "n": 5000 + i, "gift": {"kind": "stored", "id": "small_sandcastle", "by": [RUDE], "built_utc": 1e18}, "with": {"why": RUDE}})
	await wait(1.0)
	var parcels: Array = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel")
	check(parcels.size() <= Friends.MOST_PARCELS and belongings("ann") == bag, "%d parcels" % parcels.size())
	check(phones.ann.main.together.party._answers.size() < 500, "Ann's phone remembers %d presents" % phones.ann.main.together.party._answers.size())
	# Things Ann never sent have not arrived either.
	for i in 200:
		eve_says("ann", {"k": "got", "n": i, "ok": true})
	check(belongings("ann") == bag, "receipts for nothing cost nothing")
	for p: Dictionary in parcels.slice(0, 3):
		Friends.open_parcel(ann, p)
	clean("gifts without end")


func help_flood() -> void:
	var t: Together = phones.ann.main.together
	for p: Dictionary in phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel"):
		phones.ann.sim.state.home.items.erase(p)
	t.start_building("sandcastle")
	check(not t.site.is_empty(), "there is room to build")
	await wait(0.2)
	var things: int = phones.ann.sim.state.home.items.size()
	for i in 400:
		eve_says("ann", x("help", {}))
	check(int(t.site.get("done", 99)) <= 4, "one pair of hands does %s steps at once" % t.site.get("done", "all the"))
	t._help("me")
	await wait(3.0)
	check(phones.ann.sim.state.home.items.size() == things, "nothing is built in a moment")
	t._set_site({})
	clean("too many hands")


func saved_clean() -> void:
	for who: String in ["ann", "ben"]:
		phones[who].main.save()
		var text := FileAccess.get_file_as_string(phones[who].path)
		check(not RUDE in text, "%s keeps %s" % [who, text.substr(maxi(text.find(RUDE) - 80, 0), 160)])
		var again := Sim.new(phones[who].main.content)
		again.resume(SaveFile.new(phones[who].path).read(), phones[who].main.clock.now() + 86400.0)
		check(again.state.home.items.size() == phones[who].sim.state.home.items.size(), who + "'s home opens again")
	clean("saving")


# --- Ben goes to Eve's --------------------------------------------------------------------------------------------


func old_state() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))


## As Party.pack does, but of anything.
func packed(what: Variant, size := -1) -> String:
	var bytes := Junk.text(what).to_utf8_buffer()
	return "%d:%s" % [bytes.size() if size < 0 else size, Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]


func to_eves() -> void:
	var ben: Node = phones.ben.main
	await until(func() -> bool: return ben.mode == ben.Mode.HOME and ben.together.party == null and not ben.together._turning, "Ben is at home", 30.0)
	ben.together.visit("BBBBBBB2")
	let_eve_in("ben")
	wire.enter("eve", str(Gate.group_of("BBBBBBB2")))
	await until(func() -> bool: return ben.together.party != null and ben.together.party.people.has("eve"), "Ben finds Eve")
	eve_says("ben", hello(true, luck.randi()))


func send_home(data: String) -> void:
	var of := ceili(data.length() / float(Party.PIECE))
	for n in of:
		eve_says("ben", {"k": "home", "n": n, "of": of, "data": data.substr(n * Party.PIECE, Party.PIECE)})


## Homes that make no sense. Ben's phone may show what is left of one, or say kindly that it didn't arrive.
func bad_homes() -> void:
	phones.ann.main.together.goodnight()
	wire.leave("eve")
	var ben: Node = phones.ben.main
	var mine := JSON.stringify(ben.sim.state.home)
	var bomb := " ".repeat(30000000).to_utf8_buffer()
	var homes := ["RUDE", ":", "-5:AAAA", "1000:" + RUDE.repeat(100), "3999999:" + Marshalls.raw_to_base64(bomb.compress(FileAccess.COMPRESSION_GZIP)),
		packed([]), packed({"save_version": 1, "home": 1, "crab": 2}), packed({"save_version": [], "home": {}, "crab": {}}), packed({"save_version": 1, "home": {}, "crab": {}, "x": 0}),
		"100:" + Marshalls.raw_to_base64("{}".to_utf8_buffer())]
	var nested := "{\"save_version\":1,\"home\":{},\"crab\":" + "[".repeat(900) + "]".repeat(900) + "}"
	homes.append("%d:%s" % [nested.length(), Marshalls.raw_to_base64(nested.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))])
	for data: String in homes:
		await to_eves()
		send_home(data)
		await wait(0.3)
		check(not ben.together.away.on() and not ben.together._turning, "no home comes of %s" % data.left(30))
		if ben.together.party:
			ben.together.stop()
	await to_eves()
	for i in 6000:  # A home that never ends.
		eve_says("ben", {"k": "home", "n": i, "of": 9000000, "data": RUDE.repeat(500)})
	check(ben.together.party == null or ben.together.party._pieces.get("eve", {}).size() < 1000, "Ben's phone doesn't keep the pieces of a home without end")
	ben.together.stop()
	clean("homes that aren't")
	for i in 5:
		await to_eves()
		var state := old_state()
		state.home.items.append_array(said_by_hosts()[2].w.put.slice(0, 1))
		state.creatures = said_by_hosts()[2].w.parts.creatures
		state.kin = KIN.duplicate(true)
		state.folk = said_by_hosts()[2].w.parts.folk
		state.wardrobe = {"items": said_by_hosts()[2].w.parts.clothes, "next_uid": 5}
		for j in 6:
			state = Junk.spoil(state, luck)
			for part: String in ["home", "crab"]:
				if state.get(part) is Dictionary:
					state[part] = Junk.spoil(state[part], luck)
		send_home(packed(state))
		await wait(2.0)
		clean("a spoilt home, %d" % i)
		if ben.together.party:
			ben.together.go_home()
	check(JSON.stringify(ben.sim.state.home) == mine, "Ben's own home is as it was")


## A home made to be too much, and then everything a host may say, spoilt.
func host_nonsense() -> void:
	await to_eves()
	var state := old_state()
	state.crab.name = RUDE
	for i in 5000:
		state.home.items.append({"id": RUDE + str(i) if i % 2 else "lantern", "uid": i * 3 - 90, "tile": [i % 6, i % 5], "turn": i, "from": RUDE, "by": [RUDE, "n_fern"], "built_utc": 1e18})
	send_home(packed(state))
	var ben: Node = phones.ben.main
	await until(func() -> bool: return ben.mode == ben.Mode.VISITING, "Ben is at Eve's", 30.0)
	if ben.mode != ben.Mode.VISITING:
		return
	check(away("ben").sim.state.home.items.size() <= Friends.MOST_THINGS, "%d things are more than a home holds" % away("ben").sim.state.home.items.size())
	clean("a crowded home")
	for thing: Dictionary in away("ben").sim.state.home.items.slice(0, 6):
		away("ben")._use(thing)
	clean("touching what stands there")
	var kinds := said_by_hosts() + said_by_guests()
	for round in 100:
		forget_pace()
		for i in 12:
			var m := Junk.spoil(kinds[luck.randi() % kinds.size()], luck)
			if m.get("k") is String and m.k in ["hello", "bye", "full"]:
				continue
			eve_says("ben", m)
		if round % 10 == 0:
			eve_says("ben", said_by_hosts()[2])
			eve_says("ben", said_by_hosts()[4])
		await process_frame
	await wait(1.5)
	clean("a host's nonsense")
	eve_says("ben", x("now", {"put": range(400).map(func(i: int) -> Dictionary: return {"id": "lantern", "uid": 5000 + i, "tile": [900 + i, -5], "turn": 0}), "gone": [], "parts": {}}))
	await wait(0.5)
	check(away("ben").sim.state.home.items.all(func(i: Dictionary) -> bool: return Rect2i(-3, -11, 12, 19).has_point(Sim.tile_of(i))), "nothing stands outside the garden")
	clean("things in the sea")


func host_flood() -> void:
	var ben: Node = phones.ben.main
	if not away("ben").on():
		check(false, "Ben is still at Eve's")
		return
	var bens := belongings("ben")
	for i in 1000:
		eve_says("ben", {"k": "present", "n": 9000 + i, "gift": {"kind": "stored", "id": ["cottage", "half_shell", "parcel"][i % 3]}, "with": {}})
	check(belongings("ben") == bens, "only what the game gives goes into his satchel")
	check(phones.ben.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "parcel").size() <= Friends.MOST_PARCELS, "and his garden isn't buried in parcels")
	phones.ben.main.together.giving._unopened.clear()
	phones.ben.main.hud.close()
	await wait(1.0)
	for i in 3000:
		eve_says("ben", {"k": "present", "n": 20000 + i, "gift": {"kind": "stored", "id": "small_sandcastle", "by": [RUDE, "n_fern"], "built_utc": 1e18}, "with": {"why": "copy"}})
	var got: int = ben.sim.stored_count("small_sandcastle")
	check(got <= 40, "%d presents in a moment" % got)
	for item: Dictionary in ben.sim.state.bag.stored_items:
		check(float(item.get("built_utc", 0.0)) < 1e10, "nothing was built in the year %s" % item.get("built_utc", 0.0))
	var began := Time.get_ticks_msec()
	for i in 1000:
		eve_says("ben", said_by_hosts()[2])
		eve_says("ben", said_by_hosts()[5])
	await process_frame
	print("        2000 changes in %d ms" % (Time.get_ticks_msec() - began))
	await wait(1.0)
	clean("a host's flood")


func home_again() -> void:
	var ben: Node = phones.ben.main
	ben.together.go_home()
	await until(func() -> bool: return ben.mode == ben.Mode.HOME, "Ben walks home")
	check(ben.home.visible, "to his own home")
	await saved_clean()
