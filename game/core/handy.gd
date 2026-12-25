class_name Handy
extends RefCounted
## What the player takes out of the satchel most, so that it lies at the front. Saved in state.handy as {"kind:id": how
## much}: every use adds one and lets all the others fade a little, so what was wanted last month makes way by itself.
## Nobody has to keep a list of favourites, and nothing is said about it.

const FADES := 0.93
const LEAST := 0.1  ## Under this it is forgotten, which keeps the list short.
const OFTEN := 1.5  ## Twice, not long ago.
const MOST := 3


static func ensure(sim: Sim) -> void:
	sim.state.get_or_add("handy", {})


static func used(sim: Sim, kind: String, id: String) -> void:
	var handy: Dictionary = sim.state.handy
	for key: String in handy.keys():
		handy[key] = snappedf(float(handy[key]) * FADES, 0.001)
		if handy[key] < LEAST:
			handy.erase(key)
	var key := "%s:%s" % [kind, id]
	handy[key] = float(handy.get(key, 0.0)) + 1.0
	sim.dirty = true


## The few used most, the first of them most of all.
static func first(sim: Sim) -> Array:
	var handy: Dictionary = sim.state.handy
	var out := handy.keys().filter(func(key: String) -> bool: return float(handy[key]) >= OFTEN)
	out.sort_custom(func(a: String, b: String) -> bool: return float(handy[a]) > float(handy[b]))
	return out.slice(0, MOST)
