extends HomeSet
## Walls inside a house (core/inner.gd). A touch on one lays out what can be done with it. The button to open a doorway, or
## to fill it again, is one of those (play/arrange.gd).


func change(wall: Dictionary) -> void:
	if Inner.kind_at(game.sim, Sim.tile_of(wall), int(wall.turn)) == "wall" and not Inner.hung_on(game.sim, [wall]).is_empty():
		game.sound.effect("tap", 0.7, 0.7)
		say("hung")
		return
	var now := Inner.change(game.sim, wall)
	used(wall)
	if now == "only":
		game.sound.effect("tap", 0.7, 0.7)
		say("only")
		return
	game.home.refresh()
	game.home.pop(int(wall.uid), 0.06)
	game.hands.thud(wall.id, 0.8)
	game.buzz(0.2)
