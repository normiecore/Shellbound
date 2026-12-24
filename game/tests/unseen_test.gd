extends SceneTree
## Animals outside the picture move only now and then, and nothing they do is lost by it.  -s res://tests/unseen_test.gd

var failures: Array[String] = []


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	var look := Look.new()
	root.add_child(look)
	await process_frame
	var eye := Camera3D.new()
	look.stage.add_child(eye)
	eye.current = true
	var a := Animal.make(look, "gull")
	look.stage.add_child(a)
	a.position = Vector3(0, 0, -5)
	await process_frame
	check(await _poses(a, "go", 30) == 30, "one that walks through the picture moves in every frame")
	check(await _poses(a, "rest", 60) < 30, "one that only stands there needs fewer")
	a.position = Vector3(0, 0, 40)
	var from := a.since
	var many := await _poses(a, "go", 60)
	check(many >= 3 and many <= 8, "behind the eye it moves now and then: %d times in a second" % many)
	check(is_equal_approx(a.since, from + 1.0) or a.since > 0.9, "though its time goes on")
	a.position = Vector3(0, 0, -5)
	check(await _poses(a, "go", 1) == 1, "and it is right again in the first frame that it is seen")
	print("ok" if failures.is_empty() else "FAILED\n  " + "\n  ".join(failures))
	quit(1 if failures else 0)


## How often it struck a new pose in so many frames of a sixtieth.
func _poses(a: Animal, what: String, frames: int) -> int:
	a.play(what)
	for i in 60:
		a.step(1.0 / 60.0, 0.02 if what == "go" else 0.0)
	var many := 0
	for i in frames:
		await process_frame
		a.step(1.0 / 60.0, 0.02 if what == "go" else 0.0)
		many += int(a._owed == 0.0)
	return many
