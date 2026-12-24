extends Pastime
## The request stop at the Sounding Caves: a post by the water with a flag on it. A touch puts the flag up, and the ice
## comes in there by the next time the player is back. Another touch takes it down. The rules are in core/berg.gd.

const PLACE := Berg.STOP
const AT := Vector2i(2, 13)
const STAND := [Vector2i(3, 13), Vector2i(2, 12), Vector2i(1, 13)]
const DOWN := -2.0  ## How far the flag hangs, in radians.
const UP := 1.12
const MIDDLE := Vector3(0, 1.0, 0)

var _shore: Shore
var _post := Node3D.new()
var _flag := Node3D.new()
var _up := 0.0  ## 0 is down, 1 is up.
var _speed := 0.0


func build() -> void:
	_shore = game.ashore.shores.get(PLACE)
	if _shore == null:
		return
	_shore.add_child(_post)
	_post.position = _shore.at(AT)
	_post.rotation.y = 0.25
	var m := MeshKit.new(231)
	IceModels.stop_post(m)
	game.look.put(m, _post)
	_flag.position = Vector3(0.05, UP, 0.05)
	_post.add_child(_flag)
	var f := MeshKit.new(232)
	IceModels.stop_flag(f)
	var cloth: MeshInstance3D = game.look.put(f, _flag)
	cloth.set_meta("no_shadow", true)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shore.set_far(true)
	_flag.rotation.z = DOWN


func begin() -> void:
	_up = float(Berg.calls(game.sim))
	_speed = 0.0
	_flag.rotation.z = DOWN * (1.0 - _up)


## It swings up with a little too much goodwill, and settles.
func step(dt: float) -> void:
	if _shore == null:
		return
	var want := float(Berg.calls(game.sim))
	if game.view.still or game.shore != _shore:
		_up = want
		_speed = 0.0
	else:
		for i in 2:
			_speed += ((want - _up) * 90.0 - _speed * 9.0) * dt * 0.5
			_up = clampf(_up + _speed * dt * 0.5, -0.12, 1.15)
	_flag.rotation.z = DOWN * (1.0 - _up) + (0.0 if game.view.still else 0.035 * sin(game.time() * 2.3))


func gap_ashore(at: Vector2) -> float:
	if _shore == null or game.shore != _shore or game.sim.walked_in != "":
		return INF
	return minf(game.screen_gap(_post.global_transform * MIDDLE, at), game.screen_gap(_post.global_transform * Vector3(0, 0.45, 0), at))


func to_see() -> Vector3:
	return _post.global_transform * MIDDLE if _shore else Vector3.INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	game.sound.play("step")
	var way: Array[Vector2i] = []
	way.assign(STAND.filter(_shore.can_walk))
	game.walker.go(way, false, func() -> void:
		if may_begin(_shore):
			_touch())
	return true


func _touch() -> void:
	var sim: Sim = game.sim
	var words: Dictionary = game.words.ice
	var to: Vector3 = _post.position - game.person.position
	game.person.rotation.y = atan2(to.x, to.z)
	if Berg.is_at(sim, PLACE):
		game.hud.say(words.stop_here, 4.0)
		return
	var first: bool = not sim.seen("flag")
	Berg.ask(sim, not Berg.calls(sim))
	sim.mark_seen("flag")
	game.sound.effect("wood", 1.3 if Berg.calls(sim) else 0.9, 0.7)
	game.hud.say(words.stop_first if first else words.stop_up if Berg.calls(sim) else words.stop_down, 5.0)
