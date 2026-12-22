class_name Satchel
extends Node
## Opening the satchel, sliding along its cloth, and pulling things up into the hand.

const PULL := 26.0  ## Points a thing is pulled up before it is in the hand.
const SHORT_NAMES := {"Driftwood bench": "Bench", "Stepping path": "Path", "Woven rug": "Rug", "Beach morning glory": "Glory"}

var game: Node
var _touching := false
var _from := Vector2.ZERO
var _moved := false
var _pull := -1


func _init(main: Node) -> void:
	game = main


## Whether a touch belongs to the satchel. Call before anything else looks at it.
func takes(event: InputEvent) -> bool:
	if game.hud.is_open():
		return false
	if game.hud.cloth.open or _touching:
		_touch(event)
		return true
	if event is InputEventScreenTouch and event.pressed and game.hud.satchel_has(event.position):
		_touching = true
		_from = event.position
		_moved = false
		_pull = -1
		open()
		return true
	return false


func open() -> void:
	fill()
	var cloth: Cloth = game.hud.cloth
	cloth.open = true
	cloth.held = -1
	game.hud.bump()
	game.hud.hush()
	game.sound.effect("page", 1.0, 0.8)
	game.sim.mark_seen("satchel")


func fill() -> void:
	var cloth: Cloth = game.hud.cloth
	var content: Content = game.content
	var bag: Dictionary = game.sim.state.bag
	var pictures: Dictionary = game.hud.thumbs
	cloth.things = []
	for id: String in bag.seeds:
		if int(bag.seeds[id]) > 0:
			_add("seed", id, pictures.get("seed:" + id), "seed" if int(bag.seeds[id]) == 1 else "%d seeds" % int(bag.seeds[id]), content.name_of(id))
	for id: String in bag.gifts:
		var gift: String = content.plants.get(id, {}).get("gift", "something")
		_add("gift", id, pictures.get("gift:" + id), "picked" if int(bag.gifts[id]) == 1 else "%d picked" % int(bag.gifts[id]), gift.capitalize())
	var stored := {}
	for item: Dictionary in bag.stored_items:
		stored[item.id] = stored.get(item.id, 0) + 1
	for id: String in stored:
		if content.objects.has(id):
			_add("stored", id, pictures.get(id), "put away" if stored[id] == 1 else "%d put away" % stored[id], content.name_of(id))
	for ready: bool in [true, false]:
		for id: String in content.objects:
			if content.objects[id].get("found", false):  # These are come upon, not made.
				continue
			var short := _short_of(id)
			if (short.is_empty()) != ready:
				continue
			var missing := 0
			for m: String in short:
				missing += int(short[m])
			if missing > 2:
				continue
			var cost: Dictionary = content.objects[id].cost
			_add("made", id, pictures.get(id), _list(cost), content.name_of(id))
			if not ready:
				cloth.things[-1].short = _list(short)
	for id: String in bag.keepsakes:
		_add("keepsake", id, pictures.get(id), "kept", {"s_teapot": "Teapot", "s_steps": "Worn tile", "s_hook": "Lamp glass"}.get(id, "Keepsake"))
	if game.sim.seen("made") or game.sim.seen("met_crab"):
		_add("book", "book", pictures.get("book"), "", "Crab book")
	_add("settings", "settings", pictures.get("settings"), "", "Settings")
	cloth.piles = []
	for m: String in ["driftwood", "stone", "fibre"]:
		cloth.piles.append([pictures.get(m), int(bag.materials.get(m, 0))])
	cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())


func _add(kind: String, id: String, picture: Texture2D, under: String, called: String) -> void:
	game.hud.cloth.things.append({"kind": kind, "id": id, "picture": picture, "under": under, "name": SHORT_NAMES.get(called, called)})


func _short_of(id: String) -> Dictionary:
	var out := {}
	var cost: Dictionary = game.content.objects[id].cost
	for m: String in cost:
		var gap := int(cost[m]) - int(game.sim.state.bag.materials.get(m, 0))
		if gap > 0:
			out[m] = gap
	return out


static func _list(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for m: String in cost:
		parts.append("%d %s" % [int(cost[m]), {"driftwood": "wood"}.get(m, m)])
	return ", ".join(parts)


func _touch(event: InputEvent) -> void:
	var cloth: Cloth = game.hud.cloth
	if event is InputEventScreenTouch and event.pressed:
		_touching = true
		_from = event.position
		_moved = false
		_pull = cloth.at_point(event.position)
		cloth.held = _pull
		if _pull >= 0:
			game.sound.effect("tap", 1.0, 0.5)
	elif event is InputEventScreenDrag:
		var by: Vector2 = event.position - _from
		if by.length() > 8.0:
			_moved = true
		if _pull >= 0 and by.y < -PULL and -by.y > absf(by.x) * 0.8:
			var thing: Dictionary = cloth.things[_pull]
			var index := _pull
			_pull = -1
			cloth.held = -1
			_pull_out(thing, index)
		elif _from.y > cloth.position.y:
			cloth.slide = clampf(cloth.slide - event.relative.x, 0.0, cloth.widest())
	elif event is InputEventScreenTouch:
		cloth.held = -1
		if not _moved and cloth.out > 0.6:
			if _from.y < cloth.position.y:
				cloth.open = false
				game.hud.hush()
			elif _pull >= 0:
				_tell(cloth.things[_pull])
		_touching = false
		_pull = -1


func _pull_out(thing: Dictionary, index: int) -> void:
	if thing.get("short", "") != "":
		game.hud.cloth.refuse(index)
		game.sound.effect("tap", 0.7, 0.7)
		game.hud.say("That needs %s more." % thing.short, 3.0)
		return
	if thing.kind in ["keepsake", "settings", "book"]:
		_tell(thing)
		return
	if game.mode == game.Mode.SHORE:
		game.hud.cloth.refuse(index)
		game.hud.say(game.words.hints.only_home % game.crab_name(), 3.0)
		return
	if game.travel.seated and thing.kind != "gift":
		game.travel.leave()
	if game.hands.take_out(thing.kind, thing.id):
		_touching = false
		game.hud.cloth.open = false


func _tell(thing: Dictionary) -> void:
	match thing.kind:
		"settings":
			_touching = false
			game.open_settings()
		"book":
			_touching = false
			game.crabs.open_book()
		"keepsake":
			game.hud.say(game.words.keepsakes.get(thing.id, "Something you don't recognise."), 6.0)
		"gift":
			game.hud.say(game.words.hints.give % game.crab_name(), 4.0)
		"seed":
			game.hud.say("%s Pull it up to plant it." % game.words.plants.get(thing.id, ""), 5.0)
		_:
			if thing.get("short", "") != "":
				game.hud.say("That needs %s more." % thing.short, 3.0)
			else:
				game.hud.say("%s Pull it up to take it out." % game.words.objects.get(thing.id, ""), 5.0)
