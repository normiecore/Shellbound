class_name Uses
extends Node
## What each thing in the garden does when it is touched. If it looks usable, it is used here.

const DRINKING := 14.0  ## Seconds small animals stay round a bowl that has just been splashed in.

var game: Node
var _rung := -99.0
var _answers := 0
var _knocks := 0
var _dips := 0
var _knew := -99.0
var _waves := 0


func _init(main: Node) -> void:
	game = main


## Returns whether the touch did something. If not, the thing only has something to say.
func touch(thing: Dictionary, at: Vector2) -> bool:
	if game.together.use(thing):
		return true
	if game.cooking.is_on(thing):
		return game.cooking.hurry()
	if game.pastimes.use(thing):
		return true
	if Sites.is_site(thing.id):
		game.sites.touch(thing)
		return true
	match thing.id:
		"washing_line":
			if not game.stories.hang(thing):
				game.dressing.touch_line(thing, at)
		"sewing_basket": game.dressing.touch_basket(thing)
		"fire_ring": game.cooking.touch_fire(thing)
		"lantern", "door_lamp": _lantern(thing)
		"water_bowl", "small_pond": _splash(thing)
		"table": _table(thing)
		"bench", "tarp_shelter", "flat_stone", "little_boat", "low_wall": sit(thing)
		"arbour": game.furniture.sets.rest.ride(thing)
		"hut", "cottage": game.stories.go_in(thing)
		"shell_chime": game.stories.chime(thing)
		"perch_post": game.stories.whistle(thing)
		"deep_bell": _bell(thing)
		"first_cup": _first_cup(thing)
		"tin_bath": _tin_bath(thing)
		"big_teapot": _big_teapot(thing)
		"keepsake_shelf": _shelf(thing)
		Cups.DRESSER: game.cups.open_page()
		Bond.SHELL: game.bond.take(thing)
		"burrow_box": return _burrow(thing)
		"hammock": game._lie_down(thing)
		"pot": return _pot(thing)
		"feast_table":
			sit(thing)
			game.together.tell_builders(thing)
		"lantern_string":
			_lantern(thing)
			game.together.tell_builders(thing)
		"small_lantern_string":
			_lantern(thing)
			game.together.tell_builders(thing)
		"sandcastle", "driftwood_arch", "small_sandcastle", "small_driftwood_arch", "small_feast_table": game.together.tell_builders(thing)
		Visits.HALF: game.together.neighbours.touch_shell()
		Friends.PARCEL: game.together.open_parcel(thing)
		_: return game.furniture.touch(thing, at)
	return true


func _lantern(lantern: Dictionary) -> void:
	game.sound.effect("lamp_on" if game.sim.switch(lantern) else "lamp_off", 1.0, 0.9)
	game.buzz(0.15)
	game.home.refresh()


## The crab knows this one. It answers, not always at once, and everybody small looks up.
func _bell(bell: Dictionary) -> void:
	game.sound.effect("bell", 0.55, 0.9)
	game.sound.effect("note", 0.375, 0.4)
	game.home.pop(int(bell.uid), 0.07, false)
	game.buzz(0.3)
	var here: int = game.homes
	if game.time() - _rung < 9.0:
		return
	_rung = game.time()
	await get_tree().create_timer(1.6).timeout
	if here != game.homes or game.mode != game.Mode.HOME or game.hud.is_open():
		return
	game.crab.happy = 3.0
	game.sound.effect("crab", 0.5, 0.9)
	game.sound.effect("pad", 0.375, 0.6)
	var lines: Array = game.words.chamber.home
	game.hud.say((lines[_answers % lines.size()] as String) % game.sentence_name(), 4.5)
	_answers += 1


## The crab knows it at once, and says so with the claw that can be seen from here.
func _first_cup(cup: Dictionary) -> void:
	game.sound.effect("cup", 1.1, 0.7)
	game.home.pop(int(cup.uid), 0.05, false)
	game.buzz(0.15)
	if game.time() - _knew < 6.0 or game.crab_is_moving():
		return
	_knew = game.time()
	var here: int = game.homes
	await get_tree().create_timer(0.5).timeout
	if here != game.homes or game.mode != game.Mode.HOME or game.hud.is_open():
		return
	var crab: CrabModel = game.crab
	crab.happy = 3.0
	crab.tap_side = 1
	var wave := create_tween().set_trans(Tween.TRANS_SINE)
	wave.tween_property(crab, "tap_claw", 1.0, 0.8)
	for i in 2:
		wave.tween_property(crab, "tap_claw", 0.88, 0.3)
		wave.tween_property(crab, "tap_claw", 1.0, 0.3)
	wave.tween_property(crab, "tap_claw", 0.0, 0.8)
	game.sound.effect("crab_yes", 1.0, 0.6)
	var lines: Array = game.words.cupboard.home
	game.hud.say((lines[_waves % lines.size()] as String) % game.sentence_name(), 4.5)
	_waves += 1


