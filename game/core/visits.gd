class_name Visits
extends RefCounted
## Visiting a friend who is away, and friend codes: the rules. Knows nothing about Apple or about how anything looks.
## friends/letters.gd carries what is written here, and friends/neighbours.gd shows it.
##
## A player who wants visitors gets a code. A copy of their home is kept under that code, where only they can change it.
## So a visitor can't write on the copy. What they leave is a note of their own, at one of the twelve places by that
## home's door, and the home reads its door when it is next opened. The copy says which notes have been read, so nothing
## is left twice and a visitor knows when their parcel was found.
##
## Saved in state.friends.away as {code, pals, door, let_go, prints, paired, gone, next_uid}:
##   pals    friends: {uid, code, name, since_utc, slot, n, sent, acts, seen_utc, visited_utc}. `slot` is my place at their door,
##           `acts` what I left that they may not have found, `seen_utc` when their home was last kept.
##   door    what has been read at each place by my own door: {"0": {code, n}}
##   let_go  codes of people who are friends no longer
##   prints  tracks left by visitors: {tile, from, crab, t, until_utc}
##   gone    records of mine in iCloud that are to be taken away
##   paired  codes that have already brought half a shell and a scarf

const LETTERS := "23456789BCDFGHJKLMNPQRSTVWXYZ"  ## No vowels, so no code is a word, and nothing that looks like something else.
const LONG := 9  ## The last letter is worked out from the others, so a slip of the thumb is noticed.
const PLACES := 12  ## By each door, and so the most friends.
const HOME_FOR := 20.0 * 3600.0  ## A friend who was at home this recently has a light on, and the shells glow.
const PRINTS_LAST := 3.0 * 86400.0
const MOST_PRINTS := 3
const MOST_WATERED := 6
const HALF := "half_shell"
const BEACH := "friend:"  ## Whoever waits on a friend's beach is kept under this and the friend's number.
const EMPTY := {"code": "", "pals": [], "door": {}, "let_go": [], "prints": [], "paired": [], "gone": [], "next_uid": 1}

static var switched_on: Variant = null  ## A test sets this. Otherwise it is `shellbound/visits` in project.godot.


static func on() -> bool:
	return switched_on if switched_on != null else ProjectSettings.get_setting("shellbound/visits", false)


static func of(sim: Sim) -> Dictionary:
	Friends.ensure(sim)
	var d: Dictionary = sim.state.friends.get_or_add("away", {})
	if d.size() < EMPTY.size():
		d.merge(EMPTY.duplicate(true))
	return d


static func shift(sim: Sim, by: float) -> void:
	if not sim.state.get("friends", {}).has("away"):
		return
	for pal: Dictionary in of(sim).pals:
		for key: String in ["since_utc", "seen_utc", "visited_utc"]:
			if pal.get(key) != null:
				pal[key] = float(pal[key]) + by
	for p: Dictionary in of(sim).prints:
		p.t = float(p.t) + by
		p.until_utc = float(p.until_utc) + by


# --- Codes ------------------------------------------------------------------------------------------------------------


static func new_code() -> String:
	var out := ""
	while out.length() < LONG - 1:
		for b: int in Crypto.new().generate_random_bytes(16):
			if b < 232 and out.length() < LONG - 1:  # 8 times 29, so that every letter is as likely as the next.
				out += LETTERS[b % LETTERS.length()]
	return out + _last_letter(out)


static func _last_letter(of_code: String) -> String:
	var sum := 0
	for i in LONG - 1:
		sum += (i + 1) * LETTERS.find(of_code[i])
	return LETTERS[sum % LETTERS.length()]


## What somebody typed or pasted, as a code, or "" if it can't be one.
static func read_code(typed: String) -> String:
	var out := ""
	for c: String in typed.to_upper():
		if c in LETTERS:
			out += c
		elif c in ["1", "I"]:
			out += "L"
		elif c not in [" ", "-", ".", "\n", "\t"]:
			return ""
	return out if out.length() == LONG and _last_letter(out) == out[-1] else ""


