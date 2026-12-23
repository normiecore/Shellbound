class_name NipperLife
extends RefCounted
## Nipper as somebody: which way he turns, what he looks at while he talks, and what he gets up to when nothing is asked of
## him. play/nipper.gd decides where he goes and what he says, and look/models/nipper_model.gd how it looks.
## He does one thing at a time with a long quiet in between, and drops it at once when he is wanted.

const QUIET := [24.0, 52.0]  ## Seconds between one habit and the next.
const TURN_AT := 0.42  ## He lets his eyes do it until he would have to turn more than this,
const TURN := 5.0  ## and then steps round this fast.
const COPIED := {"wave": "wave", "cheer": "cheer", "dance": "cheer", "clap": "cheer", "bow": "tap", "twirl": "hop", "laugh": "giggle"}

var nipper: Nipper
var game: Node
var body: NipperModel
var habit := ""
var _rng := RandomNumberGenerator.new()  ## His own, so that what he does by himself changes nothing else.
var _left := 0.0  ## Seconds of this habit still to go.
var _next := 20.0  ## Seconds of quiet still to go.
var _last := ""
var _stage := 0
var _face := Vector3.INF  ## In the world: what a habit has him turn to.
var _turning := false
var _meant := Vector3.INF  ## What he is about to talk about.
var _show_for := 0.0
var _mood_for := 0.0
var _called_asleep := false  ## Put to sleep by somebody else, who will wake him.
var _hat_mesh: Mesh
var _hat_top := Vector3.ZERO
var _hat_joint := 0


func _init(whose: Nipper) -> void:
	nipper = whose
	game = whose.game
	body = whose.body
	_rng.seed = 11
	_next = between(QUIET[0], QUIET[1])


func chance(of: float) -> bool:
	return _rng.randf() < of


func between(least: float, most: float) -> float:
	return _rng.randf_range(least, most)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	body.still = game.less_motion()
	_show_for -= dt
	_mood_for -= dt
	if _mood_for <= 0.0 and habit == "":
		body.mood = ""
	var riding: bool = body.get_parent() == game.person
	body.ground.visible = not riding and not game.travel.seated and nipper._hop >= 1.0
	if habit == "":
		body.pose = "ride" if riding else "sit" if game.travel.seated and nipper._talking <= 0.0 else ""
	if riding:
		body.rotation = Vector3.ZERO
	elif nipper._path.is_empty() or nipper._rest > 0.0:
		_turn(dt)
	_look()
	if riding or not game.view.is_position_behind(body.global_position):
		body.step(dt)


## Sideways, being a crab, with whichever side is nearer.
func go_sideways(way: Vector3, dt: float) -> void:
	var to := atan2(way.x, way.z) + PI * 0.5
	if absf(wrapf(to - body.rotation.y, -PI, PI)) > PI * 0.5:
		to += PI
	body.rotation.y = rotate_toward(body.rotation.y, to, dt * 9.0)
	_turning = false


## He faces whoever is watching while he talks, and otherwise half turns to the player.
func _turn(dt: float) -> void:
	var out: Vector3 = game.view.global_position - body.global_position
	var d := Vector3(out.x, 0, out.z).normalized()
	if game.travel.seated:
		if nipper._talking <= 0.0:
			d = body.get_parent().global_basis.z
	elif _show_for > 0.0 and _meant != Vector3.INF:  # First what he means, over his shoulder to you.
		var there := _meant - body.global_position
		d = d * 0.75 + Vector3(there.x, 0, there.z).normalized()
	elif _face != Vector3.INF:
		d = _face - body.global_position
	elif nipper._talking <= 0.0 and game.mode != game.Mode.WAKING:
		var by: Vector3 = game.person.global_position - body.global_position
		d += Vector3(by.x, 0, by.z).normalized() * 0.75
	if Vector2(d.x, d.z).length() < 0.2 or body.asleep:
		return
	var off := wrapf(atan2(d.x, d.z) - body.global_rotation.y, -PI, PI)
	if absf(off) > TURN_AT:
		_turning = true
	if _turning:
		body.rotation.y += clampf(off, -TURN * dt, TURN * dt)
		_turning = absf(off) > 0.04


## Where his eyes go. What he talks about first, then you.
func _look() -> void:
	if _show_for > 0.0 and _meant != Vector3.INF:
		body.look_at_point(_meant, 0.2)
	elif nipper._talking > 0.0 or nipper._calling > 0.0:
		body.look_at_point(game.view.global_position, 0.2)


# --- For play/nipper.gd -------------------------------------------------------------------------------------------


## The next thing he says is about the idea he has. Remembers where that is.
func show_place() -> void:
	_meant = _place_of(nipper.idea)


## He has begun to say something.
func speak(seconds: float) -> void:
	up()
	body.talking = seconds
	if _meant != Vector3.INF and _show_for <= 0.0:
		_show_for = minf(1.7, seconds * 0.6)
		body.point_at(_meant, _show_for)
	else:
		body.wave(1.2)


## Where in the world an idea is, if that is somewhere to look.
func _place_of(idea: Dictionary) -> Vector3:
	if game.travel.seated and idea.get("at", "") not in ["face", "crab"]:
		return Vector3.INF
	match idea.get("at", ""):
		"thing":
			var node: Node3D = game.home.things.get(int(idea.uid))
			return node.global_position + Vector3(0, 0.3, 0) if node and game.shore == null else Vector3.INF
		"crab", "face":
			return game.crab.eyes_position()
		"beach":
			return game.ashore.beach_middle() if not game.is_coming_in() else Vector3.INF
		"doorstep":
			return game.home.to_global(game.stories.step_at())
	if game.shore and nipper._goal_tile() != game.walker.tile:
		return game.shore.global_transform * nipper._middle(nipper._goal_tile()) + Vector3(0, 0.15, 0)
	return Vector3.INF


## Stops whatever he was up to by himself.
func stop() -> void:
	habit = ""
	_face = Vector3.INF
	body.pose = ""
	_next = between(QUIET[0], QUIET[1])


## Wanted: awake and on his feet.
func up() -> void:
	if body.asleep:
		body.asleep = false
		_called_asleep = false
	if habit != "":
		stop()


func sleep(on: bool) -> void:
	if on:
		stop()
	body.asleep = on
	_called_asleep = on


func _feel(how: String, seconds: float) -> void:
	body.mood = how
	_mood_for = seconds


## You are back, or he has just come up: a claw to his hat.
func glad() -> void:
	up()
	body.tap_hat()
	_feel("pleased", 6.0)


## Something has been built.
func admire() -> void:
	up()
	_feel("proud", 5.0)


func startle(from: Vector3) -> void:
	up()
	body.startle()
	body.look_at_point(from, 2.6)
	_feel("unsure", 6.0)


## The top of whatever the player has on their head, in the player's own space, for riding there.
func on_hat() -> Vector3:
	var rig: Rig = game.person.rig
	if rig.mesh != _hat_mesh:
		_hat_mesh = rig.mesh
		_hat_top = Vector3(0, 0, 0)
		for joint: int in [PersonModel.HAT, PersonModel.HEAD, PersonModel.TOP]:
			var points: PackedVector3Array = rig.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for i in rig.triangles([joint]):
				if points[i].y > _hat_top.y:
					_hat_top = points[i]
					_hat_joint = joint
		_hat_top.x = 0.0
	return rig.of(_hat_joint) * _hat_top - Vector3(0, 0.055, 0)
