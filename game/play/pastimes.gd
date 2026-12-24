class_name Pastimes
extends Node
## Keeps the small quiet things to do in play/pastimes/ together: passes touches on to them, holds the view and the
## words while one is being done, and has the one button that ends it.

const ALL := ["passing", "cup", "sea_room", "mending", "stars", "stones", "string", "shell", "plug", "sand", "knitting", "hearth", "chamber", "frogs", "bath", "lamps", "boathouse", "bucket", "perch", "vanes", "house", "doors", "prints", "hut", "lookout", "washing", "cupboard", "jetty", "drift", "flag", "ice_seat", "ways", "stage", "song", "warm", "nurse"]  ## In the order they are asked about a touch: a bubble floats in front of everything.
const LEAVE := 54.0  ## Size of the button.
const CREAM := Color("fff4dc")
const NONE := -99

var game: Node
var all: Array[Pastime] = []
var now: Pastime
var _button := Control.new()
var _shown := {}  ## The view being shown, to notice when it changes.
var _asked := -1
var _before := {}
var _press := 0.0
var _finger := NONE  ## The one that is listened to.
var _last := Vector2.ZERO  ## And where it was last.
var _on_button := false
var _on_cog := false


func _init(main: Node) -> void:
	game = main
	for each: String in ALL:
		var path := "res://play/pastimes/%s.gd" % each
		if ResourceLoader.exists(path):
			var one: Pastime = (load(path) as GDScript).new(main)
			one.id = each
			all.append(one)
			add_child(one)


func build() -> void:
	_button.size = Vector2.ONE * LEAVE
	_button.pivot_offset = _button.size * 0.5
	_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button.modulate.a = 0.0
	_button.draw.connect(_draw_button)
	game.hud.add_over(_button)
	for each in all:
		await Cover.breath()
		each.build()


func begin() -> void:
	for each in all:
		each.begin()


func named(id: String) -> Pastime:
	for each in all:
		if each.id == id:
			return each
	return null


func is_on() -> bool:
	return now != null


func step(dt: float) -> void:
	for each in all:
		each.step(dt)
	_press = move_toward(_press, 0.0, dt * 3.5)
	# It stays faintly there, so nobody has to look for the way out.
	var want := 0.0 if now == null or game.hud.is_open() else (1.0 if game.travel.untouched < 8.0 else 0.35)
	_button.modulate.a = move_toward(_button.modulate.a, want, dt * 2.5)
	_button.visible = _button.modulate.a > 0.0
	if _button.visible:
		_button.position = game.hud.satchel.position + (game.hud.satchel.size - _button.size) * 0.5
		_button.scale = Vector2.ONE * (1.0 - 0.14 * sin(_press * PI))
		_button.queue_redraw()


# --- Beginning and ending -------------------------------------------------------------------------------------------


func start(which: Pastime) -> void:
	if now == which:
		return
	if now:
		leave()
	game.quiet.wake(false)
	game.hands.unpress()  # A finger that is still down holds nothing in the garden any more.
	game.crabs.unpress()
	game.hud.close()
	game.hud.note.open = false
	game.hud.hush()
	_before = {"turn": game.view.turn, "tilt": game.view.tilt, "zoom": game.view.zoom, "shot": game.view.shot}
	now = which
	now.on = true
	_finger = NONE
	_shown = {}
	game.set_mode(game.Mode.PASTIME)
	now.began()


func leave() -> void:
	if now == null:
		return
	var was := now
	now = null
	was.on = false
	was.ended()
	game.hud.hush()
	game.set_mode(game.Mode.SHORE if game.shore else game.Mode.HOME)
	if not game.shore:  # The garden as they had it.
		game.view.turn = _before.get("turn", 0.0)
		game.view.tilt = _before.get("tilt", 0.0)
		game.view.zoom = _before.get("zoom", 1.0)
	game.view.pace = 1.3
	game.sim.dirty = true


## The view for whatever is being done.
func aim(dt: float) -> void:
	var from := now.look_from
	if from.is_empty():
		return
	var at: Vector3 = from.at.call() if from.at is Callable else from.at
	if from != _shown:
		if from.get("cut", false) and not _shown.is_empty():
			game.view.blink()
		_shown = from.duplicate()
		game.view.frame(from)
	game.view.follow(dt, game.shore.rotation.y if game.shore else game.crab.yaw(), at)


# --- Touches ----------------------------------------------------------------------------------------------------------


func takes(event: InputEvent) -> bool:
	if now == null or game.hud.is_open():
		return false
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	var ends: bool = event is InputEventScreenTouch and not event.pressed
	if _finger == NONE and event is InputEventScreenTouch and event.pressed:
		_finger = event.index
		_on_button = _has_button(event.position)
		_on_cog = game.hud.cog_has(event.position)
	elif event.index != _finger:  # One thumb is all it takes, and all it listens to.
		return true
	_last = event.position
	if ends:
		_finger = NONE
	if _on_cog:  # Settings can always be reached.
		_on_cog = not ends
		return false
	if _on_button:
		_on_button = not ends
		if ends and _has_button(event.position):
			_press = 1.0
			game.sound.play("tap")
			now.back()
		return true
	now.touched(event)
	return true


