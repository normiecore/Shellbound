class_name SaveFile
extends RefCounted
## Reads and writes the save. Times are numbers in memory and UTC text on disk, as in the design's save example.
## Writes go to a new file which is read back before it replaces the old one. The last good save is kept.

var path: String
var _wrote := 0  ## The last save written here, as a hash. The same one on disk is good, without taking it all apart to see.


func _init(at := "user://home.json") -> void:
	path = at


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".last")


func read() -> Dictionary:
	for file: String in [path, path + ".last"]:
		if FileAccess.file_exists(file):
			var state := decode(FileAccess.get_file_as_string(file))
			if not state.is_empty():
				return state
	return {}


func write(state: Dictionary) -> bool:
	var text := encode(state)
	var fresh := path + ".new"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(fresh) != text:
		return false
	if FileAccess.file_exists(path):
		var before := FileAccess.get_file_as_string(path)
		if hash(before) == _wrote or not decode(before).is_empty():
			DirAccess.rename_absolute(path, path + ".last")
	_wrote = hash(text)
	return DirAccess.rename_absolute(fresh, path) == OK


func erase() -> void:
	for file: String in [path, path + ".last", path + ".new"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


static func encode(state: Dictionary) -> String:
	return JSON.stringify(_times(state, "", true), " ")


static func decode(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var state: Dictionary = json.data
	var version: Variant = state.get("save_version")
	if not (version is int or version is float) or version < 1 or not state.has("home") or not state.has("crab"):
		return {}
	return _times(state, "", false)


## Whole numbers and times as the rules want them, for a piece of a home that came from elsewhere as plain JSON.
static func tidy(part: Dictionary) -> Dictionary:
	return _times(part, "", false)


static func _is_time(key: String) -> bool:
	return key.ends_with("_utc") or key == "t"


static func _times(value: Variant, key: String, to_text: bool) -> Variant:
	if value is Dictionary:
		# last_visit_utc and wonders are maps that hold one time per ID.
		var all_times := _is_time(key) or key == "wonders"
		var out := {}
		for k: String in value:
			out[k] = _times(value[k], "_utc" if all_times else k, to_text)
		return out
	if value is Array:
		return value.map(func(v: Variant) -> Variant: return _times(v, "", to_text))
	if _is_time(key):
		if to_text and (value is float or value is int):
			return Time.get_datetime_string_from_unix_time(int(value)) + "Z"
		if not to_text and value is String:
			return float(Time.get_unix_time_from_datetime_string(value.trim_suffix("Z")))
	elif not to_text and value is float and value == floorf(value):
		return int(value)
	return value
