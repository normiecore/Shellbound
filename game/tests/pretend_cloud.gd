extends RefCounted
## A pretend iCloud for tests with whole games, where only whoever made a record can change it, and one phone's way to it.

const PretendLock := preload("res://tests/pretend_lock.gd")


class Records extends Node:
	var records := {}  ## Name to {by, text, saved}
	var down := false
	var on_way := []
	var clock: Callable

	func _process(dt: float) -> void:
		for m: Array in on_way.duplicate():
			m[0] -= dt
			if m[0] <= 0.0:
				on_way.erase(m)
				if is_instance_valid(m[1]):
					m[1].happened.emit(m[2])


class Cloud extends "res://tests/together_test.gd".Pretend:
	var shelf: Records
	var account := ""  ## Whose Apple Account it is, if another phone has the same.
	var said := ""  ## What was last put in the share sheet.

	func by() -> String:
		return account if account != "" else who

	func ask(what: String, with := {}) -> bool:
		if what == "share":
			said = with.text
		if what in ["new_lock", "lock", "unlock"]:
			shelf.on_way.append([0.05, self, PretendLock.answer(what, with)])
			return true
		if what not in ["publish", "visit", "unpublish"]:
			return super(what, with)
		asked.append(what)
		var id: String = with.id
		var had: Dictionary = shelf.records.get(id, {})
		var e := {}
		if shelf.down:
			e = {"e": "cloud_failed", "about": what, "id": id, "code": 3}
		elif what == "visit":
			e = {"e": "visited", "id": id, "found": not had.is_empty(), "text": had.get("text", ""), "saved": had.get("saved", 0.0)}
		elif not had.is_empty() and had.by != by():
			e = {"e": "cloud_failed", "about": what, "id": id, "code": 10}
		elif what == "publish":
			shelf.records[id] = {"by": by(), "text": with.text, "saved": shelf.clock.call()}
			e = {"e": "published", "id": id}
		else:
			shelf.records.erase(id)
			e = {"e": "unpublished", "id": id}
		shelf.on_way.append([0.15, self, e])
		return true
