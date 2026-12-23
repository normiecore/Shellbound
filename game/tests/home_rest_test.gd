extends "res://tests/home_base.gd"
## Sits and lies on everything there is to rest on, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_rest_test.gd


func play() -> void:
	await sitting()
	await making()


func sitting() -> void:
	put("log_stool", Vector2i(2, 2))
	put("floor_cushion", Vector2i(4, 2))
	await tap_thing("log_stool", Vector3(0, 0.3, 0))
	await until(func() -> bool: return main.person.action == "sit", "the stool is sat on")
	await picture("stool")
	await tap_thing("floor_cushion", Vector3(0, 0.15, 0))
	await until(func() -> bool: return main.person.action == "floor", "the cushion is sat on")
	await picture("cushion")


func making() -> void:
	var made := await make_by_hand("log_stool")
	check(made.get("id", "") == "log_stool", "a stool is made from its pocket")
