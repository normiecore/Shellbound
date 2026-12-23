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
##   pals    friends: {uid, code, name, since_utc, slot, n, sent, tried, acts, seen_utc, visited_utc}. `slot` is my place at their
##           door, `acts` what I left that they may not have found, `seen_utc` when their home was last kept. `n` is the
##           last thing I did, `sent` the last that is surely at their door and `tried` the last that may be.
##   door    what has been read at each place by my own door: {"0": {code, n}}
##   let_go  codes of people who are friends no longer
##   prints  tracks left by visitors: {tile, from, crab, t, until_utc}
##   gone    records of mine in iCloud that are to be taken away
##   back    presents of mine that were taken away from a door again: {note, home, to, slot, n, gift}. See `bring_back`.
##   paired  codes that have already brought half a shell and a scarf

const LETTERS := "23456789BCDFGHJKLMNPQRSTVWXYZ"  ## No vowels, so no code is a word, and nothing that looks like something else.
const LONG := 9  ## The last letter is worked out from the others, so a slip of the thumb is noticed.
const PLACES := 12  ## By each door, and so the most friends.
const HOME_FOR := 20.0 * 3600.0  ## A friend who was at home this recently has a light on, and the shells glow.
const PRINTS_LAST := 3.0 * 86400.0
const MOST_PRINTS := 3
const MOST_WATERED := 6
const MOST := 1e12  ## Larger than any time. A number from another phone is never more.
const HALF := "half_shell"
const BEACH := "friend:"  ## Whoever waits on a friend's beach is kept under this and the friend's number.
const EMPTY := {"code": "", "pals": [], "door": {}, "let_go": [], "prints": [], "paired": [], "gone": [], "back": [], "next_uid": 1}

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


## Whether this is one of the friends of the home that is open now, and not of one that was open before.
static func knows(sim: Sim, pal: Dictionary) -> bool:
	return pals(sim).any(func(p: Dictionary) -> bool: return is_same(p, pal))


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
	var pal := {"uid": int(d.next_uid), "code": code, "name": name, "since_utc": now, "slot": -1, "n": 0, "sent": 0, "tried": 0, "acts": [], "seen_utc": null, "visited_utc": null}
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
	_take_back(sim, pal)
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
	for pal: Dictionary in d.pals:
		_take_back(sim, pal)
	d.code = ""
	d.door = {}
	for pal: Dictionary in d.pals:
		pal.slot = -1
		pal.sent = pal.n
	sim.dirty = true


## My note is on its way out, and there may be a present in it. One that never went is mine again at once. One that may
## have been at their door waits in `back` until it is known whether they had found it.
static func _take_back(sim: Sim, pal: Dictionary) -> void:
	var d := of(sim)
	for act: Dictionary in pal.acts:
		if act.do != "gift":
			continue
		if int(pal.slot) < 0 or int(act.n) > int(pal.get("tried", pal.n)):
			Friends.receive(sim, act.gift)
		else:
			d.back.append({"note": door_record(pal.code, int(pal.slot)), "home": pal.code, "to": _mark(d.code, pal.code), "slot": int(pal.slot), "n": int(act.n), "gift": act.gift})
	pal.acts = []
	sim.dirty = true


## The note is gone from their door. `read` is what their home says it has read, or nothing if there is no home.
static func bring_back(sim: Sim, b: Dictionary, read: Dictionary) -> void:
	of(sim).back.erase(b)
	sim.dirty = true
	var place: Dictionary = read.get(str(int(b.slot)), {})
	if place.get("to") != int(b.to) or int(place.n) < int(b.n):
		Friends.receive(sim, b.gift)


static func name_of(pal: Dictionary) -> String:
	return Friends.name_of(str(pal.get("name", "")))


## A second friend of the same name is "the other Wren".
static func called(sim: Sim, pal: Dictionary) -> String:
	for other: Dictionary in pals(sim):
		if other == pal:
			break
		if other.name == pal.name:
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
		read[slot] = {"n": int(d.door[slot].n), "to": _mark(d.door[slot].code, d.code)}
	var crabs := sim.crabs.out().map(func(c: Dictionary) -> Dictionary: return {"kind": c.kind, "age": c.age, "shell": c.shell, "glaze": int(c.glaze)})
	return JSON.stringify({"v": 1, "name": _known_name(sim.state.friends.name), "tide": home_tide(sim), "read": read, "crabs": crabs, "home": Party.pack(as_seen(sim.state, sim))})


