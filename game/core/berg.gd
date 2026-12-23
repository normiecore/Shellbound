class_name Berg
extends RefCounted
## The rules for cold places and the iceberg that visits. Being warm finds one thing more. Being cold costs nothing.
## Saved in state.berg as {place, since_utc, until_utc, next_utc, taken: [], finds: []}. No place means it is not here.

const DAY := 86400.0
const STAYS := 2.0 * DAY
const EVERY := 10.0 * DAY
const FIRST_BY := 2.9 * DAY  ## It comes by now even for someone with nothing warm. A day after the whale can.
const KEEPSAKES := ["k_glass_float", "k_ice_bell", "k_blue_feather", "k_old_mitten"]
const FOR_THE_WARM := 2  ## The find that only turns up for someone who is warm.


static func ensure(sim: Sim) -> void:
	if not sim.state.has("berg"):
		sim.state.berg = {"place": null, "since_utc": null, "until_utc": null, "next_utc": null, "taken": [], "finds": []}


static func is_at(sim: Sim, place: String) -> bool:
	return sim.state.get("berg", {}).get("place") == place


## Whether it can be seen and felt from home.
static func is_near(sim: Sim) -> bool:
	return not sim.is_walking() and is_at(sim, sim.state.crab.place)


## It arrives only at the start of a visit, so nobody sees it appear, and never leaves with somebody standing on it, or
## while the crab is still walking away from it.
static func step(sim: Sim, now: float, new_visit: bool) -> void:
	var b: Dictionary = sim.state.berg
	if b.place != null:
		if now >= float(b.until_utc) and not sim.ashore and (new_visit or not sim.is_walking() and not is_near(sim)):
			b.next_utc = float(b.since_utc) + EVERY
			b.place = null
			sim.dirty = true
		else:
			return
	if not new_visit:
		return
	var due: bool = now >= float(b.next_utc) if b.next_utc != null else (Wardrobe.has_made_warm(sim) or now - float(sim.state.created_utc) >= FIRST_BY)
	if due:
		arrive(sim, now)


static func arrive(sim: Sim, now: float) -> void:
	var at: String = sim.state.crab.next_place if sim.is_walking() else sim.state.crab.place
	var kept: Variant = KEEPSAKES.filter(func(id: String) -> bool: return not has_keepsake(sim, id)).pop_front()
	sim.state.berg = {"place": at, "since_utc": now, "until_utc": now + STAYS, "next_utc": null, "taken": [], "told": false,
		"finds": ["fibre", sim.new_seed(["beach", "forest"]), kept if kept != null else "driftwood"]}
	if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "berg"):
		sim._event("berg", at, now)
	sim.dirty = true


## In the satchel, or out on a table.
static func has_keepsake(sim: Sim, id: String) -> bool:
	return id in sim.state.bag.keepsakes or sim.state.home.items.any(func(i: Dictionary) -> bool:
		return i.get("holds") != null and i.holds.id == id or id in Shelf.shows(i))


## What is lying on it for this player now, by number.
static func lying(sim: Sim, warm: bool) -> Array:
	var b: Dictionary = sim.state.berg
	return range(b.finds.size()).filter(func(i: int) -> bool:
		return (warm or i != FOR_THE_WARM) and not b.taken.any(func(t: Variant) -> bool: return int(t) == i))


## Picks one up. Returns what it was.
static func take(sim: Sim, i: int, warm: bool) -> String:
	if i not in lying(sim, warm):
		return ""
	var kind: String = sim.state.berg.finds[i]
	sim.state.berg.taken.append(i)
	if kind in KEEPSAKES:
		sim.state.bag.keepsakes.append(kind)
		sim._event("found", kind, sim.state.last_seen_utc)
	elif kind.begins_with("seed:"):
		var id := kind.trim_prefix("seed:")
		sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
		sim.state.bag.seed_sources[id] = sim.state.berg.place
	else:
		sim.state.bag.materials[kind] = int(sim.state.bag.materials.get(kind, 0)) + 3  # A bundle.
		sim.state.bag.material_sources[kind] = sim.state.berg.place
	sim.dirty = true
	return kind


const WINDY := ["washing_cove", "grass_shoulder"]  ## Cold at night.


## Somewhere to be glad of a jacket: beside the iceberg, in the caves, or somewhere open to the wind at night.
static func is_cold(sim: Sim, place: String, night: bool) -> bool:
	return is_at(sim, place) or place == "sounding_caves" or place in WINDY and night


static func shift(sim: Sim, by: float) -> void:
	for key: String in ["since_utc", "until_utc", "next_utc"]:
		if sim.state.get("berg", {}).get(key) != null:
			sim.state.berg[key] += by
