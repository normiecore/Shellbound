extends "res://tests/together_test.gd"
## Four people at one home, which is as many as fit.
##   scripts/test.py parts


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([four])
	finish("Parts test")


func four() -> void:
	await gather(["ben", "cat", "dee"])
	for who: String in phones:
		check(company(who).people.size() == 3, who + " sees three others")
