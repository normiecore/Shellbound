class_name Friends
extends RefCounted
## What people who visit each other may say, do, give and build, and what the home keeps of it. Everything that comes
## from somebody else's phone is checked against the lists here before it is shown or kept. Lists are in data/friends.json.
## Saved in state.friends as {name, visits, hosted}. `name` is an id from the list, never something typed.

const KINDS := ["gift", "dish", "seed", "stored"]  ## What can be given: something picked, a bowl, a seed, a thing.
const PARCEL := "parcel"
const MOST_PARCELS := 12

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/friends.json"))
static var switched_on: Variant = null  ## A test sets this. Otherwise it is `shellbound/friends` in project.godot.


static func on() -> bool:
	return switched_on if switched_on != null else ProjectSettings.get_setting("shellbound/friends", false)


static func ensure(sim: Sim) -> void:
	if not sim.state.has("friends"):
		sim.state.friends = {"name": "", "visits": 0, "hosted": 0}


static func names() -> Array:
	return _data.names


static func gestures() -> Array:
	return _data.gestures


static func phrases() -> Array:
	return _data.phrases


static func builds() -> Array:
	return _data.builds


static func _find(list: Array, id: String) -> String:
	for pair: Array in list:
		if pair[0] == id:
			return pair[1]
	return ""


## The word for a name's id. Somebody whose name isn't on this phone's list is "A friend".
static func name_of(id: String) -> String:
	var found := _find(names(), id)
	return found if found != "" else "A friend"


## Whether a name another phone puts in a sentence could have come from the list.
static func is_said_name(text: String) -> bool:
	var name := text.trim_prefix("the other ")
	return name == "A friend" or names().any(func(n: Array) -> bool: return n[1] == name)


static func phrase(id: String) -> String:
	return _find(phrases(), id)


static func is_gesture(id: String) -> bool:
	return _find(gestures(), id) != ""


static func build(id: String) -> Dictionary:
	for b: Dictionary in builds():
		if b.id == id:
			return b
	return {}


static func say(what: String, fill := {}) -> String:
	return GameName.put_in((_data.words[what] as String).format(fill))


## "Fern", "Fern and Wren", "Fern, Wren and Pip".
static func listed(of: Array) -> String:
	if of.size() < 2:
		return of[0] if of.size() == 1 else "nobody"
	return ", ".join(PackedStringArray(of.slice(0, -1))) + " and " + str(of[-1])


# --- What friends may see -----------------------------------------------------------------------------------------


## The home as friends get it. Words the player has typed stay on their own phone, and so does whatever is nobody else's
## business: the satchel, the diary, the settings.
static func for_friends(state: Dictionary) -> Dictionary:
	var out := state.duplicate(true)
	out.crab.name = ""
	out.events = []
	out.home_snapshots = []
	out.save_id = ""
	out.erase("options")
	out.erase("friends")
	out.bag = {"materials": {"driftwood": 0, "stone": 0, "fibre": 0}, "seeds": {}, "gifts": {}, "keepsakes": [], "stored_items": [], "material_sources": {}, "seed_sources": {}}
	out.erase("crabs")  # Those that are out are told of one by one, without their names.
	if out.has("wardrobe"):
		out.wardrobe.items = out.wardrobe.get("items", []).filter(func(i: Dictionary) -> bool: return i.get("at", "") == "line")
	return out


## What somebody looks like, from what another phone says. Anything unknown is left out.
static func tidy_card(card: Variant, sim: Sim) -> Dictionary:
	var out := {"name": "", "worn": {}, "rosy": false, "crab": {}}
	if not card is Dictionary:
		return out
	out.name = str(card.get("name", ""))
	out.rosy = card.get("rosy") == true
	var worn: Variant = card.get("worn")
	if worn is Dictionary:
		for slot: String in ["head", "neck", "body", "feet"]:
			var w: Variant = worn.get(slot)
			if w is Dictionary and Wardrobe.garments().has(str(w.get("id", ""))) and Wardrobe.about(w.id).slot == slot:
				out.worn[slot] = {"id": w.id, "dye": w.dye if w.get("dye") is String and Wardrobe.dyes().has(w.dye) else ""}
	out.crab = tidy_crab(card.get("crab"), sim)
	return out


