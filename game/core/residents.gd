class_name Residents
extends RefCounted
## Everybody at home who is somebody: they have a name and a story of their own, and it is remembered how far each has got.
## The first are the four ghost crablets who climb up when the pigface flowers. How they stand and march is in
## world/crablets.gd, what they say in data/residents.json, and play/residents.gd lets the player talk to them.
## Saved in state.neighbours, by id, as {step, since_utc, days, last_day, choice, at}. Nobody is in there who hasn't been
## met. `step` 1 is having said hello; later chapters count on from there. Ids are for good.

const LINE := ["pim", "bo", "dilly", "tuck"]  ## In the order they stand. Pim goes first.
const CRABLETS := "crablets"  ## What the four are called together, in content.json and state.creatures.
const NEW := {"step": 1, "since_utc": 0.0, "days": 1, "last_day": "", "choice": {}, "at": "home"}

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/residents.json"))


static func ensure(sim: Sim) -> void:
	if not sim.state.has("neighbours"):
		sim.state.neighbours = {}


static func about(id: String) -> Dictionary:
	return _data[id]


## The words for moments, not for one of them.
static func words() -> Dictionary:
	return _data.words


static func has_met(sim: Sim, id: String) -> bool:
	return sim.state.get("neighbours", {}).has(id)


## Whether the four live here.
static func are_here(sim: Sim) -> bool:
	return sim.creature_step(CRABLETS) == "settled"


## Those who are here and have not said hello, in the order of the line.
static func unmet(sim: Sim) -> Array:
	return LINE.filter(func(id: String) -> bool: return not has_met(sim, id)) if are_here(sim) else []


## When the last of them said hello, or 0 while somebody hasn't.
static func met_utc(sim: Sim) -> float:
	var at := LINE.map(func(id: String) -> float: return float(sim.state.get("neighbours", {}).get(id, {}).get("since_utc", 0.0)))
	return 0.0 if 0.0 in at else at.max()


static func meet(sim: Sim, id: String, now: float) -> void:
	if has_met(sim, id):
		return
	var one: Dictionary = NEW.duplicate(true)
	one.since_utc = now
	one.last_day = Crabs.day_of(now)
	sim.state.neighbours[id] = one
	sim.dirty = true


## A day on which they spoke counts once, and never goes back.
static func spend(sim: Sim, id: String, now: float) -> void:
	var one: Dictionary = sim.state.neighbours.get(id, {})
	if not one.is_empty() and one.last_day != Crabs.day_of(now):
		one.last_day = Crabs.day_of(now)
		one.days = int(one.days) + 1
		sim.dirty = true


## Which of Pim's first words fit: "new" on a first visit, "late" if they have been here since an earlier one, as in a
## home from before they had names, and otherwise "here".
static func first_words(sim: Sim) -> String:
	if float(sim.state.creatures[CRABLETS].since_utc) < float(sim.state.visit.started_utc) - 1.0:
		return "late"
	return "new" if int(sim.state.visit.number) < 2 else "here"
