class_name Hoard
extends RefCounted
## What the old gull keeps in a row at River Mouth, and how the row grows. Now and then, once he is known, he comes to the
## washing line and leaves with a peg. The line always has pegs enough, so nobody goes without anything because of him.
## The row gets shorter as his story does: see LESS. Saved in state.hoard as {pegs, visit}: how many he has, and the visit on
## which he last took one.

const WHO := "sid"
const EVERY := 3  ## Visits from one peg to the next, at least.
const MOST := 5
## What he had before anybody came. Drawn by look/models/hoard_models.gd, in this order from the left.
const FIRST := ["knob", "lid", "thimble", "glasses", "domino", "bell", "cork"]
## From these chapters on there is less of it. The first that has been told counts: the share that is left.
const LESS := [["back", 0.0], ["stops", 0.5]]


static func ensure(sim: Sim) -> void:
	if not sim.state.get("hoard") is Dictionary:
		sim.state.hoard = {}
	var h: Dictionary = sim.state.hoard
	for part: String in ["pegs", "visit"]:
		if not (h.get(part) is int or h.get(part) is float):
			h[part] = 0
	h.pegs = clampi(int(h.pegs), 0, MOST)


static func of(sim: Sim) -> Dictionary:
	ensure(sim)
	return sim.state.hoard


## How much of the row is left, from 1 down to 0.
static func left(sim: Sim) -> float:
	for each: Array in LESS:
		if Named.is_told(sim, WHO, each[0]):
			return each[1]
	return 1.0


## Everything in the row now, from the left.
static func row(sim: Sim) -> Array[String]:
	var all: Array[String] = []
	all.assign(FIRST)
	for i in int(of(sim).pegs):
		all.append("peg")
	return all.slice(0, ceili(all.size() * left(sim)))


## The washing line at home, or {}.
static func line(sim: Sim) -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if item.id == "washing_line":
			return item
	return {}


## Whether he is after a peg just now, with the player at home. Never before he has been met, or it would be a gull like any other.
static func is_due(sim: Sim) -> bool:
	var h := of(sim)
	return not sim.ashore and Named.is_met(sim, WHO) and left(sim) == 1.0 and int(h.pegs) < MOST and int(sim.state.visit.number) - int(h.visit) >= EVERY and not line(sim).is_empty()


static func take(sim: Sim) -> bool:
	if not is_due(sim):
		return false
	var h := of(sim)
	h.pegs = int(h.pegs) + 1
	h.visit = int(sim.state.visit.number)
	sim.dirty = true
	return true


## Whether he isn't on his post at home just now: he is down at the beach, or on the line with an eye on the pegs.
static func is_out(sim: Sim, night: bool) -> bool:
	if not Named.all().has(WHO) or sim.is_walking():
		return is_due(sim) and not night
	return sim.state.crab.place == "washing_cove" or sim.state.crab.place == "river_mouth" and sim.ashore or is_due(sim) and not night