## Whose note was read, as a number only they can tell is theirs. Their code would let anybody visit them.
static func _mark(whose: String, at_home: String) -> int:
	return hash(whose + at_home) % 1000000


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
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) != 1 or not json.data.get("home") is String:
		return {}
	var state := as_seen(Party.unpack(json.data.home), sim)
	if state.is_empty():
		return {}
	var read := {}
	if json.data.get("read") is Dictionary:
		for slot in PLACES:
			var place: Variant = json.data.read.get(str(slot))
			if place is Dictionary:
				read[str(slot)] = {"n": _whole(place.get("n")), "to": _whole(place.get("to"), -1)}
	var crabs := []
	for c: Variant in (json.data.crabs if json.data.get("crabs") is Array else []).slice(0, int(sim.crabs.rules.out_at_home_max)):
		var known := Friends.tidy_crab(c, sim)
		if not known.is_empty():
			known.uid = crabs.size() + 1
			crabs.append(known)
	return {"name": _known_name(json.data.get("name")), "read": read, "crabs": crabs, "state": state,
		"tide": common_first(sim.crabs, json.data.tide if json.data.get("tide") is Array else [], hash(who))}


## A whole number from somewhere else. `otherwise` is for whatever isn't one.
static func _whole(n: Variant, otherwise := 0) -> int:
	return int(clampf(n, -MOST, MOST)) if n is float or n is int else otherwise


## A time from somewhere else, or null.
static func _time(t: Variant) -> Variant:
	return clampf(t, -MOST, MOST) if t is float or t is int else null


## The id of a name on our own list, or "". Nothing else is ever kept or passed on.
static func _known_name(id: Variant) -> String:
	return "".join(PackedStringArray(Friends.tidy_names([id])))


static func _part(of_what: Dictionary, key: String) -> Dictionary:
	return of_what[key] if of_what.get(key) is Dictionary else {}


static func _list(of_what: Dictionary, key: String) -> Array:
	return of_what[key] if of_what.get(key) is Array else []


## What a visitor sees of a home, and nothing else. It is put together piece by piece on top of an empty home, both when
## it is kept and when it is read. So nothing goes along by accident, and nothing comes that can't be drawn or walked
## round. {} if it makes no sense.
static func as_seen(state: Dictionary, sim: Sim) -> Dictionary:
	var home := _part(state, "home")
	var crab := _part(state, "crab")
	if home.is_empty() or not Island.ORDER.has(crab.get("place")) or "terrace_1" not in _list(home, "terraces") or not home.get("items") is Array or not home.get("plants") is Array:
		return {}
	var fresh := Sim.new(sim.content, 1)
	fresh.start_new(0.0)
	var out := fresh.state
	out.last_seen_utc = float(_whole(state.get("last_seen_utc")))
	out.visit = {"started_utc": float(_whole(_part(state, "visit").get("started_utc"))), "number": maxi(_whole(_part(state, "visit").get("number"), 1), 1), "creature_stepped": false}
	out.bag.stored_items = []
	out.home.terraces = Content.TERRACE_RECTS.keys().filter(func(id: String) -> bool: return id in home.terraces)
	out.home.items = _things_seen(home.items, sim.content, out.home.terraces, _item_seen)
	out.home.plants = _things_seen(home.plants, sim.content, out.home.terraces, _plant_seen)
	out.crab.merge(_crab_seen(crab), true)
	for id: String in sim.content.creatures:
		var c := _part(_part(state, "creatures"), id)
		if c.get("step") in sim.content.rules.creature_steps:
			out.creatures[id] = {"step": c.step, "since_utc": float(_whole(c.get("since_utc"))), "home_uid": null}
	# How their beaches have turned out.
	for id: String in sim.content.choices:
		var made: Variant = _part(state, "choices").get(id)
		if made in [sim.content.choices[id].a.id, sim.content.choices[id].b.id]:
			out.choices[id] = made
	out.secrets = sim.content.secrets.keys().filter(func(id: String) -> bool: return id in _list(state, "secrets"))
	out.places = {"washing_cove": {"refills_utc": 0.0, "spots": [], "visits": clampi(_whole(_part(_part(state, "places"), "washing_cove").get("visits")), 0, 6)}}
	out.wardrobe.items = _washing_seen(_list(_part(state, "wardrobe"), "items"))
	return out


