class_name Noticing
extends Node
## What the person looks at: whoever is talking, then a crab, an animal or somebody close by, now and then the big crab's
## eyes, and the player when they are touched.

const NEAR := 3.2
const GREET := ["wave", "laugh", "stretch", "clap"]

const AT_WORK := ["water", "pick", "dig", "pat", "hammer", "tie", "stir", "splash", "hug"]
var game: Node
var _at: Node3D  ## Followed while it moves.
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
		_next -= dt
		if _next <= 0.0:
			_next = randf_range(3.0, 8.0)
			_choose()
	if is_instance_valid(_at) and _left > 0.0 and _at.is_visible_in_tree():
		game.person.look_at_point(_at.global_position + Vector3(0, _up, 0), 0.25)


func _look(at: Node3D, up: float, seconds: float) -> void:
	_at = at
	_up = up
	_left = seconds


## One of the living things nearby.
func _choose() -> void:
	var some := []
	var crabs: SmallCrabs = game.crabs.ashore if game.shore else game.crabs.at_home
	for p: SmallCrabs.Pal in crabs.pals if crabs else ([] as Array[SmallCrabs.Pal]):  # None while a home is being built.
		some.append([p.node, 0.2])
	for a: Node3D in (game.shore.animals if game.shore else game.home.animals).values():
		some.append([a, 0.2])
	if game.shore:
		for p: Node3D in game.shore.people.values():
			some.append([p, 1.2])
	elif game.home.bartle:
		some.append([game.home.bartle, 1.2])
	some.append([game.nipper.body, 0.3])
	var here: Vector3 = game.person.global_position
	some = some.filter(func(s: Array) -> bool: return is_instance_valid(s[0]) and s[0].is_visible_in_tree() and s[0].global_position.distance_to(here) < NEAR and s[0].global_position.distance_to(here) > 0.5)
	if not some.is_empty():
		var one: Array = some.pick_random()
		_look(one[0], one[1], randf_range(1.6, 3.2))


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
