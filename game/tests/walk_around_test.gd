extends "res://tests/faults.gd"
## Nothing that stands in a place shuts a way that looks open. A tester had to go over two bridges to get past somebody.

const OnFoot := preload("res://tests/on_foot.gd")


func case_every_way_that_looks_open_is() -> void:
	for place: String in ["river_mouth", "long_sand", "grass_shoulder", "sounding_caves", "washing_cove"]:
		await everything_open(place)
		for area: Shore in main.shore.parts():
			for one: Array in OnFoot.shut(main.shore, area).slice(0, 3):
				check(false, "%s: from %s to %s is %d steps further than it looks. Something stands in the only way" % [area.place, one[1], one[2], one[0]])


## Past the warm spring, with the bed made up beside it, and past Bartle onto the boards.
func case_past_the_spring_and_onto_the_boards() -> void:
	await everything_open("river_mouth")
	for each: Array in [[Vector2i(10, -5), Vector2i(11, -1)], [Vector2i(4, 10), Vector2i(6, 12)]]:
		main.walker.enter(each[0], main.shore.at, main.shore.can_walk)
		main.walker.go([each[1]] as Array[Vector2i], false)
		check(main.walker._path.size() <= 5, "%s to %s takes %d steps" % [each[0], each[1], main.walker._path.size()])
		await until(func() -> bool: return not main.walker.is_walking(), "they get there")
		check(main.walker.tile == each[1], "to %s, not only %s" % [each[1], main.walker.tile])
