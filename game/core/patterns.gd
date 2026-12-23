class_name Patterns
extends RefCounted
## Things to make or sew that a home learns later, once something has happened. A thing says so itself with "after" in
## its data file, in the language of core/deeds.gd: "after": [{"favour": "nells_kettle"}]. Without one, everybody knows
## it from the first day, and nothing that could once be made is ever given an "after".
## Saved in state.patterns_utc as {id: when it was learnt} and state.patterns_new, those the player has not been shown.
## Once learnt it stays learnt, whatever becomes of the reason.


static func ensure(sim: Sim) -> void:
	sim.state.merge({"patterns_utc": {}, "patterns_new": []})


## Everything that has to be learnt, with what it waits for.
static func all(sim: Sim) -> Dictionary:
	var out := {}
	for group: Dictionary in [sim.content.objects, Wardrobe.garments()]:
		for id: String in group:
			if group[id].has("after"):
				out[id] = group[id].after
	return out


static func knows(sim: Sim, id: String) -> bool:
	return sim.state.patterns_utc.has(id) or not (sim.content.objects.get(id, {}).has("after") or Wardrobe.garments().get(id, {}).has("after"))


## Call about once a second while the game is open, and once on coming back. Returns whatever has just been learnt.
static func step(sim: Sim, now: float) -> Array:
	var waiting := all(sim)
	var learnt := waiting.keys().filter(func(id: String) -> bool: return not sim.state.patterns_utc.has(id) and Deeds.met(sim, waiting[id]))
	for id: String in learnt:
		sim.state.patterns_utc[id] = now
		sim.state.patterns_new.append(id)
		sim.dirty = true
		sim.happened.emit("pattern", id)
	return learnt


## Learnt, and not yet shown to the player.
static func fresh(sim: Sim) -> Array:
	return sim.state.patterns_new.filter(func(id: String) -> bool: return sim.content.objects.has(id) or Wardrobe.garments().has(id))


static func shown(sim: Sim, id: String) -> void:
	if id in sim.state.patterns_new:
		sim.state.patterns_new.erase(id)
		sim.dirty = true