## A hand in the water, and whoever is small or has wings takes it for an invitation.
func _tin_bath(bath: Dictionary) -> void:
	_splash(bath)
	var here: int = game.homes
	await get_tree().create_timer(1.8).timeout
	if here != game.homes or game.mode != game.Mode.HOME or not game.home.things.has(int(bath.uid)):
		return
	game.furniture.sets.garden.birds_to(bath)
	if game.hud.is_open() or _dips > 2:
		return
	game.hud.say(game.words.bath.home[_dips], 4.5)
	_dips += 1


## A knock on the side, and whoever is in there looks up.
func _big_teapot(pot: Dictionary) -> void:
	game.sound.effect("place_clay", 1.35, 0.6)
	game.home.pop(int(pot.uid), 0.06, false)
	game.buzz(0.15)
	var taken: bool = game.crabs.at_home.is_taken(int(pot.uid))
	var lines: Array = game.words.hut.home_taken if taken else game.words.hut.home
	if taken:
		game.sound.effect("scuttle", 1.2, 0.5)
	game.hud.say(lines[_knocks % lines.size()], 4.5)
	_knocks += 1


## An empty pot wants a seed. One with a plant in it is touched as a plant, so it never gets here.
func _pot(pot: Dictionary) -> bool:
	if not game.sim.plant_at(Sim.tile_of(pot)).is_empty() or game.sim.state.bag.seeds.values().all(func(n: Variant) -> bool: return int(n) < 1):
		return false
	game.satchel.open()
	game.hud.say(game.words.home.pot, 4.0)
	return true


# --- Sitting ----------------------------------------------------------------------------------------------------------


## The tiles of a rug or a flat stone that nothing stands on, nearest `near` first.
func _free_cells(item: Dictionary, near: Vector2i) -> Array:
	if item.is_empty():
		return []
	var taken: Dictionary = game.together.company.tiles()
	var free: Array = game.here_sim().cells(item.id, Sim.tile_of(item), int(item.turn)).filter(func(t: Vector2i) -> bool: return game.open_at_home(t) and not taken.has(t))
	free.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - near).length_squared() < (b - near).length_squared())
	return free


## Whether it is sat on a tile at a time, like a rug.
func _by_tile(id: String) -> bool:
	return id == "flat_stone" or game.content.is_ground(id)


func can_sit(item: Dictionary) -> bool:
	return not (_free_cells(item, game.walker.tile) if _by_tile(item.id) else game.together.free_seat(item, true)).is_empty()


## Goes to a seat, sits, then does `then`. On a rug it is the tile `on`, or the nearest free one.
func sit(item: Dictionary, then := Callable(), on: Variant = null) -> void:
	if not _by_tile(item.id):
		game._use(item, then)
		return
	var free := _free_cells(item, on if on != null else game.walker.tile)
	if free.is_empty():
		if game.together.party:
			game.together.say_taken()
		return
	var tile: Vector2i = free[0]
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if tile not in _free_cells(game.here_sim().by_uid(int(item.uid)), tile):  # It has been moved, or somebody was quicker.
			return
		var seat: Array = ObjectModels.SEATS["rug:sit"] if item.id == "rug" else ObjectModels.seat(item.id)
		# Facing out, away from the shell, unless they came in on the other side.
		game.walker.take_seat(Transform3D(Basis(Vector3.UP, seat[1]), game.here_home().tile_middle(tile) + seat[0]), seat[2])
		game.together.sat_on(item)
		game.here_home().pop(int(item.uid), 0.03, false)
		if then.is_valid():
			then.call())


## Down on the grass or the sand, right where they are, facing `yaw`.
func sit_here(yaw: float, then := Callable()) -> void:
	game.walker.take_seat(Transform3D(Basis(Vector3.UP, yaw), game.person.position + ObjectModels.SEATS["rug:sit"][0]), "floor")
	if then.is_valid():
		then.call()


# --- Water ------------------------------------------------------------------------------------------------------------


