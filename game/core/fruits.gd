class_name Fruits
extends RefCounted
## Every home has a fruit of its own, which no beach and no animal ever gives. A friend's grows here once they have given
## some, so friends have something to bring each other. It is good in a pot, better with another island's. Nothing
## ever asks for one, and nobody who plays alone is told that anything is missing.
##
## Saved in state.fruits as {"own": [the plants that are this home's], "visit": the visit on which the last seed turned up,
## "gave": whether a friend has had some}.

const ALL := ["mango", "fig", "lychee", "starfruit", "papaya"]
const PART := "own_fruit"  ## Its turn in core/unfold.gd.
const MOST_OWN := 2


static func ensure(sim: Sim) -> void:
	if not sim.state.get("fruits") is Dictionary:
		sim.state.fruits = {"own": [], "visit": 0, "gave": false}


static func is_one(id: String) -> bool:
	return id in ALL


static func own(sim: Sim) -> Array:
	return sim.state.get("fruits", {}).get("own", []).filter(is_one)


## Call about once a second. The first seed turns up when it is its turn. If every last one has gone, another does on a
## later visit, so that nobody can give their own fruit away for good.
static func step(sim: Sim) -> void:
	if own(sim).is_empty():
		if Unfold.knows(sim, PART):
			_add_own(sim, [])
	elif int(sim.state.fruits.visit) < int(sim.state.visit.number):
		for id: String in own(sim):
			if not _is_anywhere(sim, id):
				_seed(sim, id)
		if int(sim.state.fruits.visit) < int(sim.state.visit.number):
			sim.state.fruits.visit = int(sim.state.visit.number)
			sim.dirty = true


## Somebody else's garden has been seen. If the same fruit grows there and no other, neither would have anything to bring,
## so another seed turns up here. Not once some of ours has been given away, since then it may be from us.
## Returns the new one, or "".
static func saw(sim: Sim, plants: Array) -> String:
	var mine := own(sim)
	var theirs := plants.map(func(p: Dictionary) -> String: return str(p.get("id", ""))).filter(is_one)
	if mine.size() != 1 or sim.state.fruits.gave or theirs.is_empty() or theirs.any(func(id: String) -> bool: return id not in mine):
		return ""
	return _add_own(sim, theirs)


## Remembers which fruit was seen growing at a friend's, one that isn't ours if there is one. It is kept with the friend, as
## pal.fruit.
static func note(sim: Sim, pal: Dictionary, plants: Array) -> void:
	var there := plants.map(func(p: Dictionary) -> String: return str(p.get("id", ""))).filter(is_one)
	if pal.is_empty() or there.is_empty():
		return
	var others := there.filter(func(id: String) -> bool: return id not in own(sim))
	pal.fruit = there[0] if others.is_empty() else others[0]
	sim.dirty = true


## The fruit last seen growing at a friend's home, or "" while none has been.
static func of_friend(pal: Dictionary) -> String:
	var id: Variant = pal.get("fruit")
	return id if id is String and is_one(id) else ""


## Some of what is in a present went to a friend.
static func sent(sim: Sim, lines: Array) -> void:
	if lines.any(func(l: Dictionary) -> bool: return l.get("id") in own(sim)):
		sim.state.fruits.gave = true


## The first in a present that comes from another island than ours, or "".
static func from_afar(sim: Sim, lines: Array) -> String:
	for l: Dictionary in lines:
		if l.get("kind") in ["gift", "seed", "potted"] and is_one(l.id) and l.id not in own(sim):
			return l.id
	return ""


static func _add_own(sim: Sim, but: Array) -> String:
	var could := ALL.filter(func(id: String) -> bool: return id not in own(sim) and id not in but)
	var fresh := could.filter(func(id: String) -> bool: return not _is_anywhere(sim, id))  # A friend's may have come first.
	if not fresh.is_empty():
		could = fresh
	var id: String = could[sim.rng.randi() % could.size()]
	sim.state.fruits.own.append(id)
	_seed(sim, id)
	sim.happened.emit("fruit", id)
	return id


static func _seed(sim: Sim, id: String) -> void:
	sim.state.bag.seeds[id] = int(sim.state.bag.seeds.get(id, 0)) + 1
	sim.state.bag.seed_sources.get_or_add(id, sim.state.crab.place)
	sim.state.fruits.visit = int(sim.state.visit.number)
	sim.dirty = true


## Whether there is one that grows, or could.
static func _is_anywhere(sim: Sim, id: String) -> bool:
	return int(sim.state.bag.seeds.get(id, 0)) > 0 or is_planted(sim, id)


## At home, in a field or in the dunes, or dug up to be moved.
static func is_planted(sim: Sim, id: String) -> bool:
	var is_it := func(p: Variant) -> bool: return p is Dictionary and p.get("id") == id
	if Rooms.plants(sim).any(is_it) or sim.state.bag.get("potted", []).any(is_it):
		return true
	return sim.state.get("fields", {}).get("at", {}).values().any(func(f: Dictionary) -> bool: return f.get("beds", {}).values().any(is_it)) \
		or sim.state.get("revive", {}).values().any(func(r: Dictionary) -> bool: return r.get("planted", {}).values().any(is_it))


## Broken records go. Fruits nobody knows stay: they come from a newer build.
static func mend(state: Dictionary, said: PackedStringArray) -> void:
	var it: Dictionary = state.fruits
	if not it.get("own") is Array:
		said.append("fruits.own")
		it.own = []
	for i in range(it.own.size() - 1, -1, -1):
		if not it.own[i] is String:
			said.append("fruits.own[%d]" % i)
			it.own.remove_at(i)
	if not Mend.is_number(it.get("visit")):
		said.append("fruits.visit")
		it.visit = 0
	if not it.get("gave") is bool:
		said.append("fruits.gave")
		it.gave = false