## In threes, which is how people read them out.
static func written(code: String) -> String:
	return "%s %s %s" % [code.substr(0, 3), code.substr(3, 3), code.substr(6, 3)] if code != "" else ""


static func home_record(code: String) -> String:
	return "home-" + code


static func door_record(code: String, slot: int) -> String:
	return "door-%s-%d" % [code, slot]


# --- Friends ----------------------------------------------------------------------------------------------------------


static func pals(sim: Sim) -> Array:
	return of(sim).pals


static func find_pal(sim: Sim, code: String) -> Dictionary:
	for pal: Dictionary in pals(sim):
		if pal.code == code:
			return pal
	return {}


static func by_uid(sim: Sim, uid: int) -> Dictionary:
	for pal: Dictionary in pals(sim):
		if int(pal.uid) == uid:
			return pal
	return {}


## Somebody new. Both people get the same two things, once for each friend: half a shell, and a scarf in a colour that is
## worked out from the two codes, so that both phones choose the same one. {} if there is no room for more friends.
static func add_pal(sim: Sim, code: String, name: String, now: float) -> Dictionary:
	var d := of(sim)
	if code == d.code or read_code(code) != code or not find_pal(sim, code).is_empty() or d.pals.size() >= PLACES:
		return {}
	var pal := {"uid": int(d.next_uid), "code": code, "name": name, "since_utc": now, "slot": -1, "n": 0, "sent": 0, "acts": [], "seen_utc": null, "visited_utc": null}
	d.next_uid = int(d.next_uid) + 1
	d.pals.append(pal)
	d.let_go.erase(code)
	if code not in d.paired:
		d.paired.append(code)
		sim.state.bag.stored_items.append({"id": HALF, "from_place": sim.state.crab.place, "skin": null})
		var scarf := Wardrobe.find(sim, "scarf", now)
		scarf.dye = shared_dye(d.code, code)
	sim.dirty = true
	return pal


## The same whichever way round the two are.
static func shared_dye(a: String, b: String) -> String:
	var dyes := Wardrobe.dyes().keys()
	dyes.sort()
	return dyes[hash(a + b if a < b else b + a) % dyes.size()]


static func has_half(sim: Sim) -> bool:
	return sim.stored_count(HALF) > 0 or sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == HALF)


static func let_go(sim: Sim, pal: Dictionary) -> void:
	var d := of(sim)
	d.pals.erase(pal)
	if int(pal.slot) >= 0:
		forget(sim, [door_record(pal.code, int(pal.slot))])
	if pal.code not in d.let_go:
		d.let_go.append(pal.code)
	sim.crabs.data.waiting.erase(BEACH + str(int(pal.uid)))
	sim.dirty = true


## Everything this home keeps in iCloud, by name.
static func records(sim: Sim) -> Array:
	var d := of(sim)
	var out: Array = d.gone.duplicate()
	if d.code != "":
		out.append(home_record(d.code))
	for pal: Dictionary in d.pals:
		if int(pal.slot) >= 0:
			out.append(door_record(pal.code, int(pal.slot)))
	return out


static func forget(sim: Sim, ids: Array) -> void:
	for id: String in ids:
		if id not in of(sim).gone:
			of(sim).gone.append(id)
	sim.dirty = true


## No more visits. The copy and every note are taken away, and the code is given up. Friends stay in the list.
static func stop(sim: Sim) -> void:
	var d := of(sim)
	d.gone = records(sim)
	d.code = ""
	d.door = {}
	for pal: Dictionary in d.pals:
		pal.slot = -1
		pal.acts = []
		pal.sent = pal.n
	sim.dirty = true


static func name_of(pal: Dictionary) -> String:
	return Friends.name_of(str(pal.get("name", "")))


## A second friend of the same name is "the other Wren".
static func called(sim: Sim, pal: Dictionary) -> String:
	for other: Dictionary in pals(sim):
		if other == pal:
			break
		if other.name == pal.name and name_of(pal) != Friends.name_of(""):
			return Friends.say("the_other", {"name": name_of(pal)})
	return name_of(pal)