## Where things can't be, or a second one on top of the first, they are left out. So there is an end to how many there are.
static func _things_seen(from: Array, content: Content, terraces: Array, seen: Callable) -> Array:
	var out := []
	var had := {}
	for thing: Variant in from:
		if not thing is Dictionary or not thing.get("id") is String or not (thing.get("uid") is int or thing.get("uid") is float) or _list(thing, "tile").size() != 2:
			continue
		var tile := _tile(thing)
		var uid := _whole(thing.uid)
		var spot := [tile, content.is_ground(thing.id)]
		if had.has(uid) or had.has(spot) or not terraces.any(func(id: String) -> bool: return Content.TERRACE_RECTS[id].has_point(tile)):
			continue
		var more: Dictionary = seen.call(thing, content)
		if more.is_empty():
			continue
		had[uid] = true
		had[spot] = true
		more.merge({"id": thing.id, "uid": uid, "tile": [tile.x, tile.y]})
		out.append(more)
	return out


static func _item_seen(item: Dictionary, content: Content) -> Dictionary:
	if not content.objects.has(item.id):
		return {}
	var out := {"turn": posmod(_whole(item.get("turn")), 4)}
	if item.get("on") is bool:
		out.on = item.on
	var held := _part(item, "holds")
	if held.get("id") is String and (is_same(held.get("kind"), "keepsake") and _is_keepsake(held.id, content) or held.get("kind") in ["dish", "gift"] and Friends.can_be_given(content, held)):
		out.holds = {"kind": held.kind, "id": held.id}
	if item.get("shows") is Array:
		out.shows = item.shows.filter(_is_keepsake.bind(content)).slice(0, Shelf.ROOM)
	if item.get("by") is Array:
		out.by = Friends.tidy_names(item.by)
		out.built_utc = float(maxi(_whole(item.get("built_utc")), 0))
	return out


static func _is_keepsake(id: Variant, content: Content) -> bool:
	return id is String and (content.secrets.has(id) or id in Berg.KEEPSAKES or id.begins_with("k_") and id.length() < 20)


static func _plant_seen(plant: Dictionary, content: Content) -> Dictionary:
	if not content.plants.has(plant.id):
		return {}
	return {"stage": clampi(_whole(plant.get("stage")), 0, int(content.rules.growth_stages)), "cared_this_stage": is_same(plant.get("cared_this_stage"), true),
		"stage_ready_utc": _time(plant.get("stage_ready_utc")), "gift_ready_utc": _time(plant.get("gift_ready_utc"))}


static func _crab_seen(crab: Dictionary) -> Dictionary:
	var walks: bool = is_same(crab.get("state"), "walking") and Island.ORDER.has(crab.get("next_place")) and _time(crab.get("walk_started_utc")) != null
	return {"place": crab.place, "state": "walking" if walks else "resting", "next_place": crab.next_place if walks else null,
		"walk_started_utc": _time(crab.walk_started_utc) if walks else null}


## Only what hangs on a line.
static func _washing_seen(items: Array) -> Array:
	var out := []
	for w: Variant in items.slice(0, 200):
		if w is Dictionary and is_same(w.get("at"), "line") and w.get("id") is String and Wardrobe.garments().has(w.id) and _whole(w.get("peg"), -1) in range(Wardrobe.PEGS):
			out.append({"uid": out.size() + 1, "id": w.id, "dye": w.dye if w.get("dye") is String and Wardrobe.dyes().has(w.dye) else null, "at": "line",
				"line_uid": _whole(w.get("line_uid"), -1), "peg": _whole(w.peg), "hung_utc": 0.0, "worn_utc": null})
	return out


# --- What a visitor leaves ----------------------------------------------------------------------------------------------


static func _next_n(pal: Dictionary, now: float) -> int:
	pal.n = maxi(int(pal.n) + 1, int(now))  # Later than anything from before, even on a new phone.
	return pal.n


## The copy says how far my note has been read. What has been found needn't be said again. After an older copy of my own
## home was brought back it also knows better than I do which place is mine, and how far I had counted.
static func take_read(sim: Sim, pal: Dictionary, copy: Dictionary) -> void:
	var me := _mark(of(sim).code, pal.code)
	var mine: Array = copy.read.keys().filter(func(slot: String) -> bool: return int(copy.read[slot].to) == me)  # Not those of whoever had my place before.
	mine.sort_custom(func(a: String, b: String) -> bool: return int(copy.read[a].n) > int(copy.read[b].n))
	for slot: String in mine:
		var place: Dictionary = copy.read[slot]
		if int(pal.slot) < 0:
			pal.slot = int(slot)
		if int(place.n) > int(pal.n):
			if int(pal.sent) == int(pal.n):
				pal.sent = int(place.n)
			pal.n = int(place.n)
			sim.dirty = true
		if int(slot) == int(pal.slot):
			var left: Array = pal.acts.filter(func(a: Dictionary) -> bool: return int(a.n) > int(place.n))
			if left.size() != pal.acts.size():
				pal.acts = left
				sim.dirty = true