func _splash(bowl: Dictionary) -> void:
	game.walker.go(game.sim.cells(bowl.id, Sim.tile_of(bowl), int(bowl.turn)), true, func() -> void:
		if not game.home.things.has(int(bowl.uid)):
			return
		game.person.action = "splash"
		game.sound.play("water")
		game.drip(game.home.things[int(bowl.uid)].global_position + Vector3(0, 0.25, 0))
		game.home.pop(int(bowl.uid), 0.08, false)
		game.home.call_to_drink(Sim.tile_of(bowl), DRINKING)
		await get_tree().create_timer(1.1).timeout
		if game.person.action == "splash":
			game.person.action = "")


# --- The shelf and the burrow -----------------------------------------------------------------------------------------


func _shelf(shelf: Dictionary) -> void:
	game.walker.go(game.sim.cells(shelf.id, Sim.tile_of(shelf), int(shelf.turn)), true, func() -> void:
		if game.sim.by_uid(int(shelf.uid)).is_empty():
			return
		var on: Array = Shelf.shows(shelf)
		if on.size() < Shelf.room(shelf) and not game.sim.state.bag.keepsakes.is_empty():
			_laying = int(shelf.uid)
			game.satchel.open("table")
		elif on.is_empty():
			game.stories.say("shelf", 4.0)
		else:
			_told_of = (_told_of + 1) % on.size()
			game.hud.say(game.words.keepsakes.get(on[_told_of], ""), 5.0))


var _told_of := -1


func _burrow(_box: Dictionary) -> bool:
	if game.sim.creature_step("penguin") == "":
		return false
	game.stories.say("burrow_night" if game.light_now() in ["dusk", "night"] else "burrow_day", 4.0)
	game.sound.effect("chirp", 0.5, 1.0)
	return true


# --- The table --------------------------------------------------------------------------------------------------------


func _table(table: Dictionary) -> void:
	game.walker.go([Sim.tile_of(table)] as Array[Vector2i], true, func() -> void:
		if game.sim.by_uid(int(table.uid)).is_empty():
			return
		if table.get("holds") != null:
			_take_from(table)
			return
		_laying = int(table.uid)
		if _for_table().is_empty():
			game.hud.say(game.words.home.table, 3.6)
		else:
			game.satchel.open("table"))


var _laying := -1  ## The table something is being chosen for.


func _take_from(table: Dictionary) -> void:
	var node := Node3D.new()
	game.add_child(node)
	var held: Dictionary = game.sim.take_held(table)
	game.home.refresh()
	game.sound.play("pick")
	if held.kind == "dish":
		node.queue_free()
		game.cooking.eat(held.id)
		return
	game.look.put_mesh(FoodModels.keepsake(held.id) if held.kind == "keepsake" else PlantModels.gift(held.id), node)
	node.global_position = game.home.things[int(table.uid)].global_transform * ObjectModels.PLATE
	game.into_satchel(node, node.queue_free)


## Everything that would look right on a table: [kind, id].
func _for_table() -> Array:
	var out := []
	var shelf: bool = Shelf.room(game.sim.by_uid(_laying)) > 0
	for id: String in game.sim.state.kitchen.dishes if not shelf else []:
		out.append(["dish", id])
	for id: String in game.sim.state.bag.keepsakes:
		out.append(["keepsake", id])
	for id: String in game.sim.state.bag.gifts if not shelf else {}:
		if int(game.sim.state.bag.gifts[id]) > 0:
			out.append(["gift", id])
	return out


func fill(cloth: Cloth) -> void:
	for each: Array in _for_table():
		match each[0]:
			"dish": game.satchel.add_dish(each[1])
			"keepsake": game.satchel.add_keepsake(each[1])
			"gift": game.satchel.add_gift(each[1])


func act(thing: Dictionary) -> void:
	lay(game.sim.by_uid(_laying), thing.kind, thing.id)
	game.hud.cloth.open = false


## Puts one thing on a table. Returns whether it is there now.
func lay(table: Dictionary, kind: String, id: String) -> bool:
	if kind == "keepsake" and Shelf.put(game.sim, table, id):
		game.home.refresh()
		game.hands.thud(table.id, 0.7)
		return true
	if table.is_empty() or table.id != "table" or not game.sim.set_on(table, kind, id):
		return false
	game.home.refresh()
	game.hands.thud("table", 0.7)
	return true


## An empty table under a point on the screen, or nothing.
func table_at(at: Vector2) -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == "table" and item.get("holds") == null and game.home.things.has(int(item.uid)) \
				and game.screen_gap(game.home.things[int(item.uid)].global_transform * ObjectModels.PLATE, at) < 44.0:
			return item
	return {}
