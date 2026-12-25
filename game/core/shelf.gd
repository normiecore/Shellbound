class_name Shelf
extends RefCounted
## A keepsake shelf holds up to four finds, a cabinet eight, and a few other things some too. Saved on the thing itself as
## `shows`, and handed back when it is put away. On some of them each find has a place the player chose: `spots`, a list as
## long as `shows`. Without it, or when it makes no sense, they stand in order, as in homes from before there was one.
## A table has one place for a dish, a flower or a find (`holds`, see Sim.set_on) and these for finds beside it.

const ROOM := 4
const ROOMS := {"keepsake_shelf": ROOM, "cabinet": 8, "old_case": ROOM, "plate_rack": ROOM, "table": 3, "low_table": 3, "hung_keepsake_shelf": ROOM}
const CHOSEN := ["keepsake_shelf", "cabinet", "table", "low_table", "hung_keepsake_shelf"]  ## Where the player chooses the place. See play/shelf_view.gd.


## How many finds a thing has places for. None, for most things.
static func room(item: Dictionary) -> int:
	return ROOMS.get(item.get("id"), 0)


static func shows(item: Dictionary) -> Array:
	return item.get("shows", [])


## The place each find stands in, in the order of `shows`.
static func spots(item: Dictionary) -> Array:
	var many := shows(item).size()
	var out := []
	var kept: Variant = item.get("spots") if item.get("id") in CHOSEN else null
	if kept is Array and kept.size() == many:
		for spot: Variant in kept:
			if (spot is int or spot is float) and int(spot) >= 0 and int(spot) < room(item) and int(spot) not in out:
				out.append(int(spot))
	return out if out.size() == many else range(many)


static func fits(item: Dictionary, id: String) -> bool:
	return room(item) > 0 and (item.id != "plate_rack" or id.begins_with("plate:"))


## Into place `spot`, or the first that is free.
static func put(sim: Sim, item: Dictionary, id: String, spot := -1) -> bool:
	if not fits(item, id) or id not in sim.state.bag.keepsakes or shows(item).size() >= room(item):
		return false
	var taken := spots(item)
	if spot < 0 or spot >= room(item) or spot in taken:
		spot = range(room(item)).filter(func(i: int) -> bool: return i not in taken)[0]
	sim.state.bag.keepsakes.erase(id)
	_keep(sim, item, shows(item) + [id], taken + [spot])
	return true


## One of them back into the satchel. Returns which, or "".
static func take(sim: Sim, item: Dictionary, i: int) -> String:
	if i < 0 or i >= shows(item).size():
		return ""
	var left := shows(item).duplicate()
	var where := spots(item)
	var id: String = left.pop_at(i)
	where.remove_at(i)
	sim.state.bag.keepsakes.append(id)
	_keep(sim, item, left, where)
	return id


static func _keep(sim: Sim, item: Dictionary, all: Array, where: Array) -> void:
	item.shows = all
	item.spots = where
	if all.is_empty():
		item.erase("shows")
	if item.id not in CHOSEN or where == range(where.size()):
		item.erase("spots")
	sim.dirty = true


static func clear(sim: Sim, item: Dictionary) -> void:
	sim.state.bag.keepsakes.append_array(shows(item))
	item.erase("shows")
	item.erase("spots")


## How large a find is drawn there: never so large that it reaches into the next place or through the board above.
static func scale_of(item: Dictionary, size: Vector3) -> float:
	var most := [0.7, 0.34, 0.5] if item.id == "table" else [0.85, 0.40, 0.38]
	return minf(most[0], minf(most[1] / maxf(maxf(size.x, size.z), 0.01), most[2] / maxf(size.y, 0.01)))


# --- By place, for whatever the player chooses the place on -------------------------------------------------------


## All the places, in the thing's own space. A table's first is the one for a dish.
static func places(item: Dictionary) -> Array:
	if item.get("id") not in CHOSEN:
		return []
	return ([ObjectModels.PLATE] if item.id == "table" else []) + ObjectModels.shelf(item.id)


## What is in a place: {kind, id}, or {}.
static func at(item: Dictionary, place: int) -> Dictionary:
	if item.get("id") == "table":
		if place == 0:
			return item.holds if item.get("holds") != null else {}
		place -= 1
	var i := spots(item).find(place)
	return {"kind": "keepsake", "id": shows(item)[i]} if i >= 0 else {}


## Whether this could go there now.
static func takes(item: Dictionary, place: int, kind: String) -> bool:
	return place >= 0 and place < places(item).size() and at(item, place).is_empty() and (kind == "keepsake" or item.id == "table" and place == 0)


## The first place this could go, or -1.
static func first_free(item: Dictionary, kind: String) -> int:
	for place in places(item).size():
		if takes(item, place, kind):
			return place
	return -1


static func set_at(sim: Sim, item: Dictionary, place: int, kind: String, id: String) -> bool:
	if not takes(item, place, kind):
		return false
	if item.id == "table":
		return sim.set_on(item, kind, id) if place == 0 else put(sim, item, id, place - 1)
	return put(sim, item, id, place)


## Back into the satchel. Returns {kind, id}, or {}.
static func take_at(sim: Sim, item: Dictionary, place: int) -> Dictionary:
	var was := at(item, place)
	if was.is_empty():
		return {}
	if item.id == "table" and place == 0:
		return sim.take_held(item)
	take(sim, item, spots(item).find(place - int(item.id == "table")))
	return was
