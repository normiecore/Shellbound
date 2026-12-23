class_name Satchel
extends Node
## Opening the satchel, sliding along its cloth, and pulling things up into the hand.

const PULL := 26.0  ## Points a thing is pulled up before it is in the hand.
const CLOSE := 0.5  ## How far the view comes in while somebody works at the basket or the fire.
const SHORT_NAMES := {"Bitter-sweet greens": "Bitter-sweet", "Everything pot": "Everything", "Driftwood bench": "Bench", "Stepping path": "Path", "Woven rug": "Rug", "Beach morning glory": "Glory", "Hut with a window": "Hut", "Low stone wall": "Stone wall", "Little upturned boat": "Little boat", "Keepsake shelf": "Shelf", "Toasted coconut": "Coconut", "Pandanus sweets": "Sweets",
	"Coconut lime pudding": "Lime pudding", "Banana coconut cakes": "Coconut cakes", "Greens with lime": "Lime greens",
	"Rosemary bananas": "Bananas", "Banana lime fool": "Lime fool", "Ginger banana loaf": "Banana loaf", "Berry banana split": "Banana split",
	"Banana taro fritters": "Fritters", "Herbed coconut": "Coconut", "Rosemary limeade": "Limeade", "Pandanus skewers": "Skewers",
	"Coconut ginger soup": "Coconut soup", "Pink coconut ice": "Coconut ice", "Pandanus custard": "Custard", "Ginger lime fizz": "Lime fizz",
	"Lime and berry jelly": "Berry jelly", "Pandanus marmalade": "Marmalade", "Lime taro chips": "Taro chips", "Ginger berry crumble": "Crumble",
	"Ginger taro soup": "Taro soup", "Sore throat tea": "Throat tea"}

var game: Node
var mode := ""  ## What the cloth is laid out for: "" for the satchel itself, or "sewing", "cooking" or "table".
var linger := 0.0  ## Seconds the view stays close after the cloth is rolled up.
var _zoom := -1.0  ## What the view goes back to.
var _touching := false
var _flick := 0.0
var _from := Vector2.ZERO
var _moved := false
var _pull := -1
var _page_on := -1  ## The page under the finger.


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


## The view comes in close while something is being sewn or cooked, and goes back out after.
func _process(dt: float) -> void:
	if _zoom < 0.0 or game.mode != game.Mode.HOME:
		_zoom = -1.0
		return
	var cloth: Cloth = game.hud.cloth
	if cloth.open or game.hands.busy():
		linger = maxf(linger, 0.3)
	linger -= dt
	var to := minf(_zoom, CLOSE) if linger > 0.0 else _zoom
	if linger <= 0.0 and (game.fingers_down() > 1 or absf(game.view.zoom - to) < 0.01):
		_zoom = -1.0
		return
	game.view.zoom = lerpf(game.view.zoom, to, 1.0 - exp(-dt * 4.0))


## `show` is something to begin at. Otherwise it is laid out from the start, whatever was looked at last time.
func open(what_for := "", show := "") -> void:
	mode = what_for
	if mode in ["sewing", "cooking"] and _zoom < 0.0:
		_zoom = game.view.zoom
	var cloth: Cloth = game.hud.cloth
	cloth.slide = 0.0
	cloth.glide = 0.0
	fill()
	var at := cloth.things.find_custom(func(t: Dictionary) -> bool: return t.id == show)
	if at > 1:
		cloth.slide = clampf((at - 1) * Cloth.each(), 0.0, cloth.widest())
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
	cloth.piles = []
	cloth.pages = []
	for m: String in ["driftwood", "stone", "fibre"]:
		cloth.piles.append([pictures.get(m), int(bag.materials.get(m, 0))])
	if mode != "":
		match mode:
			"sewing": game.dressing.fill(cloth)
			"cooking": game.cooking.fill(cloth)
			"table": game.uses.fill(cloth)
			"pot": game.together.fill(cloth)
		cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())
		return
	for id: String in game.sim.state.kitchen.dishes:
		add_dish(id)
	for id: String in bag.seeds:
		if int(bag.seeds[id]) > 0:
			_add("seed", id, pictures.get("seed:" + id), "seed" if int(bag.seeds[id]) == 1 else "%d seeds" % int(bag.seeds[id]), content.name_of(id))
	for id: String in bag.gifts:
		add_gift(id)
	var stored := {}
	for item: Dictionary in bag.stored_items:
		stored[item.id] = stored.get(item.id, 0) + 1
	for id: String in stored:
		if content.objects.has(id):
			_add("stored", id, pictures.get(id), "to place" if stored[id] == 1 else "%d to place" % stored[id], content.name_of(id))
	if game.together.away.on():  # Nothing is made at somebody else's home, and the books are on the shelf at one's own.
		_page("friends", "Friends")
		cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())
		return
	_add_made(true)
	for id: String in bag.keepsakes:
		add_keepsake(id)
	_add_made(false)
	for id: String in content.objects:
		if Sites.can_begin(game.sim, id):
			_add("made", id, pictures.get(Sites.of(id)), "to begin", content.name_of(id))
	if Friends.on() or Visits.on():
		_page("friends", "Friends")
	if game.sim.seen("made") or game.sim.seen("met_crab"):
		_page("book", "Crab book")
	if game.sim.seen("made"):
		_page("postcard", "Postcard")
	if int(game.sim.state.crab.gifts) > 0 and not Hopes.offers(game.sim).is_empty():
		_page("hopes", "In mind")
	if not Tides.met(game.sim).is_empty():
		_page("tides", "The tide")
	_page("settings", "Settings")
	cloth.slide = clampf(cloth.slide, 0.0, cloth.widest())


