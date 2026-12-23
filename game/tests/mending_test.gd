extends "res://tests/pastime_kit.gd"
## Mending a plate with real strokes, looking away from it, leaving it half done, and finishing it.

var m: Pastime
var tray := {}


func play() -> void:
	m = pastime("mending")
	light(OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day")
	tray = put("mending_tray", Vector2i(3, 4)) if sim.can_place("mending_tray", Vector2i(3, 4), 0) else put("mending_tray", main.quiet.beside_player("mending_tray"))
	await wait(1.5)
	if wants("garden"):
		await garden()
	if wants("mend") or wants("look"):
		await sit()
	if wants("mend"):
		await mend()


func garden() -> void:
	await picture("garden")


func sit() -> void:
	await until(func() -> bool: return not main.hands.is_warm(tray), "the tray can be touched")
	await tap_at(on_screen(main.home.things[int(tray.uid)].global_position + Vector3(0, 0.4, 0)))
	await until(func() -> bool: return m.on, "a touch sits you down to mend")
	await wait(3.0)
	await picture("start")


func screen_of(i: int, home := false) -> Vector2:
	var at: Vector3 = m._goal[i]
	if home:
		at = Vector3(m._break.middles[i].x, 0, m._break.middles[i].y)
	return on_screen(main.home.things[int(tray.uid)].global_transform * (MendingModels.PLACE + at + Vector3(0, 0.012, 0)))


func mend() -> void:
	while m.now == 0 and not m._order.is_empty():
		await slide_home(m._order[0])
		await wait(0.8)
		await picture("m%d" % m._order.size())
	await wait(2.5)
	await picture("whole")
	await until(func() -> bool: return m.now == 3, "the next one comes under a cloth")
	await wait(0.5)
	await picture("covered")


func slide_home(i: int, seconds := 0.8) -> void:
	var from := screen_of(i)
	var to := screen_of(i, true) + Vector2(0, m.ABOVE)
	await stroke([from, from.lerp(to, 0.5) + Vector2(10, 14), to], seconds)
