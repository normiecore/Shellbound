extends "res://tests/faults.gd"
## Small promises about food: every cup of tea has a word of its own, nothing is taken off a shelf by a mouth that is full,
## what is laid can be taken back, and what is said about making a dish again is true.


func said() -> String:
	return main.hud.toast_text()


func case_every_cup_of_tea_has_a_word() -> void:
	for id: String in main.content.plants:
		if Kitchen.is_edible(main.content, id):
			check(main.furniture.sets.kitchen.line("tea_" + id) != "", "tea made with %s says something" % id)
