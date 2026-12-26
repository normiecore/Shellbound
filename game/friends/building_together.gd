class_name BuildingTogether
extends RefCounted
## Building one thing together in a visit. friends/together.gd holds it.

var together: Together
var _helped := false  ## The player has lent a hand with what is being built.
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


func is_building_on(tile: Vector2i) -> bool:
	return not together.site.is_empty() and tile in _site_cells()


func is_building_on_any(tiles: Array) -> bool:
	return not together.site.is_empty() and tiles.any(is_building_on)


func _site_cells() -> Array[Vector2i]:
	return game.here_sim().cells(together.site.id, Sim.tile_of(together.site), int(together.site.turn))


## The host has picked something. It is set out on the nearest clear ground.
func start_building(id: String) -> void:
	game.hud.close()
	if not together.hosting() or together.my_place() != 0:
		return
	var tile: Variant = Friends.room_for(game.sim, id, game.walker.tile, together.company.tiles().merged({together.company.tile_of("me"): "me"}))
	if tile == null:  # Only where somebody stands. They step aside.
		tile = Friends.room_for(game.sim, id, game.walker.tile)
	if tile == null:
		var size: Vector2i = game.content.size_of(id, 0)
		together.say("build_no_room", {"wide": size.x, "deep": size.y}, 5.0)
		return
	_set_site(Friends.new_site(id, tile))
	together.party.tell("site", _site_for_others())
	game.hud.say(Friends.build(id).say + " " + Friends.say("build_go"), 6.0)


func _site_for_others() -> Dictionary:
	return {"id": together.site.id, "tile": together.site.tile, "turn": together.site.turn, "done": together.site.done, "need": together.site.need, "many": together.site.by.size()} if not together.site.is_empty() else {}


func _set_site(to: Dictionary) -> void:
	var known: Dictionary = Friends.build(str(to.get("id", "")))
	if known.is_empty() or not to.get("tile") is Array or to.tile.size() != 2:
		together.site = {}
		if is_instance_valid(together._site_node):
			together._site_node.queue_free()
		together._site_node = null
		return
	var fresh: bool = together.site.is_empty() or together.site.id != to.id or Friends.tile(together.site.tile) != Friends.tile(to.tile) or not is_instance_valid(together._site_node)
	together.site = to
	together.site.need = int(known.steps)
	together.site.done = clampi(int(to.get("done", 0)), 0, together.site.need)
	together.site.turn = 0
	if fresh:
		_helped = false
		if is_instance_valid(together._site_node):
			together._site_node.queue_free()
		together._site_node = BuildingSite.new()
		game.here_home().add_child(together._site_node)
		together._site_node.build(game.look, together.site)
		together._site_node.position = game.here_home().thing_middle(together.site.id, Sim.tile_of(together.site), 0, false)
		if not together.hosting():
			game.hud.say(known.say + " " + Friends.say("build_go"), 5.0)
	else:
		together._site_node.site = together.site
		_show_progress()


func _show_progress() -> void:
	together._site_node.show_done(int(together.site.done))
	if together.my_place() != 0:
		return
	game.hands.thud(together.site.id if together.site.id != "sandcastle" else "earth", 0.6)
	game.crabs.tune([Chores.TUNE[mini(int(together.site.done), Chores.TUNE.size() - 1)]], 0.1, 0.3)


func _site_has(at: Vector2) -> bool:
	if together.site.is_empty() or not is_instance_valid(together._site_node) or together.my_place() != 0:
		return false
	var tile: Variant = game.here_home().tile_under(game.view.project_ray_origin(at), game.view.project_ray_normal(at))
	return tile != null and tile in _site_cells() or game.screen_gap(together._site_node.global_position + Vector3(0, 0.4, 0), at) < 40.0


## Goes over and keeps at it until it is done or the player walks off. Whoever sets out to help is one of the builders, so
## that somebody with far to walk isn't left out of it.
func _lend_a_hand() -> void:
	if together.my_place() != 0:
		return
	if together.hosting():
		_count_in("me")
	else:
		together.ask_host("help", {"coming": true})
	game.walker.go(_site_cells(), true, func() -> void: _work(game.walker.errand))