## A small crab as other phones may show it, or {}.
static func tidy_crab(c: Variant, sim: Sim) -> Dictionary:
	if not c is Dictionary or not sim.crabs.kinds.has(str(c.get("kind", ""))):
		return {}
	var age: String = c.age if str(c.get("age", "")) in ["little", "grown", "grand"] else "little"
	var shell: String = c.shell if age == "grand" and str(c.get("shell", "")) in ["smooth", "ridged"] else ("smooth" if age == "grand" else "")
	return {"kind": c.kind, "age": age, "shell": shell, "glaze": clampi(int(c.get("glaze", 0)), 0, int(sim.crabs.rules.glazes_per_kind) - 1), "name": "", "for_uid": -1, "ready_utc": null, "shared": 0, "last_day": "", "extra_day": ""}


# --- Giving -------------------------------------------------------------------------------------------------------


## Whether this can be somebody's present. Only things both phones know.
static func can_be_given(content: Content, gift: Variant) -> bool:
	if not gift is Dictionary or gift.get("kind") not in KINDS or not gift.get("id") is String:
		return false
	match gift.kind:
		"gift", "seed": return content.plants.has(gift.id)
		"dish": return Kitchen.dishes().has(gift.id)
		"stored": return content.objects.has(gift.id) and gift.id != PARCEL
	return false


## Takes it out of the giver's satchel. Called once it has arrived, or it could be lost on the way.
static func let_go(sim: Sim, gift: Dictionary) -> bool:
	var bag: Dictionary = sim.state.bag
	match gift.kind:
		"gift": return sim.give_away(gift.id)
		"dish": return Kitchen.take_bowl(sim, gift.id)
		"seed":
			if int(bag.seeds.get(gift.id, 0)) < 1:
				return false
			bag.seeds[gift.id] = int(bag.seeds[gift.id]) - 1
			if bag.seeds[gift.id] == 0:
				bag.seeds.erase(gift.id)
			sim.dirty = true
			return true
		"stored":
			var had := not sim._take_stored(gift.id).is_empty()
			sim.dirty = sim.dirty or had
			return had
	return false


## Takes it out of the satchel and keeps it by until the other phone answers, so that nothing on its way can be eaten,
## planted or given a second time. It is saved with the home. Returns what was taken, or {} if there is none.
static func send_off(sim: Sim, gift: Dictionary) -> Dictionary:
	var sent := {"kind": gift.kind, "id": gift.id}
	if gift.kind == "stored":
		sent.item = sim._take_stored(gift.id)
		if sent.item.is_empty():
			return {}
	elif not let_go(sim, gift):
		return {}
	sim.state.friends.get_or_add("on_way", []).append(sent)
	sim.dirty = true
	return sent


## The answer has come. What did not arrive goes back where it was.
static func settle(sim: Sim, sent: Dictionary, arrived: bool) -> void:
	var on_way: Array = sim.state.friends.get("on_way", [])
	on_way.erase(sent)
	if on_way.is_empty():
		sim.state.friends.erase("on_way")
	if not arrived and sent.has("item"):
		sim.state.bag.stored_items.append(sent.item)
	elif not arrived:
		receive(sim, sent)
	sim.dirty = true


## Nobody is there to answer any more, for example because the game was closed.
static func bring_all_back(sim: Sim) -> void:
	for sent: Dictionary in sim.state.friends.get("on_way", []).duplicate():
		settle(sim, sent, false)


## How many of it the satchel holds.
static func held(sim: Sim, gift: Dictionary) -> int:
	match gift.kind:
		"gift": return int(sim.state.bag.gifts.get(gift.id, 0))
		"dish": return Kitchen.bowls(sim, gift.id)
		"seed": return int(sim.state.bag.seeds.get(gift.id, 0))
		"stored": return sim.stored_count(gift.id)
	return 0


static func receive(sim: Sim, gift: Dictionary) -> void:
	var bag: Dictionary = sim.state.bag
	match gift.kind:
		"gift": bag.gifts[gift.id] = int(bag.gifts.get(gift.id, 0)) + 1
		"dish": Kitchen.give_bowl(sim, gift.id)
		"seed":
			bag.seeds[gift.id] = int(bag.seeds.get(gift.id, 0)) + 1
			bag.seed_sources.get_or_add(gift.id, sim.state.crab.place)
		"stored":
			var item := {"id": gift.id, "from_place": sim.state.crab.place, "skin": null}
			if gift.has("by"):
				item.by = tidy_names(gift.by)
				item.built_utc = float(gift.get("built_utc", 0.0))
			bag.stored_items.append(item)
	sim.dirty = true