## Whether the copy shows that my whole note was read. If not, it may never have come, and can be sent again without harm.
static func was_read(sim: Sim, pal: Dictionary, copy: Dictionary) -> bool:
	return pal.acts.is_empty() and int(copy.read.get(str(int(pal.slot)), {}).get("to", -1)) == _mark(of(sim).code, pal.code)


## My note is about to go to this place. It is written down first, because if the answer is lost or the game is closed the
## note may be there all the same, and a second one somewhere else would be read as well.
static func claim(sim: Sim, pal: Dictionary, slot: int) -> void:
	pal.slot = slot
	pal.tried = maxi(int(pal.get("tried", 0)), int(pal.n))
	of(sim).gone.erase(door_record(pal.code, slot))
	sim.dirty = true


## My place turned out to belong to another Apple Account, perhaps the one this phone had before. What still stands there
## will be found there, so it isn't said again at another place.
static func move_place(sim: Sim, pal: Dictionary, standing: String) -> void:
	var json := JSON.new()
	var there := _list(json.data, "acts") if json.parse(standing) == OK and json.data is Dictionary else []
	pal.acts = pal.acts.filter(func(a: Dictionary) -> bool:
		return not there.any(func(b: Variant) -> bool: return b is Dictionary and _whole(b.get("n")) == int(a.n) and is_same(b.get("do"), a.do)))
	pal.slot = -1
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
	if watered.size() < MOST_WATERED and not watered.any(func(a: Dictionary) -> bool: return int(a.uid) == int(plant.uid) and int(a.stage) == int(plant.stage)):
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
	return JSON.stringify({"v": 1, "from": of(sim).code, "name": _known_name(sim.state.friends.name), "crab": crab.get("kind", ""), "acts": pal.acts})


## Reads one of the notes at my door. Returns what came of it: {pal, new, gifts, watered, printed}, or {} for nothing new.
static func read_note(sim: Sim, slot: int, text: String, now: float) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or _whole(json.data.get("v")) != 1:
		return {}
	var d := of(sim)
	var code := str(json.data.get("from", ""))
	if d.code == "" or code == d.code or read_code(code) != code or code in d.let_go:
		return {}
	var pal := find_pal(sim, code)
	var name := _known_name(json.data.get("name"))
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
	var acts := _list(json.data, "acts").slice(0, 50)
	acts = acts.filter(func(a: Variant) -> bool: return a is Dictionary and _whole(a.get("n"), -1) > int(place.n))
	acts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _whole(a.n) < _whole(b.n))
	for act: Dictionary in acts.slice(0, MOST_WATERED + 2):
		match act.get("do"):
			"gift":
				# Without room it stays unread, and comes in when there is some.
				if out.gifts == 0 and Friends.can_be_given(sim.content, act.get("gift")):
					if Friends.leave_parcel(sim, act.gift, _tile(act), name, now).is_empty():
						break
					out.gifts = 1
			"water":
				var plant := sim.by_uid(_whole(act.get("uid"), -1))
				if plant.has("stage") and int(plant.stage) == _whole(act.get("stage"), -1) and sim.care(plant, now):
					out.watered.append(plant.id)
			"print":
				d.prints = d.prints.filter(func(p: Dictionary) -> bool: return p.from != int(pal.uid))
				var tile := _tile(act)
				d.prints.append({"tile": [tile.x, tile.y], "from": int(pal.uid), "crab": crab, "t": clampf(_whole(act.get("at"), int(now)), now - 30.0 * 86400.0, now), "until_utc": now + PRINTS_LAST})
				d.prints = d.prints.slice(-MOST_PRINTS)
				out.printed = true
				sim.state.friends.hosted = int(sim.state.friends.hosted) + 1
		place.n = _whole(act.n)
		sim.dirty = true
	return out if fresh or out.gifts > 0 or not out.watered.is_empty() or out.printed else {}


static func _tile(act: Dictionary) -> Vector2i:
	var t := _list(act, "tile")
	return Vector2i(clampi(_whole(t[0], 2), -40, 40), clampi(_whole(t[1], 4), -40, 40)) if t.size() == 2 else Vector2i(2, 4)


## Tracks that haven't been swept away yet.
static func prints(sim: Sim, now: float) -> Array:
	var d := of(sim)
	var left: Array = d.prints.filter(func(p: Dictionary) -> bool: return now < float(p.until_utc))
	if left.size() != d.prints.size():
		d.prints = left
		sim.dirty = true
	return left
