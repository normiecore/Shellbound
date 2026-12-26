class_name Noticing
extends Node
## What the person looks at: whoever is talking, then what the guide or an animal is asking for, then a crab, an animal,
## somebody or something to take or touch close by, and the player when they are touched. Following their eyes is the first
## hint there is, so they never look at a hidden spot: that would give it away.

const NEAR := 3.2
const NEAR_THINGS := 4.0
const NEAR_STRANGERS := 7.0  ## An animal nobody has met yet is worth a look from further off.
const EYES_FROM := 14.0  ## The big crab's eyes are seen from the whole garden.
const GREET := ["wave", "laugh", "stretch", "clap"]

const AT_WORK := ["water", "pick", "dig", "pat", "hammer", "tie", "stir", "splash", "hug"]
var game: Node
var _at: Node3D  ## Followed while it moves.
var _spot := Vector3.INF  ## Looked at when it is a place and not a thing of its own.
var _last: Variant  ## What they looked at last, so that something else gets a turn.
var _up := 0.0  ## How far above its feet its face is.
var _left := 0.0
var _next := 2.0
var _greeted := 0
var _doing := ""
var _hush := 0.0  ## Seconds until they greet again.


func _init(main: Node) -> void:
	game = main


func step(dt: float) -> void:
	_hush = maxf(0.0, _hush - dt)
	_left -= dt
	if game.person.action != _doing:
		_doing = game.person.action
		game.person.low_roof = game.shore == null and _doing != "" and game.home.roof_over(game.person.position, game.sim)
	if _doing in AT_WORK:  # Their eyes are on it, and a brim that swung about would go through the leaves.
		_left = 0.0
		return
	var nipper: Node3D = game.nipper.body
	if game.nipper.is_talking() and nipper.is_visible_in_tree():
		_look(nipper, 0.35, 0.3)
	elif _left <= 0.0:
		_at = null
		_spot = Vector3.INF
		_next -= dt
		if _next <= 0.0:
			_next = randf_range(3.0, 8.0)
			_choose()
	if is_instance_valid(_at) and _left > 0.0 and _at.is_visible_in_tree():
		game.person.look_at_point(_at.global_position + Vector3(0, _up, 0), 0.25)
	elif _spot != Vector3.INF and _left > 0.0:
		game.person.look_at_point(_spot, 0.25)


func _look(at: Node3D, up: float, seconds: float) -> void:
	_at = at
	_spot = Vector3.INF
	_up = up
	_left = seconds


## What is asked for just now, and otherwise anything alive or of use nearby. Each is [a node or a place, how high].
func _choose() -> void:
	var here: Vector3 = game.person.global_position
	var some := _asked_for()
	some = some.filter(func(s: Array) -> bool: return not _same(s[0], _last))
	if some.is_empty() or randf() < 0.3:  # They have eyes for the rest of the world as well.
		some.append_array(_alive().filter(func(s: Array) -> bool: return _is_near(s[0], here, NEAR)))
		some.append_array(game.wildlife.strangers().map(func(n: Node3D) -> Array: return [n, 0.2]).filter(func(s: Array) -> bool: return _is_near(s[0], here, NEAR_STRANGERS)))
		some.append_array(_things().filter(func(s: Array) -> bool: return _is_near(s[0], here, NEAR_THINGS)))
	if some.size() > 1:
		some = some.filter(func(s: Array) -> bool: return not _same(s[0], _last))
	if some.is_empty():
		_last = null
		return
	var one: Array = some.pick_random()
	_last = one[0]
	if one[0] is Vector3:
		_look(null, 0.0, randf_range(1.6, 3.2))
		_spot = one[0]
	else:
		_look(one[0], one[1], randf_range(1.6, 3.2))


## Whether these are one and the same. One of them may be gone by now, and the crab's eyes are never quite still.
static func _same(a: Variant, b: Variant) -> bool:
	if a is Vector3 and b is Vector3:
		return a.distance_to(b) < 1.5
	return typeof(a) == typeof(b) and a == b


static func _is_near(what: Variant, here: Vector3, reach: float) -> bool:
	if what is Vector3:
		return what != Vector3.INF and what.distance_to(here) < reach
	if not is_instance_valid(what) or not what.is_visible_in_tree():
		return false
	var away: float = what.global_position.distance_to(here)
	return away < reach and away > 0.5


func _alive() -> Array:
	var some := []
	var crabs: SmallCrabs = game.crabs.ashore if game.shore else game.crabs.at_home
	for p: SmallCrabs.Pal in crabs.pals if crabs else ([] as Array[SmallCrabs.Pal]):  # None while a home is being built.
		some.append([p.node, 0.2])
	for a: Node3D in (game.shore.animals if game.shore else game.home.animals).values():
		some.append([a, 0.2])
	if game.shore:
		for p: Node3D in game.shore.people.values():
			some.append([p, 1.2])
	else:
		for n: Node3D in game.kin.seen():
			some.append([n, 0.3])
	if game.shore == null and game.home.bartle:
		some.append([game.home.bartle, 1.2])
	some.append([game.nipper.body, 0.3])
	return some


## What lies about to be taken, the nearest two of it, and what can be begun with a touch.
func _things() -> Array:
	if game.shore == null:
		return []
	var some := _lying([])
	for p: Pastime in game.pastimes.all:
		some.append([p.to_see(), 0.0])
	return some


## Loose things on this part of the beach, nearest first. With `kinds`, only those.
func _lying(kinds: Array) -> Array:
	var here: Vector3 = game.person.global_position
	var all: Array = game.ashore.part().pickup_nodes + game.ashore.part().patches.values().map(func(p: Dictionary) -> Node3D: return p.gift)
	var nodes: Array = all.filter(func(n: Node3D) -> bool:
		return not Carry.is_refused(game.sim, n.get_meta("kind", "")) and (kinds.is_empty() or n.get_meta("kind", "") in kinds) and _is_near(n, here, NEAR_THINGS))
	nodes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	return nodes.slice(0, 2).map(func(n: Node3D) -> Array: return [n, 0.1])


## What the guide or an animal is waiting for, if it can be seen from here.
func _asked_for() -> Array:
	if game.shore:
		var wanted: Array = game.ashore.wanted()
		return _lying(wanted) if not wanted.is_empty() else []
	var idea: Dictionary = game.nipper.idea
	if idea.get("id", "") in CrabMoods.EYES and game.mode == game.Mode.HOME:
		var eyes: Vector3 = game.crab.eyes_position()
		return [[eyes, 0.0]] if _is_near(eyes, game.person.global_position, EYES_FROM) else []
	var thing: Node3D = game.home.things.get(int(idea.get("uid", -1)))
	return [[thing, 0.3]] if _is_near(thing, game.person.global_position, NEAR_THINGS) else []


## A touch on the person: they look up at the player, and at times they greet them.
func greet() -> void:
	_left = 0.0
	_next = 4.0
	game.person.look_at_point(game.view.global_position, 2.4)
	game.person.be_glad(1.2)
	if _hush <= 0.0:
		_hush = 5.0
		game.person.play(GREET[_greeted % GREET.size()])
		_greeted += 1
