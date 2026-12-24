class_name Revive
extends RefCounted
## How far a place has come back to life, and what somebody planted there. world/dunes.gd draws it, and asks nothing else.
## Kept in state.revive as {place: {"step": 0 to 3, "since_utc": when it got there, "planted": {spot: {"id": plant, "t": when}}}}.

const LAST := 3
const NAMES := ["bare", "first shoots", "growing", "thriving"]


## A save from before there was such a place gets an empty one, and stays as it was otherwise.
static func ensure(sim: Sim, place: String) -> Dictionary:
	if not sim.state.get("revive") is Dictionary:
		sim.state.revive = {}
	var all: Dictionary = sim.state.revive
	if not all.has(place):
		all[place] = {"step": 0, "since_utc": 0.0, "planted": {}}
	return all[place]


static func step(sim: Sim, place: String) -> int:
	return clampi(int(sim.state.get("revive", {}).get(place, {}).get("step", 0)), 0, LAST)


## It never goes back: a place that was looked after stays as it was left.
static func set_step(sim: Sim, place: String, to: int, now: float) -> void:
	var it := ensure(sim, place)
	if to <= int(it.step):
		return
	it.step = mini(to, LAST)
	it.since_utc = now
	sim.dirty = true


## What stands in the beds: {spot: {"id", "t"}}.
static func planted(sim: Sim, place: String) -> Dictionary:
	return sim.state.get("revive", {}).get(place, {}).get("planted", {})


static func plant(sim: Sim, place: String, spot: String, id: String, now: float) -> void:
	ensure(sim, place).planted[spot] = {"id": id, "t": now}
	sim.dirty = true


## How big one of them is: 0 seedling, 1 young, 2 grown.
static func stage(sim: Sim, plant_: Dictionary, now: float) -> int:
	if plant_.has("stage"):
		return clampi(int(plant_.stage), 0, 2)
	var hours: float = sim.content.plants.get(plant_.id, {}).get("grow_hours", 24.0)
	var k := (now - float(plant_.t)) / 3600.0 / hours
	return 2 if k >= 1.0 else (1 if k >= 0.5 else 0)
