extends HomeSet
## Lights: a touch lights them or puts them out. A jar of the sea is shaken instead, and forgets again.

const GLOWS := 30.0  ## Seconds the sea in a jar stays lit.
const TURNS := 0.55  ## How fast a lighthouse's beam goes round, in radians a second.
const NEAR := 2.4  ## Metres from a fire at which it is warm, as at the fire ring.

var _sparks := {}  ## uid of a jar: seconds left.
var _beams: Array[int] = []  ## Lighthouses that are lit.
var _round := 0.0
var _look_in := 0.0


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"spark_jar":
			_shake(thing)
		"fire_bowl":
			go_to(thing, _light_fire.bind(thing))
		"candle_jars", "shell_lamp", "stone_lantern", "harbour_lamp", "lighthouse":
			game.sound.effect("lamp_on" if game.sim.switch(thing) else "lamp_off", 1.0, 0.9)
			game.buzz(0.15)
			game.home.refresh()
			used(thing)
			_look_in = 0.0
		_:
			return false
	return true


func _dark() -> bool:
	return game.look.night > 0.35 or game.light_now() == "night"


# --- The fire bowl ----------------------------------------------------------------------------------------------------


func _light_fire(bowl: Dictionary) -> void:
	var on: bool = game.sim.switch(bowl)
	game.home.refresh()
	game.sound.effect("match" if on else "water", 1.0 if on else 0.8, 0.7)
	game.buzz(0.2)
	if on:
		game.sound.effect("grow", 0.7, 0.6)
		if not game.sim.seen("told:bowl"):
			game.sim.mark_seen("told:bowl")
			say("bowl", 4.5)


# --- The jar ----------------------------------------------------------------------------------------------------------


func _shake(jar: Dictionary) -> void:
	var uid := int(jar.uid)
	game.sound.effect("water", 1.6, 0.7)
	var node := node_of(jar)
	var t := node.create_tween()  # Not in place of its other movements, or it would stay squashed, and leaning once touched again.
	t.tween_method(func(k: float) -> void: node.rotation.z = 0.24 * sin(k * TAU * 3.0) * (1.0 - k), 0.0, 1.0, 0.6)
	_sparks[uid] = GLOWS
	_glow(uid)
	if _dark():
		used(jar)
	var key := "glow" if _dark() else "by_day"
	if not game.sim.seen("told:" + key):
		game.sim.mark_seen("told:" + key)
		say(key, 4.5)


## How brightly the sea in it is lit now, 0 to GLINTS.
func glint(uid: int) -> int:
	return ceili(clampf(_sparks.get(uid, 0.0) / (GLOWS * 0.8), 0.0, 1.0) * 5.0)


func _glow(uid: int) -> void:
	var water: Node3D = game.home.part_of(uid, "water")
	if water == null:
		return
	var level := glint(uid)
	(water.get_child(0) as MeshInstance3D).mesh = ObjectModels.get_mesh("spark_jar__water" + (str(level) if level else ""))
	water.rotation.y = 2.2 * pow(_sparks.get(uid, 0.0) / GLOWS, 2.0) * 3.0  # The water goes on turning, slower and slower.


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	for uid: int in _sparks.keys():
		_sparks[uid] = _sparks[uid] - dt
		if _sparks[uid] <= 0.0 or not game.home.things.has(uid):
			_sparks.erase(uid)
		if game.home.things.has(uid):
			_glow(uid)
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 1.0
		_look_about()
	if _beams.is_empty():
		return
	_round = fposmod(_round + dt * TURNS, TAU)
	var dark := _dark()
	for uid: int in _beams:
		var beam: Node3D = game.home.part_of(uid, "beam")
		if beam:
			beam.visible = dark
			beam.rotation.y = _round


## Once a second: which lighthouses are lit, and whether the player is near a fire.
func _look_about() -> void:
	_beams.clear()
	for item: Dictionary in game.sim.state.home.items:
		if item.id == "lighthouse" and game.sim.is_on(item):
			_beams.append(int(item.uid))
		elif item.id == "fire_bowl" and game.sim.is_on(item) and game.shore == null and not game.travel.seated and game.home.things.has(int(item.uid)) \
				and node_of(item).position.distance_to(game.person.position) < NEAR:
			Kitchen.warm_up(game.sim, game.clock.now(), Purpose.warmth(game.sim, game.walker.tile))
