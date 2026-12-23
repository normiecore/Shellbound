extends "res://tests/home_base.gd"
## Lights every lamp and puts it out again, by touch alone.
## godot --headless --path game --fixed-fps 160 -s res://tests/home_light_test.gd


func play() -> void:
	put("candle_jars", Vector2i(2, 2))
	put("shell_lamp", Vector2i(4, 3))
	for id: String in ["candle_jars", "shell_lamp"]:
		check(sim.is_on(thing(id)), "%s starts lit" % id)
		await tap_thing(id, Vector3(0, ObjectModels.height(id) * 0.5, 0))
		await until(func() -> bool: return not sim.is_on(thing(id)), "a touch puts %s out" % id)
		check(main.home.lamps().is_empty() == (id == "shell_lamp"), "its light goes too")
	await tap_thing("shell_lamp", Vector3(0, 0.25, 0))
	await until(func() -> bool: return sim.is_on(thing("shell_lamp")), "and another lights it")
