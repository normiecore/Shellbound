class_name Locals
extends RefCounted
## Whoever lives at a friend's home, as a visitor meets them. They have a few words for visitors in data/visiting.json, and
## nobody's story moves by it: not the friend's, and not the player's. All that is kept is who has been met this way, in
## state.friends.seen, so that they remember it when they meet the player at home for the first time.

const LEFT_OUT := ["p"]  ## Whose sitting there would give something away to somebody who hasn't got that far.

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/visiting.json"))


static func seen(sim: Sim) -> Array:
	var ids: Variant = sim.state.get("friends", {}).get("seen")
	return ids.filter(func(id: Variant) -> bool: return id is String and data.who.has(id)) if ids is Array else []


## Whether the player knows them from their own island. A visit never makes this so.
static func is_known(sim: Sim, who: String) -> bool:
	if who == "little_one":
		return Kin.of(sim).mine.any(func(c: Dictionary) -> bool: return c.who == who and c.met)
	return Named.is_met(sim, who) if Named.all().has(who) else Folk.is_known(sim, who)


## What they say to the player, who is visiting. `n` is how often they have been spoken to on this visit.
static func lines(sim: Sim, who: String, n: int, host: String) -> Array:
	var says: Dictionary = data.who[who]
	var out: Array = says.hello if n == 0 and not is_known(sim, who) and who not in seen(sim) else [says.chat[n % says.chat.size()]]
	return out.map(func(l: String) -> String: return l.format({"host": host}))


## Words about an animal that has no name everybody knows.
static func about_animal(n: int, host: String) -> String:
	return (data.animal[n % data.animal.size()] as String).format({"host": host})


static func meet(sim: Sim, who: String) -> void:
	if who not in seen(sim):
		sim.state.friends.seen = seen(sim) + [who]
		sim.dirty = true


## What somebody says before their own first words, if they have seen the player on a visit: one line, or none.
static func back(sim: Sim, who: String) -> Array:
	return [data.who[who].back] if who in seen(sim) and data.who[who].has("back") and not is_known(sim, who) else []


## What is wrong with the words, or "". For tests.
static func fault() -> String:
	for who: String in data.who:
		if who in LEFT_OUT or who != "little_one" and not Named.all().has(who) and not Folk.people().has(who):
			return "nobody is called " + who
		var says: Dictionary = data.who[who]
		if says.hello.is_empty() or says.chat.size() < 2 or not says.has("back") and who != "little_one":
			return who + " has too little to say"
		for l: String in says.hello + says.chat + [says.get("back", "")] + data.animal:
			if l.length() > 110 or l.contains("—"):
				return "%s: %s" % [who, l]
		if says.get("back", "").contains("{"):
			return who + " can't know whose home it was"
	for who: String in Folk.people():
		if who not in LEFT_OUT and not data.who.has(who):
			return who + " has nothing to say to a visitor"
	return ""
