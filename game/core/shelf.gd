class_name Shelf
extends RefCounted
## A keepsake shelf holds up to four finds, and a cabinet eight. Saved on the shelf itself as `shows`, and handed back when it is put away.

const ROOM := 4
const ROOMS := {"keepsake_shelf": ROOM, "cabinet": 8}


## How many finds a thing has places for. None, for most things.
static func room(item: Dictionary) -> int:
	return ROOMS.get(item.get("id"), 0)


static func shows(item: Dictionary) -> Array:
	return item.get("shows", [])


static func put(sim: Sim, item: Dictionary, id: String) -> bool:
	if id not in sim.state.bag.keepsakes or shows(item).size() >= room(item):
		return false
	sim.state.bag.keepsakes.erase(id)
	item.shows = shows(item) + [id]
	sim.dirty = true
	return true


static func clear(sim: Sim, item: Dictionary) -> void:
	sim.state.bag.keepsakes.append_array(shows(item))
	item.erase("shows")
