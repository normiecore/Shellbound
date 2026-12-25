extends "res://tests/walls_test.gd"
## Divides a drawn house and a cottage into rooms by touch: walls go up on the lines between tiles, open into doorways and
## are filled again, and nobody is ever shut in. The rules are in core/inner.gd.
## godot --headless --path game --fixed-fps 160 -s res://tests/inner_walls_test.gd


func play() -> void:
	rules()
	await in_a_house()
	await hung_on_one()
	await kept()
	await a_cottage()


func inner(tile: Vector2i, turn: int) -> Dictionary:
	return put("inner_wall", tile, turn)


## What nobody has to touch anything for.
func rules() -> void:
	check(not sim.can_place("inner_wall", Vector2i(2, 2), 1), "no wall stands in the garden")
	draw_house()
	check(sim.can_place("inner_wall", Vector2i(2, 2), 1), "one stands in a house")
	check(not sim.can_place("inner_wall", Vector2i(4, 2), 1), "but not where the house has a wall of its own")
	check(not sim.can_place("inner_wall", Vector2i(2, 1), 0), "nor at the back")
	var walls := range(1, 5).map(func(y: int) -> Dictionary: return inner(Vector2i(2, y), 1))
	var kinds := walls.map(func(w: Dictionary) -> String: return Inner.kind_at(sim, Sim.tile_of(w), 1))
	check(kinds.count("door") == 1 and kinds.count("wall") == 3, "the last one is a doorway by itself: %s" % [kinds])
	check(House.plan(sim).inner.size() == 4 and Inner.part_round(sim, Vector2i(1, 1)).size() == 8 and Inner.part_round(sim, Vector2i(4, 4)).size() == 8, "and there are two rooms")
	var door: int = kinds.find("door")
	check(Inner.change(sim, walls[door]) == "only", "which can't be filled")
	var other: int = (door + 1) % 4
	check(Inner.change(sim, walls[other]) == "door", "another is opened")
	check(Inner.kind_at(sim, Sim.tile_of(walls[door]), 1) == "door", "and the first stays open")
	check(Inner.change(sim, walls[door]) == "wall", "now that one can be filled")
	check(not House.can_cross(sim, Vector2i(2, 1 + door), Vector2i.RIGHT) and House.can_cross(sim, Vector2i(2, 1 + other), Vector2i.RIGHT), "people walk through the doorway and not through the wall")
	check(not sim.can_place("bench", Vector2i(2, 1 + door), 0) or sim.content.size_of("bench", 0).x == 1, "nothing stands through it")
	for wall: Dictionary in walls:
		sim.put_away(wall)
	check(House.plan(sim).inner.is_empty() and sim.stored_count("inner_wall") == 4, "they all go into the satchel")
	sim.state.bag.stored_items.clear()
	main.home.refresh()


func lay(tile: Vector2i, side: int) -> Dictionary:
	take("inner_wall")
	await let_go_at(func() -> Vector2: return on_screen(main.home.to_global(main.hands.rim_at(tile, side) + Vector3(0, 0.85, 0))) + Vector2(0, Hands.ABOVE))
	var there: Dictionary = Rims.all(sim).get(Rims.line(tile, side), {})
	check(there.get("id", "") == "inner_wall", "a wall goes up at %s, side %d: %s" % [tile, side, main.hud.toast_text()])
	return there


func token(kind: String) -> int:
	return main.arrange.tokens.find_custom(func(t: Dictionary) -> bool: return t.kind == kind)


func press(kind: String) -> void:
	await until(func() -> bool: return token(kind) >= 0 and main.arrange.tokens[token(kind)].at != Vector2.INF, "there is a button to %s" % kind)
	if token(kind) >= 0:
		main.arrange._act(main.arrange.tokens[token(kind)])