static func is_home(pal: Dictionary, now: float) -> bool:
	return pal.get("seen_utc") != null and now - float(pal.seen_utc) < HOME_FOR


static func who_is_home(sim: Sim, now: float) -> Array:
	return pals(sim).filter(func(p: Dictionary) -> bool: return is_home(p, now))


## Whether the shells glow. One found alone keeps a light in it after dark, for whoever has the other half.
static func shells_glow(sim: Sim, now: float) -> bool:
	return not who_is_home(sim, now).is_empty() if not pals(sim).is_empty() else sim.by_night


# --- The copy of a home -----------------------------------------------------------------------------------------------


## What is kept for friends to visit. Nothing typed is in it, and nothing that says who anybody is.
static func copy_of(sim: Sim) -> String:
	var d := of(sim)
	var read := {}
	for slot: String in d.door:
		read[slot] = int(d.door[slot].n)
	var crabs := sim.crabs.out().map(func(c: Dictionary) -> Dictionary: return {"kind": c.kind, "age": c.age, "shell": c.shell, "glaze": int(c.glaze)})
	return JSON.stringify({"v": 1, "name": sim.state.friends.name, "tide": home_tide(sim), "read": read, "crabs": crabs, "home": Party.pack(Friends.for_friends(sim.state))})


## Three common kinds that turn up more often on this home's beaches. Of the kinds a home sees more of, only the common
## and uncommon ones are told, or friends would be a way round finding the rare ones.
static func home_tide(sim: Sim) -> Array:
	return common_first(sim.crabs, sim.crabs.home_tide(), hash(str(sim.state.save_id)))


static func common_first(crabs: Crabs, from: Array, seed_value: int) -> Array:
	var plain := crabs.kinds.keys().filter(func(id: String) -> bool: return crabs.kinds[id].rarity in ["common", "uncommon"])
	var out := from.filter(func(id: Variant) -> bool: return id is String and id in plain).slice(0, 3)
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	while out.size() < 3:
		var id: String = plain[r.randi() % plain.size()]
		if id not in out:
			out.append(id)
	return out


