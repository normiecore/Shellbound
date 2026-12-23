class_name Letters
extends Node
## Carries copies of homes and notes to and from Apple's public iCloud database, one at a time. A record can be read by
## anyone who knows its name and changed only by whoever made it. With no signal, no iCloud or no iPhone every answer is
## {}, and whoever asked tries again another time.

const PATIENCE := 25.0  ## Seconds before no answer counts as none.
const NOT_YOURS := 10  ## CloudKit's word for a record somebody else made (CKError.permissionFailure).
const NOT_THERE := 11  ## And for one that isn't there (CKError.unknownItem).

signal strayed(id: String)  ## Something arrived in iCloud after everybody had stopped waiting for it.
signal _answered

var apple: Node
var patience := PATIENCE  ## A test has less.
var _asking := []  ## [what, id] of what is on its way.
var _answer := {}
var _left := 0.0


func attach(to: Node) -> void:
	apple = to
	if apple:
		apple.happened.connect(_on_apple)


## {found, text, saved}
func read(id: String) -> Dictionary:
	return await _ask("visit", {"id": id})


## {done} or {taken} when the name belongs to somebody else.
func write(id: String, text: String) -> Dictionary:
	return await _ask("publish", {"id": id, "text": text})


func remove(id: String) -> Dictionary:
	return await _ask("unpublish", {"id": id})


func _ask(what: String, with: Dictionary) -> Dictionary:
	while not _asking.is_empty():
		await _answered
	if apple == null or not is_inside_tree():
		return {}
	_asking = [what, with.id]
	_answer = {}
	_left = patience
	if apple.ask(what, with):
		while _answer.is_empty() and _left > 0.0 and is_inside_tree():
			await get_tree().process_frame
	var out := _answer
	_asking = []
	_answered.emit()
	return out if not out.has("failed") else {}


func _process(dt: float) -> void:
	_left -= dt


func _on_apple(event: Dictionary) -> void:
	if _asking.is_empty() or event.get("id") != _asking[1]:
		if event.get("e") == "published":
			strayed.emit(str(event.get("id")))
		return
	match [event.get("e"), _asking[0]]:
		["visited", "visit"]:
			_answer = {"found": event.get("found") == true, "text": str(event.get("text", "")), "saved": float(event.get("saved", 0.0))}
		["published", "publish"], ["unpublished", "unpublish"]:
			_answer = {"done": true}
		["cloud_failed", _]:
			if event.get("about") == _asking[0]:
				var code := int(event.get("code", 0))
				_answer = {"taken": true} if code == NOT_YOURS else ({"done": true} if code == NOT_THERE and _asking[0] == "unpublish" else {"failed": true})
