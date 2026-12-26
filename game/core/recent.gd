class_name Recent
extends RefCounted
## What came into the satchel or was taken out of it last, newest first, so that it can be found again at once. Saved in
## state.recent as a list of "kind:id". Something that has run out stays on the list, and shows again when there is more.

const MOST := 24  ## On the list.
const SHOWN := 10  ## At once.


static func ensure(sim: Sim) -> void:
	sim.state.get_or_add("recent", [])


static func note(sim: Sim, kind: String, id: String) -> void:
	var list: Array = sim.state.recent
	var key := "%s:%s" % [kind, id]
	if not list.is_empty() and list[0] == key:
		return
	list.erase(key)
	list.push_front(key)
	if list.size() > MOST:
		list.resize(MOST)
	sim.dirty = true


## How much there is of everything in the satchel, by "kind:id". Wood, stone and the like come in all the time, so they
## are left out.
static func count(sim: Sim) -> Dictionary:
	var bag: Dictionary = sim.state.bag
	var out := {}
	for id: String in bag.gifts:
		out["gift:" + id] = int(bag.gifts[id])
	for id: String in bag.seeds:
		out["seed:" + id] = int(bag.seeds[id])
	for id: String in sim.state.kitchen.dishes:
		out["dish:" + id] = Kitchen.bowls(sim, id)
	for each: Array in [["potted", bag.get("potted", [])], ["stored", bag.stored_items]]:
		for one: Dictionary in each[1]:
			var key := "%s:%s" % [each[0], one.id]
			out[key] = int(out.get(key, 0)) + 1
	for id: String in bag.keepsakes:
		out["keepsake:" + id] = int(out.get("keepsake:" + id, 0)) + 1
	return out


## Whatever there is more of than at the last count has just come in.
static func compare(sim: Sim, before: Dictionary, now: Dictionary) -> void:
	for key: String in now:
		if now[key] > int(before.get(key, 0)):
			note(sim, key.get_slice(":", 0), key.trim_prefix(key.get_slice(":", 0) + ":"))


## Of these things in the satchel, the ones that came or went last.
static func among(sim: Sim, things: Array) -> Array:
	var out := []
	for key: String in sim.state.recent:
		out.append_array(things.filter(func(t: Dictionary) -> bool: return "%s:%s" % [t.kind, t.id] == key))
		if out.size() >= SHOWN:
			break
	return out.slice(0, SHOWN)