## The phone has taken the finger away. Whatever it held is put down where it was, and a button is not pressed.
func lose_finger() -> void:
	var held := _finger != NONE and now != null and not _on_button and not _on_cog
	_finger = NONE
	_on_button = false
	_on_cog = false
	if held:
		var up := InputEventScreenTouch.new()
		up.position = _last
		up.canceled = true
		now.touched(up)


func _has_button(at: Vector2) -> bool:
	return _button.visible and Rect2(_button.position, _button.size).grow(12).has_point(at)


func use(thing: Dictionary) -> bool:
	if game.rooms.on():  # The tray, the basket and the bucket want the garden round them.
		if thing.get("id") in ["mending_tray", "knitting_basket", "ferry_bucket"]:
			game.hud.say(game.words.quiet.indoors)
			return true
		return false
	return all.any(func(p: Pastime) -> bool: return p.use(thing))


func tap_home(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if game.together.party:  # With friends about, a touch on the ground is for walking there with them.
		return false
	return all.any(func(p: Pastime) -> bool: return p.tap_home(at, origin, ray))


func gap_ashore(at: Vector2) -> float:
	return INF if game.together.party else all.reduce(func(least: float, p: Pastime) -> float: return minf(least, p.gap_ashore(at)), INF)


## The nearest to the finger goes first. Two of them can stand close together.
func tap_ashore(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	if game.together.party:
		return false
	var order := range(all.size()).map(func(i: int) -> Array: return [all[i].gap_ashore(at), i])
	order.sort()
	if not game.is_sure() and order[0][0] <= game.REACH:
		return true
	return order.any(func(o: Array) -> bool: return all[o[1]].tap_ashore(at, origin, ray))


func tap_resting(at: Vector2, origin: Vector3, ray: Vector3) -> bool:
	return all.any(func(p: Pastime) -> bool: return p.tap_resting(at, origin, ray))


# --- Nipper -----------------------------------------------------------------------------------------------------------


## What he says when nothing needs doing and he is asked: another quiet thing each time, or the line he always had.
func suggest(usual: String) -> String:
	var ideas := all.map(func(p: Pastime) -> Dictionary: return p.idea()).filter(func(i: Dictionary) -> bool: return not i.is_empty())
	_asked += 1
	if ideas.is_empty() or _asked % (ideas.size() + 1) == 0:
		return usual
	var one: Dictionary = ideas[_asked % (ideas.size() + 1) - 1]
	if one.has("at"):
		game.turn_towards(one.at)
	return one.say


## Sets one new thing down beside someone who has been sitting a while. Returns what he says about it once they are back.
func bring() -> String:
	var sim: Sim = game.sim
	var given: Array = Calm.of(sim).brought
	for each in all:
		var what := each.brings()
		if what == "" or what in given or not sim.content.objects.has(what):
			continue
		var tile: Vector2i = game.quiet.beside_player(what)
		if tile.x < -90:
			return ""
		given.append(what)
		sim.state.bag.stored_items.append({"id": what, "from_place": sim.state.crab.place, "skin": null, "memory": "brought"})
		var item := sim.place_stored(what, tile, 0, game.clock.now())
		item.memory = "brought"
		game.home.refresh()
		game.home.pop(int(item.uid), 0.12)
		return each.idea().get("say", "")
	return ""


# --- The button -------------------------------------------------------------------------------------------------------


## A small footprint path home: a disc like the one for settings, with an arrow that turns back.
func _draw_button() -> void:
	var c := Vector2.ONE * LEAVE * 0.5
	var r := LEAVE * 0.5
	_button.draw_circle(c + Vector2(0, 2), r + 1.0, Color(0.02, 0.06, 0.10, 0.28), true, -1.0, true)
	_button.draw_circle(c, r, CREAM, true, -1.0, true)
	_button.draw_circle(c, r - 2.5, Cloth.DYE, true, -1.0, true)
	var line := PackedVector2Array()
	for i in 17:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 16.0)
		line.append(c + Vector2(3.0 + cos(a) * 9.0, -1.0 + sin(a) * 7.5))
	line.insert(0, c + Vector2(-8.0, -8.5))
	line.append(c + Vector2(-6.0, 6.5))
	_button.draw_polyline(line, CREAM, 3.4, true)
	_button.draw_colored_polygon(PackedVector2Array([c + Vector2(-15.0, -8.5), c + Vector2(-6.5, -15.0), c + Vector2(-6.5, -2.0)]), CREAM)
