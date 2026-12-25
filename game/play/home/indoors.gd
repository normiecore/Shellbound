extends HomeSet
## Beds, chairs and lamps, and whatever has clothes or letters in it.

var _tale := -1
var _warm_in := 0.0


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"bed", "bed_roll":
			used(thing)
			game._lie_down(thing)
		"armchair":
			sit(thing)
		"floor_lamp":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
		"stove":
			go_to(thing, _stoke.bind(thing))
		"dresser":
			go_to(thing, _clothes.bind(thing))
		"mirror":
			_before(thing, _clothes.bind(thing))
		"bookcase":
			go_to(thing, _read)
		_:
			return false
	return true


## Lit, or put out. Its warmth is felt by whoever is near.
func _stoke(thing: Dictionary) -> void:
	var on: bool = game.sim.switch(still(thing))
	game.sound.effect("knock", 0.8, 0.7)
	game.home.refresh()
	game.home.pop(int(thing.uid), 0.05, false)
	gesture("pat", 0.6)
	if on and not game.sim.seen("told:stove"):
		game.sim.mark_seen("told:stove")
		say("stove")


func step(dt: float) -> void:
	_warm_in -= dt
	if _warm_in > 0.0:
		return
	_warm_in = 2.0
	if game.shore or game.travel.seated:
		return
	for item: Dictionary in game.sim.state.home.items:
		if item.id == "stove" and game.sim.is_on(item) and node_of(item) and node_of(item).position.distance_to(game.person.position) < 2.4:
			Kitchen.warm_up(game.sim, game.clock.now())
			return


## The same clothes as in the sewing basket.
func _clothes(thing: Dictionary) -> void:
	game.home.pop(int(thing.uid), 0.06, false)
	game.sound.effect("cloth", 1.0, 0.8)
	game.satchel.open("sewing")


## Stands in front of a thing rather than anywhere beside it, if there is room, and turns to it.
func _before(thing: Dictionary, then: Callable) -> void:
	var out := (Basis(Vector3.UP, -int(thing.turn) * PI * 0.5) * Vector3.BACK).round()
	var tile := Sim.tile_of(thing) + Vector2i(int(out.x), int(out.z))
	if not game.open_at_home(tile) or not game.home.can_cross(Sim.tile_of(thing), tile - Sim.tile_of(thing)) or game.sim.terrace_of(tile) != game.sim.terrace_of(Sim.tile_of(thing)):
		go_to(thing, then)
		return
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if still(thing).is_empty() or node_of(thing) == null:
			return
		var to: Vector3 = node_of(thing).position - game.person.position
		game.person.rotation.y = atan2(to.x, to.z)
		used(thing)
		then.call())


## One of the letters and tales found so far, a different one each time, the latest first.
func _read() -> void:
	var all := []
	var letters: Array = game.words.tides.letters
	for i in range(mini(int(Tides.of(game.sim).letters), letters.size()) - 1, -1, -1):
		all.append([letters[i]])
	for id: String in game.sim.state.secrets:
		if game.words.secrets.has(id):
			all.append(game.words.secrets[id])
	game.sound.effect("page", 1.0, 0.8)
	if all.is_empty():
		say("no_tales")
		return
	_tale = (_tale + 1) % all.size()
	game.hud.open_talk("", all[_tale], game.hud.close)


# --- The walls --------------------------------------------------------------------------------------------------------


## The looks a room can have, after a touch on its wall.
func fill(cloth: Cloth) -> void:
	if not game.rooms.on():
		return
	var now := int(game.sim.state.home.get("style", 0))
	for i in Rooms.STYLES.size():
		var look: String = Rooms.STYLES[i]
		cloth.things.append({"kind": "look", "id": look, "picture": _sample(look), "name": line(look), "under": "how it is now" if i == now else line(look + "_under")})


func _sample(look: String) -> Texture2D:
	var pictures: Dictionary = game.hud.thumbs
	if not pictures.has("room:" + look):
		_paint(look)
	return pictures.get("room:" + look)


func _paint(look: String) -> void:
	await Thumbs.add_room(game.hud.thumbs, game.look, self, look)
	for each: Dictionary in game.hud.cloth.things:
		if each.kind == "look" and each.id == look:
			each.picture = game.hud.thumbs.get("room:" + look)
	game.hud.cloth.queue_redraw()


func act(choice: Dictionary) -> void:
	if choice.kind == "look":
		game.hud.cloth.open = false
		game.rooms.dress(Rooms.STYLES.find(choice.id))
