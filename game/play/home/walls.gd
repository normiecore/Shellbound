extends HomeSet
## What only hangs on walls: a lamp, and a woven hanging whose pattern can be changed. What can stand on a floor as well is
## with the set it belongs to.

const Drawn := preload("res://look/models/home/walls.gd")


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"wall_lamp":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
		"wall_hanging":
			go_to(thing, _next.bind(thing))
		_:
			return false
	return true


func _next(thing: Dictionary) -> void:
	var at := Drawn.WAYS.find(Drawn.way_of(thing))
	gesture("tie", 0.6)
	game.sound.effect("cloth", 1.1, 0.8)
	keep(thing, "woven", Drawn.WAYS[(at + 1) % Drawn.WAYS.size()])