## A copy as it may be shown: {name, tide, read, crabs, state}, or {} if it makes no sense. `who` is whose it is said to be.
static func read_copy(text: String, sim: Sim, who: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or int(json.data.get("v", 0)) != 1 or not json.data.get("home") is String:
		return {}
	var state := tidy_home(Party.unpack(json.data.home), sim)
	if state.is_empty():
		return {}
	var read := {}
	if json.data.get("read") is Dictionary:
		for slot: Variant in json.data.read:
			read[str(slot)] = int(json.data.read[slot])
	var crabs := []
	for c: Variant in (json.data.crabs if json.data.get("crabs") is Array else []).slice(0, int(sim.crabs.rules.out_at_home_max)):
		var known := Friends.tidy_crab(c, sim)
		if not known.is_empty():
			known.uid = crabs.size() + 1
			crabs.append(known)
	return {"name": str(json.data.get("name", "")), "read": read, "crabs": crabs, "state": state,
		"tide": common_first(sim.crabs, json.data.tide if json.data.get("tide") is Array else [], hash(who))}


## A home from somewhere else, with anything left out that can't be drawn or walked round.
static func tidy_home(state: Dictionary, sim: Sim) -> Dictionary:
	if not state.get("home") is Dictionary or not state.get("crab") is Dictionary or not state.crab.get("place") is String:
		return {}
	for part: String in ["items", "plants", "terraces"]:
		if not state.home.get(part) is Array:
			return {}
	var stands := func(t: Variant) -> bool:
		return t is Dictionary and t.get("id") is String and (t.get("uid") is int or t.get("uid") is float) and t.get("tile") is Array and t.tile.size() == 2 \
				and t.tile.all(func(n: Variant) -> bool: return (n is int or n is float) and absf(n) < 40.0)
	var seen := {}
	state.home.items = Friends._tidy_things(state.home.items.filter(func(t: Variant) -> bool: return stands.call(t) and sim.content.objects.has(t.id) and t.has("turn")), sim.content, false, Friends.MOST_THINGS, seen)
	state.home.plants = Friends._tidy_things(state.home.plants.filter(func(t: Variant) -> bool:
		return stands.call(t) and sim.content.plants.has(t.id) and t.has_all(["stage", "cared_this_stage", "stage_ready_utc", "gift_ready_utc"])), sim.content, true, Friends.MOST_THINGS, seen)
	state.home.terraces = state.home.terraces.filter(func(id: Variant) -> bool: return id is String and Content.TERRACE_RECTS.has(id))
	state.creatures = Friends._tidy_creatures(state.get("creatures"), sim.content)
	state.crab.merge(Friends._tidy_giant(state.crab), true)
	if state.get("wardrobe") is Dictionary:
		state.wardrobe.items = Friends._tidy_line(state.wardrobe.get("items"))
	if "terrace_1" not in state.home.terraces:
		return {}
	var fresh := Sim.new(sim.content, 1)
	fresh.start_new(0.0)
	for own: String in ["options", "friends", "crabs", "bag", "events", "home_snapshots"]:  # None of these are for visitors.
		state.erase(own)
	_fill(state, fresh.state)
	_fill(state.crab, fresh.state.crab)
	return state


## Whatever is missing or of the wrong kind is as in a new home.
static func _fill(what: Dictionary, from: Dictionary) -> void:
	for key: String in from:
		var usual: Variant = from[key]
		var number := usual is float or usual is int
		var given: Variant = what.get(key)
		if usual != null and not (typeof(given) == typeof(usual) or number and (given is float or given is int)):
			what[key] = usual


# --- What a visitor leaves ----------------------------------------------------------------------------------------------


static func _next_n(pal: Dictionary, now: float) -> int:
	pal.n = maxi(int(pal.n) + 1, int(now))  # Later than anything from before, even on a new phone.
	return pal.n


## The copy says how far my note has been read. What has been found needn't be said again.
static func take_read(sim: Sim, pal: Dictionary, copy: Dictionary) -> void:
	var upto := int(copy.read.get(str(int(pal.slot)), 0))
	var left: Array = pal.acts.filter(func(a: Dictionary) -> bool: return int(a.n) > upto)
	if left.size() != pal.acts.size():
		pal.acts = left
		sim.dirty = true


## One parcel at a time. The next can be left once this one has been found.
static func can_leave_gift(pal: Dictionary) -> bool:
	return not pal.acts.any(func(a: Dictionary) -> bool: return a.do == "gift")


static func leave_gift(sim: Sim, pal: Dictionary, gift: Dictionary, tile: Vector2i, now: float) -> bool:
	if not can_leave_gift(pal) or not Friends.can_be_given(sim.content, gift) or not Friends.let_go(sim, gift):
		return false
	pal.acts.append({"n": _next_n(pal, now), "do": "gift", "gift": gift, "tile": [tile.x, tile.y]})
	return true


static func leave_water(sim: Sim, pal: Dictionary, plant: Dictionary, now: float) -> void:
	var watered: Array = pal.acts.filter(func(a: Dictionary) -> bool: return a.do == "water")
	if watered.size() < MOST_WATERED:
		pal.acts.append({"n": _next_n(pal, now), "do": "water", "uid": int(plant.uid), "stage": int(plant.stage)})
		sim.dirty = true


## One set of tracks, wherever they were last.
static func leave_print(sim: Sim, pal: Dictionary, tile: Vector2i, now: float) -> void:
	pal.acts = pal.acts.filter(func(a: Dictionary) -> bool: return a.do != "print")
	pal.acts.append({"n": _next_n(pal, now), "do": "print", "tile": [tile.x, tile.y], "at": int(now)})
	pal.visited_utc = now
	sim.state.friends.visits = int(sim.state.friends.visits) + 1
	sim.dirty = true


## A note with nothing in it yet but who I am, so that a friend whose code I typed hears of it.
static func greet(pal: Dictionary, now: float) -> void:
	_next_n(pal, now)


## My note at a friend's door. `crab` is who walks with me.
static func note(sim: Sim, pal: Dictionary, crab: Dictionary) -> String:
	return JSON.stringify({"v": 1, "from": of(sim).code, "name": sim.state.friends.name, "crab": crab.get("kind", ""), "acts": pal.acts})


## Reads one of the notes at my door. Returns what came of it: {pal, new, gifts, watered, printed}, or {} for nothing new.
static func read_note(sim: Sim, slot: int, text: String, now: float) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or int(json.data.get("v", 0)) != 1:
		return {}
	var d := of(sim)
	var code := str(json.data.get("from", ""))
	if d.code == "" or code == d.code or read_code(code) != code or code in d.let_go:
		return {}
	var pal := find_pal(sim, code)
	var name := str(json.data.get("name", ""))
	var fresh := pal.is_empty()
	if fresh:
		pal = add_pal(sim, code, name, now)
		if pal.is_empty():
			return {}
	elif pal.name != name:
		pal.name = name
		sim.dirty = true
	var place: Dictionary = d.door.get(str(slot), {})
	if place.get("code") != code:
		place = {"code": code, "n": 0}
		d.door[str(slot)] = place
		sim.dirty = true
	var crab: String = json.data.crab if sim.crabs.kinds.has(json.data.get("crab")) else ""
	var out := {"pal": pal, "new": fresh, "gifts": 0, "watered": [], "printed": false}
	var acts: Array = json.data.acts if json.data.get("acts") is Array else []
	acts = acts.filter(func(a: Variant) -> bool: return a is Dictionary and (a.get("n") is float or a.get("n") is int) and int(a.n) > int(place.n))
	acts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.n) < int(b.n))
	for act: Dictionary in acts.slice(0, MOST_WATERED + 2):
		match act.get("do"):
			"gift":
				if Friends.is_too_new(sim.content, act.get("gift")):  # It stays unread until this game knows it.
					break
				# Without room it stays unread, and comes in when there is some.
				if out.gifts == 0 and Friends.can_be_given(sim.content, act.get("gift")):
					if Friends.leave_parcel(sim, act.gift, _tile(act), name, now).is_empty():
						break
					out.gifts = 1
			"water":
				var plant := sim.by_uid(int(act.uid)) if act.get("uid") is float or act.get("uid") is int else {}
				if plant.has("stage") and int(plant.stage) == int(act.get("stage", -1)) and sim.care(plant, now):
					out.watered.append(plant.id)
			"print":
				d.prints = d.prints.filter(func(p: Dictionary) -> bool: return p.from != int(pal.uid))
				d.prints.append({"tile": act.tile if act.get("tile") is Array else [2, 4], "from": int(pal.uid), "crab": crab, "t": clampf(float(act.get("at", now)), now - 30.0 * 86400.0, now), "until_utc": now + PRINTS_LAST})
				d.prints = d.prints.slice(-MOST_PRINTS)
				out.printed = true
				sim.state.friends.hosted = int(sim.state.friends.hosted) + 1
		place.n = int(act.n)
		sim.dirty = true
	return out if fresh or out.gifts > 0 or not out.watered.is_empty() or out.printed else {}


static func _tile(act: Dictionary) -> Vector2i:
	var t: Variant = act.get("tile")
	return Vector2i(int(t[0]), int(t[1])) if t is Array and t.size() == 2 and t.all(func(n: Variant) -> bool: return n is float or n is int) else Vector2i(2, 4)


## Tracks that haven't been swept away yet.
static func prints(sim: Sim, now: float) -> Array:
	var d := of(sim)
	var left: Array = d.prints.filter(func(p: Dictionary) -> bool: return now < float(p.until_utc))
	if left.size() != d.prints.size():
		d.prints = left
		sim.dirty = true
	return left
