extends HomeSet
## Lights: a touch lights them or puts them out.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"candle_jars", "shell_lamp":
			game.sound.effect("tap", 1.3 if game.sim.switch(thing) else 0.9, 1.0)
			game.home.refresh()
			used(thing)
			return true
	return false
