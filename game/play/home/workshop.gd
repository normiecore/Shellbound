extends HomeSet
## What the things made at the workbench do when they are touched. The bench itself is in craft.gd, the rules are in
## core/workshop.gd, and who comes to a feeder is in data/wildlife.json.

var _filling := {}  ## The feeder the cloth was opened for.
var _count := -1  ## Helpings in all the feeders, to see that one is gone.
var _look_again := 0.0


func new_home() -> void:
	_filling = {}
	_count = -1


func touch(thing: Dictionary, _at: Vector2) -> bool:
	if thing.id == "feeder":
		go_to(thing, _at_feeder.bind(thing), false)
		return true
	match thing.id:
		"copper_bell": go_to(thing, _ring.bind(thing))
		"wax_lamp":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
		"reed_nest", "bark_hollow", "sandstone_bank": go_to(thing, _look_in.bind(thing))
		_: return false
	return true


## Everybody who lives here and isn't asleep comes to see.
func _ring(bell: Dictionary) -> void:
	used(bell)
	gesture("pat", 0.5)
	game.sound.effect("bell", 1.0, 1.0)
	game.buzz(0.4)
	var part := part_of(bell, "bell")
	if part:
		var t := part.create_tween()
		t.tween_method(func(k: float) -> void: part.rotation.x = 0.55 * sin(k * TAU * 3.0) * pow(1.0 - k, 1.5), 0.0, 1.0, 2.6)
	if game.rooms.on():
		say("bell_indoors", 5.0)
		return
	var n: int = game.kin.call_all() + game.crabs.call_all()
	if n == 0 or not game.sim.seen("rung"):
		var lives_here: bool = Kin.mine(game.sim).any(func(c: Dictionary) -> bool: return c.met) or not game.sim.crabs.mine().is_empty()
		say("rung" if n > 0 else "resting" if lives_here else "nobody", 4.0)
	if n > 0:
		game.sim.mark_seen("rung")


## Whether somebody is at its door now, or is likely to be.
func _look_in(shelter: Dictionary) -> void:
	used(shelter)
	if game.rooms.on():
		say("shelter_indoors", 5.0)
		return
	var node := node_of(shelter)
	var there: bool = node != null and game.wildlife.at_home.ones.any(func(one: Critters.One) -> bool: return one.spot.ends_with("_door") and one.node.global_position.distance_to(node.global_position) < 1.6)
	say("home_to" if there else "to_let_" + str(shelter.id), 4.5)


## A channel is walked on like a path. A touch right on one says whether it runs.
func touch_ground(thing: Dictionary, _tile: Vector2i, _at: Vector2) -> bool:
	if not Workshop.is_channel(thing.id) or game.sim.seen("channel_told"):
		return false
	var runs := Workshop.running(game.sim).has(Sim.tile_of(thing))
	say("runs" if runs else "dry", 5.0)
	if runs:
		game.sim.mark_seen("channel_told")
	return false


func _at_feeder(feeder: Dictionary) -> void:
	if not Workshop.left(feeder).is_empty():
		_collect(feeder)
	elif game.rooms.on():
		say("feeder_indoors", 5.0)
	elif Workshop.food(feeder) >= Workshop.HOLDS:
		say("full")
	elif Kitchen.larder(game.sim).is_empty():
		say("empty" if Workshop.food(feeder) == 0 else "filled")
	else:
		_filling = feeder
		lay_out()


func fill(_cloth: Cloth) -> void:
	for id: String in Kitchen.larder(game.sim):
		game.satchel.add_gift(id)


func act(choice: Dictionary) -> void:
	game.hud.cloth.open = false
	if not still(_filling).is_empty():
		_put_in(_filling, choice.id)


func takes(thing: Dictionary, how: String, id: String) -> bool:
	return thing.id == "feeder" and not game.rooms.on() and how == "gift" and Kitchen.is_edible(game.sim.content, id) and Workshop.food(thing) < Workshop.HOLDS


func given(thing: Dictionary, how: String, id: String) -> bool:
	if thing.id == "feeder" and how == "gift" and game.rooms.on() and Kitchen.is_edible(game.sim.content, id):  # Nobody comes to it in there.
		say("feeder_indoors", 5.0)
		game.hud.bump()
		return true
	return thing.id == "feeder" and how == "gift" and _put_in(thing, id)


func _put_in(feeder: Dictionary, id: String) -> bool:
	if Workshop.fill(game.sim, feeder, id) == 0:
		say("full" if Workshop.food(feeder) >= Workshop.HOLDS else "empty")
		return false
	used(feeder)
	gesture("pick", 0.6)
	game.sound.effect("place", 1.2, 0.7)
	say("filled")
	game.home.refresh()
	return true


func _collect(feeder: Dictionary) -> void:
	var from := node_of(feeder).global_position + Vector3(0, 0.7, 0)
	var got := Workshop.collect(game.sim, feeder)
	gesture("pick", 0.6)
	for id: String in got:
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put(Scenery.pickup("seed"), flying)
		flying.global_position = from
		game.into_satchel(flying, flying.queue_free)
	game.sound.play("pick")
	if not got.is_empty():
		say("collected", 5.0, {"what": "a seed" if got.size() == 1 else "some seeds"})
	game.home.refresh()


## Somebody has eaten, so the heap is lower and there may be something in the dish.
func step(dt: float) -> void:
	_look_again -= dt
	if _look_again > 0.0:
		return
	_look_again = 1.0
	var now := 0
	for f: Dictionary in Workshop.feeders(game.sim):
		now += Workshop.food(f)
	if now != _count:
		_count = now
		game.home.refresh()