## What can be made now, or what is only a little short of it.
func _add_made(ready: bool) -> void:
	var content: Content = game.content
	for id: String in content.objects:
		if content.objects[id].get("found", false) or not Patterns.knows(game.sim, id):  # Come upon, or not learnt yet.
			continue
		var short := _short_of(id)
		if short.is_empty() != ready or not ready and Sites.can_begin(game.sim, Sites.MARK + id):  # Large things can be begun with nothing.
			continue
		var missing := 0
		for m: String in short:
			missing += int(short[m])
		if missing > 2:
			continue
		_add("made", id, game.hud.thumbs.get(id), list(content.objects[id].cost), content.name_of(id))
		if not ready:
			game.hud.cloth.things[-1].short = list(short) + " more"


## Books and Settings always show along the top, however much the satchel holds.
func _page(id: String, called: String) -> void:
	game.hud.cloth.pages.append({"kind": id, "id": id, "picture": game.hud.thumbs.get(id), "name": called})


func add_dish(id: String) -> void:
	var left := Kitchen.bowls(game.sim, id)
	_add("dish", id, game.cooking.picture(id), "one bowl" if left == 1 else "%d bowls" % left, Kitchen.about(id).name)


func add_gift(id: String) -> void:
	var count := int(game.sim.state.bag.gifts[id])
	var gift: String = game.content.plants.get(id, {}).get("gift", "something")
	_add("gift", id, game.hud.thumbs.get("gift:" + id), "picked" if count == 1 else "%d picked" % count, gift.left(1).to_upper() + gift.substr(1))


func add_keepsake(id: String) -> void:
	_add("keepsake", id, game.hud.thumbs.get(id), "kept", {"s_teapot": "Teapot", "s_steps": "Worn tile", "s_hook": "Lamp glass", "k_glass_float": "Glass float", "k_ice_bell": "Ship's bell",
		"k_blue_feather": "Blue feather", "k_old_mitten": "Old mitten",
		"s_old_shell": "Old flowerpot", "s_marks": "Sharp stone", "s_sock": "Needle", "s_doorway": "Door knob", "k_spoon": "Teaspoon", "k_key": "Small key", "k_button": "Blue button", "k_sea_glass": "Sea glass", "k_kite_bow": "Kite bow"}.get(id, "Keepsake"))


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


