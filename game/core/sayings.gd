class_name Sayings
extends RefCounted
## Lines that are heard often, each in more than one version. The first is always the one in words.json; after that they
## take turns, and none comes back until the others have been said. The other versions are in data/sayings.json.
## Saved in state.sayings as {key: times said}.

static var _more: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sayings.json"))


static func all() -> Dictionary:
	return _more


## The next of the others, or `otherwise` if there are none. For lines whose usual words are said somewhere else.
static func turn(sim: Sim, key: String, otherwise := "") -> String:
	return _in_turn(sim, key, _more[key]) if _more.has(key) else otherwise


static func next(sim: Sim, key: String, first: String) -> String:
	if not _more.has(key):
		return first
	# How long a ride has left is only known where the usual line says it too.
	return _in_turn(sim, key, [first] + _more[key].filter(func(line: String) -> bool: return "{left}" not in line or "{left}" in first))


## The next of lines that are kept somewhere else, under a name of their own.
static func of(sim: Sim, key: String, lines: Array) -> String:
	return _in_turn(sim, key, lines)


static func _in_turn(sim: Sim, key: String, lines: Array) -> String:
	var said: Dictionary = sim.state.get_or_add("sayings", {})
	var times := int(said.get(key, 0))
	said[key] = times + 1
	sim.dirty = true
	return lines[times % lines.size()]
