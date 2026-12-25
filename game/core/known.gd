class_name Known
extends RefCounted
## Everybody the player has met and could talk to, people and animals with a name, for whoever comes back after some days and
## has forgotten who was who. It is worked out from what the save already holds, so nothing is written down for it.
## Each is {id, kind, name, place, said, at, asks}. `kind` is "folk" (data/folk.json) or "named" (data/neighbours.json). `place` is
## where they usually are: a place, "home", "aboard", or "" for somebody who gets about. `said` is the end of the last thing
## they told, `at` is when that was, or 0, and `asks` is what they are hoping for.
##
## Only what has been heard is here. Whoever hasn't been met isn't mentioned, a line that is only said sometimes is left out,
## because nobody can tell now whether it was, and nothing says that there is more to come.

const HOME := "home"
const ABOARD := "aboard"
const LINES := 3  ## Of the last thing told, from its end.


static func all(sim: Sim) -> Array:
	var out := []
	for who: String in Folk.people():
		if Folk.is_known(sim, who):
			out.append(_person(sim, who))
	for id: String in Named.all():
		if Named.is_met(sim, id):
			out.append(_animal(sim, id))
	return out


static func _person(sim: Sim, who: String) -> Dictionary:
	var said: Array = Folk.about(who).get("first", [])
	var at := 0.0
	var told: Dictionary = Favours.of(sim).told
	for id: String in Folk.moments():
		var m: Dictionary = Folk.moments()[id]
		if m.who == who and told.has(id) and float(told[id]) >= at and _is_plain(m.say):
			said = m.say
			at = float(told[id])
	var asks := ""
	for f: Dictionary in Favours.open(sim):
		if Favours.all()[f.id].who == who:
			asks = f.line
	return {"id": who, "kind": "folk", "name": Folk.name_of(who, sim), "place": ABOARD if Folk.is_aboard(sim, who) else _seen(sim, Folk.usual_place(sim, who)),
		"said": _end(said), "at": at, "asks": asks}


static func _animal(sim: Sim, id: String) -> Dictionary:
	var said := []
	var at := 0.0
	var told: Dictionary = Named.of(sim)[id].told
	for c: Dictionary in Named.chapters(id):
		if told.has(c.id) and float(told[c.id]) >= at and c.get("recall", true):
			var plain: Array = c.get("says", []).filter(func(l: Variant) -> bool: return l is String)
			if not plain.is_empty():
				said = plain
				at = float(told[c.id])
	return {"id": id, "kind": "named", "name": Named.about(id).name, "place": _seen(sim, Tasks.where_now(sim, id)), "said": _end(said), "at": at, "asks": ""}


static func _is_plain(say: Array) -> bool:
	return not say.is_empty() and say.all(func(l: Variant) -> bool: return l is String)


static func _end(said: Array) -> Array:
	return said.slice(maxi(0, said.size() - LINES))


## A place is only named once the player has been there.
static func _seen(sim: Sim, place: String) -> String:
	return place if place == HOME or sim.been_to(place) else ""


## A line as it is read afterwards: {who, words}. `who` is a name if it was somebody else's, and "" if it only happened.
static func line(sim: Sim, one: Dictionary, text: String) -> Dictionary:
	if text.begins_with("~ ") or text.begins_with(": "):
		return {"who": "", "words": text.substr(2)}
	var by := text.get_slice(": ", 0) if ": " in text else ""
	var called := ""
	if by == "nipper":
		called = "Nipper"
	elif Folk.people().has(by):
		called = Folk.name_of(by, sim)
	elif Named.all().has(by):
		called = Named.about(by).name
	return {"who": one.name, "words": text} if called == "" else {"who": called, "words": text.substr(by.length() + 2)}


# --- Where we were ------------------------------------------------------------------------------------------------


## What a player who has been away for days was in the middle of: what is kept at the top of the screen, or whoever has news
## (the one they heard from last, and only if they can be found just now), or what somebody asked for, or something begun.
## News comes before a favour because it changes: a favour can stay the same for weeks, and so would the reminder.
## {} if there is nothing of the kind. It is always on the page "In mind".
static func unfinished(sim: Sim, words: Dictionary) -> Dictionary:
	var best := {}
	var most := 0.0
	for t: Dictionary in Tasks.open(sim, words):
		var begun: bool = t.steps.any(func(s: Dictionary) -> bool: return s.done or s.have > 0)
		var news := _news_from(sim, t)
		var worth := 4.0 if t.pin != "" and t.pin == sim.state.hope else news if news > 0.0 else 2.0 if t.pin.begins_with("favour:") else 1.0 if begun and t.place != Tasks.FAR else 0.0
		if worth > most:
			most = worth
			best = t
	return best


## Between 3 and 4 for somebody's news, the more the later they were last heard. 0 for anything else, or if it has to wait.
static func _news_from(sim: Sim, task: Dictionary) -> float:
	if not is_news(task) or task.note != "" or task.steps.size() > 1:
		return 0.0
	var told: Array = Named.of(sim).get(task.id.trim_prefix("news_"), Named.NEW).told.values()
	return 3.0 + (float(told.max()) / 1e11 if not told.is_empty() else 0.0)


static func is_news(task: Dictionary) -> bool:
	return task.id.begins_with("news_")


## Whether whoever has the news is out on the ice, and not on the beach it lies at.
static func is_on_ice(sim: Sim, task: Dictionary) -> bool:
	return Named.place_of(sim, task.id.trim_prefix("news_")) == Berg.ICE


## What a task is called, with what somebody is beside their name: after some days away a name alone says too little.
static func with_kind(task: Dictionary, words: Dictionary) -> String:
	var about := Named.about(task.id.trim_prefix("news_")) if is_news(task) else {}
	var kind: String = words.known.kinds.get(about.get("animal", ""), "")
	return task.title if kind == "" else (task.title as String).replace(about.name, "%s the %s" % [about.name, kind])
