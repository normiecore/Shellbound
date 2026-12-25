extends SceneTree
## Bubbles are no larger than their words need, and words about something keep off the player's head.

var failures := PackedStringArray()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures.append(what)


func _initialize() -> void:
	var room := Rect2(16, 70, 358, 740)
	var was := INF
	for size: float in [1.45, 1.02, 0.85, 0.74]:
		Paper.text = size
		var bubble := Bubble.new("Bottle crab")
		var head := Rect2(170, 420, 60, 60)
		bubble.at = func() -> Vector2: return Vector2(260, 500)
		bubble.keeps_off = func() -> Rect2: return head
		root.add_child(bubble)
		bubble.put(Sayings.TOLD + "Catches the light and puts it on the wall.")
		for i in 30:
			await process_frame
			bubble.lay(room, 0.05)
		var box := Rect2(bubble.position - Bubble.PAD, bubble.size + Bubble.PAD * 2.0)
		check(room.grow(1).encloses(box), "it is on the screen at %s: %s" % [size, box])
		check(not box.intersects(head), "it keeps off the player's head at %s: %s" % [size, box])
		check(box.get_area() < was, "smaller words have a smaller bubble at %s: %s" % [size, box])
		was = box.get_area()
		bubble.put("Hello there.")
		bubble.lay(room, 1.0)
		await process_frame
		bubble.lay(room, 1.0)
		check(bubble.said.get_line_count() == 1 and bubble.position.y + bubble.size.y > head.position.y, "what somebody says stays by them, on one line")
		bubble.queue_free()
	Paper.text = Paper.NORMAL
	for f in failures:
		printerr("FAILED: " + f)
	print("Bubble size test %s" % ("passed" if failures.is_empty() else "failed"))
	quit(1 if failures.size() else 0)
