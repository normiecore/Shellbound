class_name Carry
extends RefCounted
## How much of what things are built of goes along on one outing, and where it is put afterwards. Only wood, stone, grass
## and the others in core/materials.gd are counted, one for each piece, and only those picked up since going ashore.
## Seeds, flowers, food, clothes, presents and whatever is found once are never counted and never refused.
##
## Everything owned is in state.bag.materials all the while, so nothing is ever lost and all of it can be used from
## anywhere. What is counted here is `sim.carried`, which isn't saved: at home everything is taken out at once, into the
## storehouse, or onto a pile in the garden until there is one. Neither is ever full.
## How much: "gathering" in content.json.

const PILE := "loose_pile"
const STORE := "storehouse"
const PILE_FROM := 12  ## So much there is before it is worth a pile.


## What fits on this outing. There is a basket to take along in a storehouse, wherever that is.
static func most(sim: Sim) -> int:
	return int(sim.content.rules.gathering.carry_with_basket if has_basket(sim) else sim.content.rules.gathering.carry)


static func has_basket(sim: Sim) -> bool:
	return stands(sim, STORE) or sim.stored_count(STORE) > 0


static func stands(sim: Sim, id: String) -> bool:
	return not where(sim, id).is_empty()


## The storehouse or the pile in the garden, or {}.
static func where(sim: Sim, id: String) -> Dictionary:
	for item: Dictionary in Rooms.garden(sim).items:
		if item.id == id:
			return item
	return {}


static func carrying(sim: Sim) -> int:
	return sim.carried.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)


## The last heap goes in whole, so there may be a little more in it than fits.
static func is_full(sim: Sim) -> bool:
	return sim.ashore and carrying(sim) >= most(sim)


## Whether something is counted. One of a kind isn't: nobody should have to leave that behind.
static func counts(kind: String) -> bool:
	return kind in Materials.ALL and not Materials.SPECIAL.has(kind)


## Whether this has to stay where it is for now. `kind` is written as it lies ashore: "stone", "seed:taro", or a plant.
static func is_refused(sim: Sim, kind: String) -> bool:
	return counts(kind) and is_full(sim)


static func add(sim: Sim, kind: String, n: int) -> void:
	if sim.ashore and counts(kind):
		sim.carried[kind] = int(sim.carried.get(kind, 0)) + n


## How full it looks: 0 with room in it, 1 from half, 2 when nothing more goes in.
static func looks(sim: Sim) -> int:
	var part := carrying(sim) / float(most(sim))
	return 2 if part >= 1.0 else 1 if part >= 0.5 else 0


## Takes everything out at home, and returns what it was.
static func unload(sim: Sim) -> Dictionary:
	var out := sim.carried
	sim.carried = {}
	return out


## A pile where there is none yet and enough to put on it. One that was put away stays away. Returns the new one, or {}.
static func begin_pile(sim: Sim, now: float, near: Vector2i, avoid := {}) -> Dictionary:
	if Rooms.is_inside(sim) or not sim.seen("made") or sim.is_first_visit() or has_basket(sim) or stands(sim, PILE) or sim.stored_count(PILE) > 0 or owned(sim) < PILE_FROM:
		return {}
	var tile: Variant = Friends.room_for(sim, PILE, near, avoid)
	if tile == null:  # The garden is full. It all goes on lying in the satchel, where nobody misses it.
		return {}
	var item := {"id": PILE, "from_place": sim.state.crab.place, "skin": null, "uid": sim._uid(), "tile": [tile.x, tile.y], "turn": 0,
		"placed_utc": now, "placed_at": sim.state.crab.place, "memory": null}
	sim.state.home.items.append(item)
	sim.dirty = true
	return item


## With a storehouse there is no need of a pile any more. Returns the one that has gone, or {}.
static func end_pile(sim: Sim) -> Dictionary:
	if Rooms.is_inside(sim) or not stands(sim, STORE):
		return {}
	sim.state.bag.stored_items = sim.state.bag.stored_items.filter(func(i: Dictionary) -> bool: return i.id != PILE)
	var pile := where(sim, PILE)
	if not pile.is_empty():
		sim.state.home.items.erase(pile)
		sim.dirty = true
	return pile


## Everything there is to build with, of all kinds.
static func owned(sim: Sim) -> int:
	return sim.state.bag.materials.values().reduce(func(sum: int, n: Variant) -> int: return sum + int(n), 0)