func in_a_house() -> void:
	main.walker.enter(Vector2i(3, 4), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	await recentre()
	take("inner_wall")
	main.hands.let_go()
	check(sim.stored_count("inner_wall") == 1, "let go over the satchel, it stays there")
	sim.state.bag.stored_items.clear()
	var walls := []
	for x in range(1, 5):
		walls.append(await lay(Vector2i(x, 2), 2))
	await wait(2.0)
	await picture("inner-front")
	var full := func(w: Dictionary) -> bool: return main.home.things[int(w.uid)].get_child(0).visible
	check(walls.all(func(w: Dictionary) -> bool: return full.call(w)), "whoever stands before the walls sees them whole")
	main.walker.enter(Vector2i(3, 1), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	check(not walls.any(func(w: Dictionary) -> bool: return full.call(w)), "and from behind them they are low")
	await picture("inner-behind")
	main.walker.enter(Vector2i(3, 4), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	var wall: Dictionary = walls.filter(func(w: Dictionary) -> bool: return Inner.kind_at(sim, Sim.tile_of(w), int(w.turn)) == "wall")[0]
	main.arrange.clear()
	main.hands._warm_for = 0.0
	await tap_at(on_screen(main.home.things[int(wall.uid)].to_global(Vector3(0, 1.1, -0.5))))
	await wait(0.4)
	await press("door")
	check(Inner.kind_at(sim, Sim.tile_of(wall), int(wall.turn)) == "door", "a button opens a doorway")
	check("turn" not in main.arrange.tokens.map(func(t: Dictionary) -> String: return t.kind), "there is nothing to turn")
	await wait(0.4)
	await press("fill")
	check(Inner.kind_at(sim, Sim.tile_of(wall), int(wall.turn)) == "wall", "and fills it again")
	var last: Dictionary = walls.filter(func(w: Dictionary) -> bool: return Inner.kind_at(sim, Sim.tile_of(w), int(w.turn)) == "door")[0]
	main.furniture.sets.inner.change(last)
	check(main.hud.toast_text() == main.content.said.inner.only, "the only way through stays: " + main.hud.toast_text())
	main.walker.go([Vector2i(2, 1)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == Vector2i(2, 1), "somebody walks through to the other room")


func hung_on_one() -> void:
	main.walker.enter(Vector2i(3, 4), main.home.tile_middle, main.open_at_home)
	await wait(1.5)
	var wall: Dictionary = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Inner.is_wall(i.id) and Inner.kind_at(sim, Sim.tile_of(i), int(i.turn)) == "wall")[0]
	var tile := Vector2i(int(wall.tile[0]), 3)
	var painting := await hang("painting", tile, 0)
	await wait(1.0)
	check(main.home.things[int(painting.uid)].visible, "a painting hangs on a wall inside")
	await picture("inner-hung")
	main.furniture.sets.inner.change(wall)
	check(Inner.kind_at(sim, Sim.tile_of(wall), int(wall.turn)) == "wall", "a wall with something on it isn't opened")
	main.arrange.put_away([wall])
	check(sim.stored_count("painting") == 1 and sim.stored_count("inner_wall") == 1, "put away, the wall takes the painting along: %s" % [sim.state.bag.stored_items])
	main.arrange._bring_out()
	check(Hanging.at(sim, tile, 0).get("id", "") == "hung_painting", "and Undo brings back both")


## It is all there when the home is read again, whatever order it was in.
func kept() -> void:
	var before: int = sim.state.home.items.size()
	sim.state.home.items.reverse()
	var state: Dictionary = JSON.parse_string(JSON.stringify(sim.state))
	Mend.home(state, sim.content, main.clock.now())
	check(state.home.items.size() == before and state.bag.stored_items.is_empty(), "a home is read with its walls and what hangs on them: %d of %d, %s" % [state.home.items.size(), before, state.bag.stored_items])
	check(SaveFile.version_of(sim.state) == 4, "builds that know of no walls inside leave it alone")
	main.hud.hush()
	var square := House.at(sim, Vector2i(3, 2))
	check(not square.is_empty(), "the house still stands")
	main.build.take_down(Vector2i(3, 2))
	await wait(0.5)
	check(Inner.astray(sim).is_empty() and Hanging.astray(sim).is_empty(), "with a piece of the house gone, no wall stands in the open")


func a_cottage() -> void:
	for item: Dictionary in sim.state.home.items.duplicate():
		sim.put_away(item)
	sim.state.home.items.clear()
	sim.state.bag.stored_items.clear()
	main.home.refresh()
	var cottage := put("cottage", Vector2i(1, 1))
	main.home.refresh()
	await wait(0.5)
	main.uses.touch(cottage, Vector2(195, 400))
	await until(func() -> bool: return main.rooms.on() and main.mode == main.Mode.HOME and main._page <= 0.05, "they are inside", 40.0)
	await wait(1.0)
	var r := Content.rect_of("room_cottage")
	for x in range(r.position.x, r.end.x):
		inner(Vector2i(x, 1), 2)
	main.home.refresh()
	await wait(2.0)
	await picture("inner-cottage")
	check(Inner.part_round(sim, r.position).size() == 12, "a cottage has two rooms too")
	var door: Dictionary = House.plan(sim).inner
	check(door.values().count("door") == 1, "with a way between them")
	main.walker.go([r.position + Vector2i(2, 0)] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == r.position + Vector2i(2, 0), "and somebody walks through it")
