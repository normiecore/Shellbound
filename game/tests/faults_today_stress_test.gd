extends SceneTree
## Faults once found in the stress test: what it says after an interruption, and how it leaves the phone and the game.
##   scripts/test.py faults_today_stress

var failures := PackedStringArray()
var page: Node
var phone: Pretend
var clock := 0


class Pretend extends Node:
	signal happened(event: Dictionary)
	var says := {"e": "phone", "heat": 0, "saving": false, "battery": 0.9, "charging": false, "model": "iPhone12,8", "system": "20.1", "used": 400.0, "room": 1500.0}

	func ask(what: String, _with := {}) -> bool:
		if what == "phone":
			happened.emit(says)
		return true


func _initialize() -> void:
	seed(7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Findings.FILE))
	Engine.max_fps = 30  # As a game that draws 30 frames a second leaves it.
	page = (load("res://stress/stress_page.tscn") as PackedScene).instantiate()
	page.work = 0
	root.add_child(page)
	await until(func() -> bool: return page._built, "it gets ready")
	check(Engine.max_fps == 0, "a game at 30 frames a second doesn't hold the test to 30 as well")
	page.apple.queue_free()
	phone = Pretend.new()
	page.apple = phone
	page.add_child(phone)
	phone.happened.connect(page._on_apple)
	page.ticks = func() -> int:
		clock += 16667
		return clock
	phone.ask("phone")
	await put_away()
	await low_power()
	await hot()
	await lit()
	await small_phone()
	await over_and_over()
	print("Faults in the stress test: %s" % ("fine" if failures.is_empty() else "%d problems" % failures.size()))
	for f in failures:
		print("FAILED ", f)
	quit(int(not failures.is_empty()))


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func until(what: Callable, about: String, frames := 6000) -> void:
	for i in frames:
		if what.call():
			return
		await process_frame
	check(false, "never: " + about)


func frames(n: int) -> void:
	for i in n:
		await process_frame


## An iPhone tells of it twice. And an app that is closed from there was closed by its owner.
func put_away() -> void:
	page.start()
	await frames(400)
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	page.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var next := Findings.new()
	next.read()
	check("put away once" in next.report(), "one time away counts once: %s" % next.report())
	check("by itself" not in next.report(), "closed while it was put away, it didn't go by itself")
	page.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	next.read()
	check("closed by itself" in next.report(), "back in front, it would have")
	page.stop()
	check("stopped by hand" in page.found.report() and "put away once" in page.found.report(), "and it can be stopped as ever")


## With it an iPhone gives 30 frames a second, which says nothing about what it can draw.
func low_power() -> void:
	page.start()
	await frames(400)
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	phone.says.saving = true
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await process_frame
	check(page.part == "", "Low Power Mode ends it")
	check("Low Power Mode" in page.found.report(), "and it says so: %s" % page.found.report())
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	phone.says.saving = false
	page.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	page.start()
	check(page.part == "detail", "switched off in the phone's settings, it begins at the first touch")
	await frames(400)
	page.stop()


## It would stop again at once, and what it found before would be gone.
func hot() -> void:
	var before: String = page.found.report()
	phone.says.heat = 3
	phone.ask("phone")
	page.start()
	await frames(400)
	check(page.part == "" and page.found.report() == before, "a very hot phone keeps the last result")
	phone.says.heat = 0
	phone.ask("phone")


## Left lying there, the phone may lock once it is over.
func lit() -> void:
	page.start()
	check(page.keeps_awake(), "the phone stays on while it runs")
	page.stop()
	check(not page.keeps_awake(), "and not after")


## The longest result there is, in the largest words on the smallest phone: all of it is on the screen and can be read.
func small_phone() -> void:
	page.found.data = {"version": "0.3.0 (1)", "model": "iPhone12,8", "system": "20.1", "battery": 0.9, "battery_after": 0.7, "charging": false, "away": 2, "ended": "done", "warmed": 900.0, "now": {},
		"parts": {"detail": {"many": 40, "squares": 640, "triangles": 1590000, "draws": 163, "why": "frames"}, "things": {"many": 400, "squares": 0, "triangles": 132000, "draws": 881, "why": "frames"}, "garden": {"many": 60, "squares": 960, "triangles": 350000, "draws": 581, "why": "frames"}},
		"warm": range(8).map(func(i: int) -> Array: return [i * 100, 960 - i * 80, 350000, 581, 60, 1])}
	Paper.text = Paper.SIZES[-1]
	for size: Vector2i in [Vector2i(375, 667), Vector2i(390, 844)]:
		root.size = size
		page.open_result()
		await frames(3)
		check(page._box.position.y > 0.0 and 14.0 * Paper.text * page._box.scale.x > 10.9, "all of the result can be read at %s: drawn at %.2f" % [size, page._box.scale.x])
	Paper.text = Paper.NORMAL
	root.size = Vector2i(390, 844)


func over_and_over() -> void:
	page.found.begin({}, "")
	page.found.end("stopped", {})
	page.open_first()
	root.remove_child(page)  # As going back to the game does. A script's fault here would close the app.
	await frames(3)
	page.queue_free()
	await frames(3)
	var seen := []
	for i in 3:
		var p: Node = (load("res://stress/stress_page.tscn") as PackedScene).instantiate()
		root.add_child(p)
		await until(func() -> bool: return p._built, "ready again")
		p._show_many("garden", 60)
		await process_frame
		p.queue_free()
		await frames(3)
		seen.append([Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC)])
	print("objects, orphans, memory: ", seen)
	check(seen[2][0] - seen[1][0] < 50, "nothing is left behind each time: %s" % [seen])
