class_name Calm
extends RefCounted
## What the quiet things to do remember: which have been brought, and whatever each keeps for itself, such as a plate
## half mended or the stars that have been joined. None of it is a goal, and nothing here is ever counted for the player.
## Saved in state.quiet as {brought: [ids], <pastime>: {...}}. Numbers read back from a save are always floats.


static func ensure(sim: Sim) -> void:
	of(sim)


static func of(sim: Sim) -> Dictionary:
	if not sim.state.has("quiet"):
		sim.state.quiet = {}
	if not sim.state.quiet.has("brought"):
		sim.state.quiet.brought = []
	return sim.state.quiet


## What one pastime keeps. It may put anything in here that JSON can hold.
static func part(sim: Sim, id: String) -> Dictionary:
	return of(sim).get_or_add(id, {})


## Which stay of the crab's this is: where, and since when. What is drawn in the sand belongs to one of them.
static func stay(sim: Sim) -> String:
	return "%s %d" % [sim.state.crab.place, int(sim.state.crab.get("arrived_utc", 0.0))]


## The phone's clock went backwards, and so did the hour the crab came. It is still the same stay.
static func moved(sim: Sim, was: String) -> void:
	var sand: Dictionary = of(sim).get("sand", {})
	if sand.get("stop") == was:
		sand.stop = stay(sim)


## The game has been left open for hours, so the next visit begins without anyone having gone away.
static func turn_over(sim: Sim, now: float) -> void:
	sim.state.visit = {"started_utc": now, "number": int(sim.state.visit.number) + 1, "creature_stepped": false}
	sim._snapshot(now)
	Berg.step(sim, now, true)
	Tales.new_visit(sim, now)
	Tides.new_visit(sim, now)
	sim.dirty = true
