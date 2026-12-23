class_name Colours
extends RefCounted
## The flower colours a home knows. Whatever has been picked once can be given to any thing that takes a colour, as often
## as anybody likes. Saved in state.colours as a list of plants, in the order they were learnt.


static func ensure(sim: Sim) -> void:
	if not sim.state.has("colours"):
		sim.state.colours = _from_before(sim)


static func known(sim: Sim) -> Array:
	return sim.state.get("colours", []).filter(func(id: Variant) -> bool: return id is String and Wardrobe.dyes().has(id))


static func learn(sim: Sim, plant: String) -> void:
	if Wardrobe.dyes().has(plant) and plant not in sim.state.get_or_add("colours", []):
		sim.state.colours.append(plant)
		sim.dirty = true


## A home from before this was written down. Anything in the satchel, on a table, on some clothes or on a thing has been
## picked, and so has a grown plant that is busy with its next flowers. Of plants that are gone it is only known that
## they once flowered here, which is enough for somebody who has picked anything at all.
static func _from_before(sim: Sim) -> Array:
	var found := {}
	for id: String in sim.state.bag.gifts:
		found[id] = true
	for item: Dictionary in sim.state.home.items + sim.state.bag.stored_items:
		if item.get("skin") != null:
			found[str(item.skin)] = true
		if item.get("holds") is Dictionary and item.holds.get("kind") == "gift":
			found[str(item.holds.id)] = true
	for item: Dictionary in Wardrobe.items(sim):
		if item.get("dye") != null:
			found[str(item.dye)] = true
	for plant: Dictionary in sim.state.home.plants:
		if sim.is_grown(plant) and plant.get("gift_ready_utc") != null and float(plant.gift_ready_utc) > float(sim.state.last_seen_utc):
			found[plant.id] = true
	if sim.seen("picked"):
		for e: Dictionary in sim.state.events:
			if e.type == "grown":
				found[e.id] = true
	return found.keys().filter(func(id: String) -> bool: return Wardrobe.dyes().has(id))
