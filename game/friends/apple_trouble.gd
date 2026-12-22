class_name AppleTrouble
extends Logger
## For when an iPhone build comes up without its link to Apple: tries once more to load it, and keeps what Godot
## says about it, because nobody can see an iPhone's log. Settings shows `found` under the version in test builds.

const LINK := "res://apple_link/apple_link.gdextension"

static var found := ""  ## What went wrong, or nothing.
static var _tried := false

var _said: PackedStringArray = []


## True if the class is there afterwards.
static func try_again(link := LINK, title := "AppleLink") -> bool:
	if not _tried:
		_tried = true
		var ear := AppleTrouble.new()
		OS.add_logger(ear)
		var before := GDExtensionManager.get_loaded_extensions()
		var status := GDExtensionManager.load_extension(link)
		OS.remove_logger(ear)
		found = "No link to Apple. Listed %s, file %s, loaded before %d, answer %d, class %s. %s" % [
			_yes(FileAccess.file_exists("res://.godot/extension_list.cfg")), _yes(FileAccess.file_exists(link)), before.size(), status,
			_yes(ClassDB.class_exists(title)), " / ".join(ear._said).left(400)]
		print(found)
	return ClassDB.class_exists(title)


static func _yes(what: bool) -> String:
	return "yes" if what else "no"


func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
	_said.append(rationale if rationale != "" else code)
