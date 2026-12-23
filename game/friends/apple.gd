class_name Apple
extends Node
## Game Center and iCloud, or a polite nothing where there are none (the browser, Linux, tests).
## What can be asked and what can happen is listed at the top of native/apple_link/apple.m.

signal happened(event: Dictionary)

var _link: Object


func _init() -> void:
	if is_built_in():
		_link = ClassDB.instantiate("AppleLink")


func works() -> bool:
	return _link != null


static func trace() -> String:
	var a := OS.get_name() == "iOS"
	var b := ClassDB.class_exists("AppleLink")
	var c: bool = a and b
	return "%s %s %s %s [%s] %s" % [a, b, c, is_built_in(), OS.get_name(), a and (b or false)]


static func is_built_in() -> bool:
	return OS.get_name() == "iOS" and (ClassDB.class_exists("AppleLink") or AppleTrouble.try_again())


## False when this build or this device cannot do it.
func ask(what: String, with := {}) -> bool:
	return _link != null and _link.call("ask", what, JSON.stringify(with))


func _process(_dt: float) -> void:
	while _link != null:
		var next: String = _link.call("take")
		if next == "":
			return
		var event: Variant = JSON.parse_string(next)
		if event is Dictionary:
			happened.emit(event)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_link):
		_link.call("ask", "leave", "{}")
		_link.free()
