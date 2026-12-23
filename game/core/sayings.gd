class_name Sayings
extends RefCounted
## Lines that are heard often, each in more than one version. The first is always the one in words.json; after that they
## take turns, and none comes back until the others have been said. The other versions are in data/sayings.json.
## Saved in state.sayings as {key: times said}.

static var _more: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/sayings.json"))


static func all() -> Dictionary:
	return _more


static func next(sim: Sim, key: String, first: String) -> String:
	if not _more.has(key):
		return first
	var said: Dictionary = sim.state.get_or_add("sayings", {})
	var lines: Array = [first] + _more[key]
	var times := int(said.get(key, 0))
	said[key] = times + 1
	sim.dirty = true
	return lines[times % lines.size()]