static func tidy_names(ids: Variant) -> Array:
	return ids.filter(func(id: Variant) -> bool: return id is String and _find(names(), id) != "").slice(0, 4) if ids is Array else []


static func thing_name(content: Content, gift: Dictionary) -> String:
	match gift.kind:
		"gift": return content.plants.get(gift.id, {}).get("gift", "something")
		"dish": return "a bowl of " + Kitchen.about(gift.id).name.to_lower()
		"seed": return "a %s seed" % content.name_of(gift.id).to_lower()
	return "a " + content.name_of(gift.id).to_lower()


# --- Parcels ------------------------------------------------------------------------------------------------------


## A present stands where it was left until the host opens it. {} if there is no room.
static func leave_parcel(sim: Sim, gift: Dictionary, near: Vector2i, from: String, now: float, avoid := {}) -> Dictionary:
	if sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == PARCEL).size() >= MOST_PARCELS:
		return {}
	var tile: Variant = room_for(sim, PARCEL, near, avoid)
	if tile == null:
		return {}
	var item := {"id": PARCEL, "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null, "gift": {"kind": gift.kind, "id": gift.id}, "from": from}
	sim.state.home.items.append(item)
	sim.dirty = true
	return item


## Opens it into the satchel. Returns the gift, or {} if this is no parcel.
static func open_parcel(sim: Sim, item: Dictionary) -> Dictionary:
	if item.get("id") != PARCEL or not item in sim.state.home.items:
		return {}
	var gift: Dictionary = item.get("gift", {})
	sim.state.home.items.erase(item)
	if can_be_given(sim.content, gift):
		receive(sim, gift)
	sim.dirty = true
	return gift


## The nearest place a thing fits, or null. `avoid` holds tiles to keep clear.
static func room_for(sim: Sim, id: String, near: Vector2i, avoid := {}) -> Variant:
	var best: Variant = null
	var least := INF
	for level: String in sim.state.home.terraces:
		var r: Rect2i = Content.TERRACE_RECTS.get(level, Rect2i())
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var t := Vector2i(x, y)
				if not sim.can_place(id, t, 0):
					continue
				var cells := sim.cells(id, t, 0)
				if cells.any(func(c: Vector2i) -> bool: return avoid.has(c)):
					continue
				var far := INF
				for c in cells:
					far = minf(far, (c - near).length_squared())
				if sim.terrace_of(near) != level:
					far += 30.0
				if far < least:
					least = far
					best = t
	return best


# --- Building together --------------------------------------------------------------------------------------------


## A building site is only kept in memory: {id, tile, turn, done, need, by}. Nothing is spent, so nothing can be lost.
static func new_site(id: String, tile: Vector2i) -> Dictionary:
	return {"id": id, "tile": [tile.x, tile.y], "turn": 0, "done": 0, "need": int(build(id).steps), "by": []}


## One pair of hands does one step. The last one waits until two different people have helped. Returns whether it counted.
static func help(site: Dictionary, who: String) -> bool:
	if site.is_empty() or is_done(site):
		return false
	if who not in site.by:
		site.by.append(who)
	if int(site.done) == int(site.need) - 1 and site.by.size() < 2:
		return false
	site.done = int(site.done) + 1
	return true


static func is_done(site: Dictionary) -> bool:
	return int(site.done) >= int(site.need)


## The finished thing goes into the home, with the names of everybody who helped.
static func finish(sim: Sim, site: Dictionary, by: Array, now: float) -> Dictionary:
	var tile := Vector2i(int(site.tile[0]), int(site.tile[1]))
	var item := {"id": site.id, "from_place": sim.state.crab.place, "skin": null, "by": tidy_names(by), "built_utc": now}
	if sim.can_place(site.id, tile, int(site.turn)):
		item.merge({"uid": sim._uid(), "tile": [tile.x, tile.y], "turn": int(site.turn), "placed_utc": now, "placed_at": sim.state.crab.place, "memory": null})
		sim.state.home.items.append(item)
	else:  # Something has been put there since. It waits in the satchel.
		sim.state.bag.stored_items.append(item)
	sim._event("built_together", site.id, now)
	sim.dirty = true
	return item
