extends "res://tests/meet_anytime_test.gd"
## Ann sends an invitation and plays on, and Ben uses it a few minutes later. Both are at home, so they see each other
## soon, though she didn't know him before.
##   scripts/test.py first_visit


func _initialize() -> void:
	Visits.switched_on = true
	root.add_child(shelf)
	shelf.clock = func() -> float: return phones.values()[0].main.clock.now()
	await set_up(["ann", "ben"])
	await play([first_time])
	finish("First visit test")


func first_time() -> void:
	await inviting()
	near("ann")._next = 0.0
	await wait(20.0)
	check(near("ann")._next > 600.0, "her round is behind her, and the next is far off")
	await let_visit("ben", "Pip")
	await press("ben", "Close")
	await use("ben", shared())
	await until(func() -> bool: return button("ben", "Visit") != null, "he is in", 40.0)
	await press("ben", "Visit")
	await until(func() -> bool: return away("ben").on(), "Ben is at Ann's", 40.0)
	await until(func() -> bool: return "ben" in names_of("ann") and "ann" in names_of("ben"), "they see each other", 150.0)
