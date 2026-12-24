class_name Named
extends RefCounted
## The animals with a name: who they are, how far each one's story has come, and who may turn up next. A story goes on when
## something has been done and a night or more has gone by. It waits as long as anybody likes, nothing in it runs out, and
## nothing here ever goes down. Who they are and every word of theirs is in data/neighbours.json.
## (friends/neighbours.gd is something else: friends who are away.)
## Saved in state.neighbours as {id: {step, since_utc, days, last_day, choice: {question: answer}, at}}. `step` is how many
## chapters have been told, `days` how many different days were shared, and `at` where they live now if the story has moved
## them. Whoever hasn't been met isn't in it. Ids are permanent, because saves refer to them.
##
## A chapter is {id, after: wants in the language of core/deeds.gd, nights: since the chapter before, says: [line],
## choice: {id, ask, options: [{id, label, says}]}, at}. A line can also be {after, say}: it is said only if that holds.

const OPEN := 3  ## How many stories go on at once, at the most.
const KNOWN := 2  ## Chapters after which somebody has said what they want, and there is room for another face.
const NEW := {"step": 0, "since_utc": 0.0, "days": 0, "last_day": "", "choice": {}, "at": ""}

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/neighbours.json"))


static func all() -> Dictionary:
	return _data.neighbours


static func about(id: String) -> Dictionary:
	return all().get(id, {})


static func chapters(id: String) -> Array:
	return about(id).get("chapters", [])


static func ensure(sim: Sim) -> void:
	var kept := of(sim)
	for id: String in kept.keys():
		if not kept[id] is Dictionary:
			kept.erase(id)
			continue
		for part: String in NEW:
			if not _alike(kept[id].get(part), NEW[part]):
				kept[id][part] = NEW[part].duplicate() if NEW[part] is Dictionary else NEW[part]


static func of(sim: Sim) -> Dictionary:
	if not sim.state.get("neighbours") is Dictionary:
		sim.state.neighbours = {}
	return sim.state.neighbours


static func _alike(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) or (a is int or a is float) and (b is int or b is float)


# --- How far it has come ------------------------------------------------------------------------------------------


static func step(sim: Sim, id: String) -> int:
	return int(of(sim).get(id, NEW).step)


static func is_met(sim: Sim, id: String) -> bool:
	return step(sim, id) > 0


static func is_over(sim: Sim, id: String) -> bool:
	return step(sim, id) >= chapters(id).size()


## What was chosen, or "" if nobody has been asked yet.
static func chosen(sim: Sim, id: String, question: String) -> String:
	return of(sim).get(id, NEW).choice.get(question, "")


## Where to find them now.
static func place_of(sim: Sim, id: String) -> String:
	var moved: String = of(sim).get(id, NEW).at
	return moved if moved != "" else about(id).get("at", "")


## How many nights have gone by between two times, by the player's own calendar. None if the clock was turned back.
static func nights(from: float, to: float) -> int:
	return maxi(0, _day(to) - _day(from))


static func _day(at: float) -> int:
	return floori((at + GameClock.zone()) / 86400.0)


## The chapter they would tell now, or {} if it isn't time or there are no more.
static func ready(sim: Sim, id: String, now: float) -> Dictionary:
	if is_over(sim, id):
		return {}
	var next: Dictionary = chapters(id)[step(sim, id)]
	if is_met(sim, id) and nights(of(sim)[id].since_utc, now) < int(next.get("nights", 1)):
		return {}
	return next if Deeds.met(sim, next.get("after", [])) else {}


## The lines of a chapter that hold for this home, in order.
static func lines(sim: Sim, chapter: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for l: Variant in chapter.get("says", []):
		if l is String:
			out.append(l)
		elif Deeds.met(sim, l.get("after", [])):
			out.append(l.say)
	return out


## Goes on to the next chapter once the one that was ready has been heard. A chapter with a choice needs an answer, and
## without one it stays as it was, to be asked again. Returns whether it went on.
static func tell(sim: Sim, id: String, now: float, answer := "") -> bool:
	var next := ready(sim, id, now)
	if next.is_empty():
		return false
	var kept: Dictionary = of(sim).get(id, NEW.duplicate(true))
	if next.has("choice"):
		if not next.choice.options.any(func(o: Dictionary) -> bool: return o.id == answer):
			return false
		kept.choice[next.choice.id] = answer
	kept.step = int(kept.step) + 1
	kept.since_utc = now
	if next.has("at"):
		kept.at = next.at
	of(sim)[id] = kept
	share(sim, id, now)
	sim.dirty = true
	return true


## A day spent with them. It counts once a day, however often it is called.
static func share(sim: Sim, id: String, now: float) -> void:
	if not is_met(sim, id):
		return
	var kept: Dictionary = of(sim)[id]
	var today := Crabs.day_of(now)
	if kept.last_day != today:
		kept.last_day = today
		kept.days = int(kept.days) + 1
		sim.dirty = true


# --- Who turns up next --------------------------------------------------------------------------------------------


## Those who come one after another, in order. Anybody without a "turn" has a way of their own into the game.
static func in_turn() -> Array:
	var ids := all().keys().filter(func(id: String) -> bool: return about(id).has("turn"))
	ids.sort_custom(func(a: String, b: String) -> bool: return about(a).turn < about(b).turn)
	return ids


## Whoever may be found for the first time now, or "". One new face at a time: the last must have said what they want,
## and a night has gone by since. Somebody who can't come yet doesn't keep the next one away.
static func arriving(sim: Sim, now: float) -> String:
	var met := in_turn().filter(func(id: String) -> bool: return is_met(sim, id))
	if met.filter(func(id: String) -> bool: return not is_over(sim, id)).size() >= OPEN:
		return ""
	for id: String in met:
		if step(sim, id) < mini(KNOWN, chapters(id).size()) or nights(of(sim)[id].since_utc, now) < 1:
			return ""
	for id: String in in_turn():
		if not is_met(sim, id) and not ready(sim, id, now).is_empty():
			return id
	return ""


## What is wrong with the data, or "". For tests.
static func fault(content: Content) -> String:
	for id: String in all():
		if not about(id).has("name"):
			return id + " has no name"
		var asked := []
		for c: Dictionary in chapters(id):
			var wrong := Deeds.fault(content, c.get("after", []))
			if wrong != "":
				return "%s: %s" % [id, wrong]
			var said: Array = c.get("says", []).map(func(l: Variant) -> String: return l if l is String else l.say)
			for o: Dictionary in c.get("choice", {}).get("options", []):
				said.append_array(o.get("says", []))
			for l: String in said:
				if l.length() > 110:
					return "%s says too much at once: %s" % [id, l]
			if c.has("choice"):
				if c.choice.id in asked or c.choice.options.size() != 2:
					return "%s asks '%s' twice, or not between two things" % [id, c.choice.id]
				asked.append(c.choice.id)
	return ""
