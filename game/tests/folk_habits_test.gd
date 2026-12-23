extends SceneTree
## The people met ashore, left to themselves and with somebody coming by: each keeps to a round of habits, turns and greets
## a visitor once, and goes back to what they were doing. Each is one drawing within its limit.
##   godot --headless --path game -s res://tests/folk_habits_test.gd

const MOST := 6500  # Triangles close up: 5000 as drawn in code, and up to 30% more once rounded. Simpler copies take over a few steps away.

const STEP := 0.05

var bad := 0


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	var look := Look.new()
	root.add_child(look)
	await process_frame
	for id: String in FolkModels.ALL:
		_one(look, id)
	print("Folk test: %s" % ("everybody is themselves" if bad == 0 else "%d things wrong" % bad))
	quit(int(bad > 0))


func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("  not so: " + what)


func _one(look: Look, id: String) -> void:
	var p: FolkPerson = FolkModels.make(look, id)
	root.add_child(p)
	p.position = Vector3(3, 0, 2)
	p.rotation.y = 0.5
	var corners: int = p.rig.mesh.surface_get_array_index_len(0)
	check(corners / 3 <= MOST and p.rig.mesh.get_surface_count() == 1, "%s has %d triangles, at most %d" % [id, corners / 3, MOST])
	var seen := {}
	for i in int(45.0 / STEP):
		_step(p, id, null)
		seen[p.habit] = true
		check(p.gesture == "", id + " greets nobody while alone")
	check(FolkHabits.ROUNDS[id].all(func(h: Array) -> bool: return seen.has(h[0])), "%s goes through the whole round: %s" % [id, seen.keys()])
	check(absf(angle_difference(p.rotation.y, 0.5)) < 0.01, id + " stays facing the same way")
	var by := p.position + Vector3(-1.4, 0, 0.6)
	var hellos := _greetings(p, id, by, 5.0)
	check(hellos == 1, "%s greets whoever comes by, once and not %d times" % [id, hellos])
	check(absf(angle_difference(p.rotation.y, atan2(-1.4, 0.6))) < 0.05, id + " turns to them")
	check(_greetings(p, id, by, 12.0) == 0, id + " greets them only once")
	check(_greetings(p, id, Vector3(30, 0, 30), 3.0) + _greetings(p, id, by, 2.0) == 0, id + " doesn't do it again so soon")
	_greetings(p, id, Vector3(30, 0, 30), 30.0)
	check(absf(angle_difference(p.rotation.y, 0.5)) < 0.02, id + " turns back again")
	p.free()


func _step(p: FolkPerson, id: String, near: Variant) -> void:
	FolkHabits.live(p, id, 0.0, STEP, near)
	p.step(STEP, false)


## How many times they said hello in these seconds.
func _greetings(p: FolkPerson, id: String, near: Vector3, seconds: float) -> int:
	var count := 0
	var was := true
	for i in int(seconds / STEP):
		_step(p, id, near)
		var now: bool = p.minds.with > 0.45 and p.minds.with < FolkHabits.STAY and (p.gesture != "" or p.habit != "")
		if now and not was:
			count += 1
		was = now
	return count
