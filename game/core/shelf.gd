class_name Shelf
extends RefCounted
## A keepsake shelf holds up to four finds, and so do a few other things. Saved on the thing itself as `shows`, and handed
## back when it is put away.

const ROOM := 4
const HOLDERS := ["keepsake_shelf", "old_case", "plate_rack"]


static func shows(item: Dictionary) -> Array:
	return item.get("shows", [])


static func fits(item: Dictionary, id: String) -> bool:
	return item.get("id") in HOLDERS and (item.id != "plate_rack" or id.begins_with("plate:"))


static func put(sim: Sim, item: Dictionary, id: String) -> bool:
	if not fits(item, id) or id not in sim.state.bag.keepsakes or shows(item).size() >= ROOM:
		return false
	sim.state.bag.keepsakes.erase(id)
	item.shows = shows(item) + [id]
	sim.dirty = true
	return true


## One of them back into the satchel. Returns which, or "".
static func take(sim: Sim, item: Dictionary, i: int) -> String:
	if i < 0 or i >= shows(item).size():
		return ""
	var left := shows(item).duplicate()
	var id: String = left.pop_at(i)
	sim.state.bag.keepsakes.append(id)
	if left.is_empty():
		item.erase("shows")
	else:
		item.shows = left
	sim.dirty = true
	return id


static func clear(sim: Sim, item: Dictionary) -> void:
	sim.state.bag.keepsakes.append_array(shows(item))
	item.erase("shows")