static func list(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for m: String in cost:
		parts.append("%d %s" % [int(cost[m]), {"driftwood": "wood"}.get(m, m)])
	return ", ".join(parts)


func _touch(event: InputEvent) -> void:
	var cloth: Cloth = game.hud.cloth
	if event is InputEventScreenTouch and event.pressed:
		_touching = true
		_from = event.position
		_page_on = cloth.page_at(event.position)
		_moved = absf(cloth.glide) > 120.0 and _page_on < 0  # A touch that stops a sliding cloth only stops it.
		cloth.glide = 0.0
		_flick = 0.0
		_pull = cloth.at_point(event.position)
		cloth.held = _pull
		cloth.page_held = _page_on
		if _pull >= 0 or _page_on >= 0:
			game.sound.effect("tap", 1.0, 0.5)
	elif event is InputEventScreenDrag:
		var by: Vector2 = event.position - _from
		if by.length() > 8.0:
			_moved = true
			cloth.page_held = -1
		if _pull >= 0 and by.y < -PULL and -by.y > absf(by.x) * 0.8:
			var thing: Dictionary = cloth.things[_pull]
			var index := _pull
			_pull = -1
			cloth.held = -1
			_pull_out(thing, index)
		elif _from.y > cloth.position.y:
			cloth.slide = clampf(cloth.slide - event.relative.x, 0.0, cloth.widest())
			_flick = event.velocity.x
	elif event is InputEventScreenTouch:
		if _moved and _pull >= 0 and cloth.open:
			cloth.glide = clampf(_flick, -3000.0, 3000.0)
		cloth.held = -1
		cloth.page_held = -1
		if not _moved and cloth.out > 0.6:
			if _page_on >= 0:
				_tell(cloth.pages[_page_on])
			elif _from.y < cloth.position.y:
				if mode == "cooking" and not game.cooking.pot.is_empty():  # The pot is up there.
					game.cooking.start()
				else:
					cloth.open = false
					game.hud.hush()
			elif _pull >= 0:
				_choose(cloth.things[_pull], _pull)
		_touching = false
		_pull = -1
		_page_on = -1


## A touch on something. On a cloth laid out for a job, that does it. In the satchel, it says what the thing is.
func _choose(thing: Dictionary, index: int) -> void:
	if mode == "":
		_tell(thing)
		return
	if thing.get("short", "") != "":
		_refuse(thing, index)
		return
	match mode:
		"sewing": game.dressing.act(thing)
		"cooking": game.cooking.act(thing)
		"table": game.uses.act(thing)
		"pot": game.together.act(thing)


func _refuse(thing: Dictionary, index: int) -> void:
	game.hud.cloth.refuse(index)
	game.sound.effect("tap", 0.7, 0.7)
	game.hud.say("That needs %s." % thing.short, 3.0)


func _pull_out(thing: Dictionary, index: int) -> void:
	if thing.get("short", "") != "":
		_refuse(thing, index)
		return
	if mode != "" and thing.kind != "dye":
		_choose(thing, index)
		return
	if game.together.away.on():
		_touching = false
		game.together.leave_gift(thing, index)
		return
	if game.mode == game.Mode.SHORE:
		game.hud.cloth.refuse(index)
		game.hud.say(game.words.hints.only_home % game.crab_name(), 3.0)
		return
	if game.travel.seated and thing.kind not in ["gift", "dish"]:
		game.travel.leave()
	if game.hands.take_out(thing.kind, thing.id):
		_touching = false
		game.hud.cloth.open = false


func _tell(thing: Dictionary) -> void:
	if game.together.away.on() and thing.kind in ["gift", "seed", "stored"]:
		game.hud.say(Friends.say("satchel"), 4.0)
		return
	match thing.kind:
		"settings":
			_touching = false
			game.open_settings()
		"book":
			_touching = false
			game.crabs.open_book()
		"tides":
			_touching = false
			game.tides.open_page()
		"hopes":
			_touching = false
			game.hopes.open_page()
		"friends":
			_touching = false
			game.together.open_page()
		"postcard":
			_touching = false
			game.postcards.open()
		"keepsake":
			game.hud.say(game.words.keepsakes.get(thing.id, "Something you don't recognise."), 6.0)
		"dish":
			_touching = false
			game.cooking.eat(thing.id)
		"gift":
			game.hud.say(game.words.hints.give % game.crab_name(), 4.0)
		"seed":
			game.hud.say("%s Pull it up to plant it." % game.words.plants.get(thing.id, ""), 5.0)
		_:
			if thing.get("short", "") != "":
				game.hud.say("That needs %s." % thing.short, 3.0)
			elif Sites.is_site(thing.id):
				game.hud.say(game.words.sites.begin.format({"wants": list(game.content.objects[Sites.of(thing.id)].cost)}), 6.0)
			else:
				game.hud.say("%s Pull it up to take it out." % game.words.objects.get(thing.id, ""), 5.0)
