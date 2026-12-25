class_name Swamp
extends RefCounted
## What the creek makes of the circle in the dunes, in two looks: 1, the small pool brims over with lilies on it, and 2, it
## has spread into a swamp. The second comes when the player has been back a few times: twice with some plants that like wet
## ground grown there, and otherwise a little later, so that it comes for everybody. It is always found on arriving: settle() is called while a landing is laid out and nowhere else.
## With the gate shut it is as dry as before the next time, and whoever opens it again has the swamp back without waiting.
## Drawn by world/swamp_view.gd. Kept in state.swamp as {"look": 0 to 2, "visits": what those times add up to, "last_utc":
## the latest of them, "been": whether it has ever been a swamp}.

const PLACE := "dunes"
const WET := "forest"  ## Where plants come from that like their feet wet.
const PLANTS := 2  ## With so many of them grown
const QUICKER := 3  ## one time there counts for so many,
const VISITS := 6  ## of which it takes this many.
const APART := 5.0 * 60.0  ## Seconds between two that count.


static func ensure(sim: Sim) -> void:
	if not sim.state.get("swamp") is Dictionary:
		sim.state.swamp = {"look": 0, "visits": 0, "last_utc": null, "been": false}


static func look(sim: Sim) -> int:
	return clampi(int(sim.state.get("swamp", {}).get("look", 0)), 0, 2)


static func is_up(sim: Sim) -> bool:
	return look(sim) == 2


static func has_been(sim: Sim) -> bool:
	return bool(sim.state.get("swamp", {}).get("been", false))


static func wet_plants(sim: Sim, now: float) -> int:
	return Revive.grown(sim, PLACE, now).filter(func(p: Dictionary) -> bool: return sim.content.plants[p.id].area == WET).size()


## Somebody has walked into the circle.
static func came(sim: Sim, now: float) -> void:
	ensure(sim)
	var it: Dictionary = sim.state.swamp
	if it.been or look(sim) != 1 or it.last_utc != null and absf(now - float(it.last_utc)) < APART:
		return
	it.visits = int(it.visits) + (QUICKER if wet_plants(sim, now) >= PLANTS else 1)
	it.last_utc = now
	sim.dirty = true


## Before anybody can see the place. Returns whether it has changed.
static func settle(sim: Sim) -> bool:
	ensure(sim)
	var it: Dictionary = sim.state.swamp
	var to := 0
	if Fields.has_creek(sim):
		to = 2 if it.been or int(it.visits) >= VISITS else 1
	if to == look(sim):
		return false
	it.look = to
	it.been = it.been or to == 2
	sim.dirty = true
	return true


## The phone's clock went backwards.
static func shift(sim: Sim, by: float) -> void:
	var it: Dictionary = sim.state.get("swamp", {})
	if it.get("last_utc") != null:
		it.last_utc = float(it.last_utc) + by


static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.swamp
	for key: String in ["look", "visits"]:
		if not Mend.is_number(it.get(key)):
			said.append("swamp." + key)
			it[key] = 0
	if it.get("last_utc") != null and not Mend.is_number(it.last_utc):
		said.append("swamp.last_utc")
	if not Mend.is_number(it.get("last_utc")):
		it.last_utc = null
	if not it.get("been") is bool:
		said.append("swamp.been")
		it.been = int(it.look) == 2
