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


## The game has been left open for hours, so the next visit begins without anyone having gone away. The same is due as in
## Sim.resume. `here` is where the player sits, and nothing is left on top of them.
static func turn_over(sim: Sim, now: float, here: Vector2i) -> void:
	sim.state.visit = {"started_utc": now, "number": int(sim.state.visit.number) + 1, "creature_stepped": false}
	sim._snapshot(now)
	Berg.step(sim, now, true)
	Tales.new_visit(sim, now)
	Cups.new_visit(sim, now)
	Bond.new_visit(sim, now, {here: true})
	Tides.new_visit(sim, now)
	Folk.new_visit(sim, now)
	Favours.new_visit(sim)
	sim.dirty = true