func _work(errand: int) -> void:
	var on := together._site_node
	while together.party and not together.site.is_empty() and errand == game.walker.errand and on == together._site_node:
		var person: PersonModel = game.person
		person.action = Chores.action_for(together._site_node.how())
		for i in 3:
			person.strike = 1.0
			await together.get_tree().create_timer(Together.STEP / 3.0).timeout
			if together.party == null or together.site.is_empty() or errand != game.walker.errand or on != together._site_node:
				break
		if together.party == null or together.site.is_empty() or errand != game.walker.errand or on != together._site_node:
			break
		if together.hosting():
			_help("me")
		else:
			if _helped and int(together.site.done) == int(together.site.need) - 1 and int(together.site.get("many", 2)) < 2:
				together.say("build_more")
				break
			_helped = true
			together.ask_host("help")
		if together.hosting() and not together.site.is_empty() and int(together.site.done) == int(together.site.need) - 1 and together.site.by.size() < 2:
			together.say("build_more")
			break
	if errand == game.walker.errand and game.person.action in ["hammer", "pat", "tie", "dig"]:
		game.person.action = ""


## Host only: somebody is on their way to help.
func _count_in(id: String) -> void:
	if not together.site.is_empty() and id not in together.site.by:
		together.site.by.append(id)
		together.party.tell("site", _site_for_others())


## Host only: somebody has done a step's worth. It is built in the garden, wherever they or the host have gone since.
func _help(id: String) -> void:
	together.in_garden(_count_step.bind(id))


func _count_step(id: String) -> void:
	if together.site.is_empty():
		return
	var many: int = together.site.by.size()
	var counted := Friends.help(together.site, id)
	if not counted and together.site.by.size() == many:
		return
	if counted:
		_show_progress()
	if not Friends.is_done(together.site):
		together.party.tell("site", _site_for_others())
		return
	var names := []
	for who: String in together.site.by:
		var name: String = Friends.shown(game.sim) if who == "me" else together._names_of.get(who, "")
		if name not in names:
			names.append(name)
	var now: float = game.clock.now()
	var built := together.site
	_set_site({})
	together.party.tell("site", {})
	var item := Friends.finish(game.sim, built, names, now)
	var copy := {"kind": "stored", "id": Friends.build(built.id).copy, "by": names, "built_utc": now}
	for who: String in built.by:
		together.guests.did(who, "build")
		if who == "me":
			Friends.receive(game.sim, copy)
		elif together.party.people.has(who):
			together._give(who, copy, {"why": "copy"}, false)
		else:
			together._owe(who, copy, "copy")
	together._tell_changes()  # So that it stands there as the site goes.
	if together.my_place() == 0:  # What a hand holds in a room has its places there.
		game.hands.look_again()
	game.home.refresh()
	if item.has("uid"):
		game.home.pop(int(item.uid), 0.2)
	together.party.tell("built", {"id": built.id, "by": names})
	_celebrate(built.id, names)


func _celebrate(id: String, names: Array) -> void:
	if Friends.build(id).is_empty():
		return
	game.crabs.tune([0, 4, 7, 12, 16, 19], 0.11, 0.5)
	game.buzz(0.6)
	game.person.play("cheer")
	for g: Company.Guest in together.company.people.values():
		g.person.play("cheer")
	for item: Dictionary in game.here_sim().state.home.items if together.my_place() == 0 else []:
		if item.id == id and item.has("by") and game.here_home() and game.here_home().things.has(int(item.uid)):
			game.crabs.sparkle(game.here_home().things[int(item.uid)].global_position + Vector3(0, 0.6, 0))
	game.hud.say(Friends.say("build_done", {"thing": game.content.name_of(id), "names": Friends.listed(names.map(Friends.name_of))}) + (" " + Friends.say("build_copy") if together.hosting() else ""), 6.0)


## Who made this, and when.
func tell_builders(thing: Dictionary) -> void:
	var words: String = game.words.objects.get(thing.id, "")
	var by := Friends._list(thing.get("by"))  # A neighbour's present says whose it was, in one word.
	if not by.is_empty():
		var day := Time.get_date_dict_from_unix_time(int(float(thing.get("built_utc", 0.0)) + GameClock.zone()))
		var date := "%d %s" % [day.day, ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][day.month]]
		words = Friends.say("built_by", {"names": Friends.listed(by.map(Friends.name_of)), "date": date}) + " " + words
	game.hud.say(words, 5.0)
