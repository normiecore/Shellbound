extends Pastime
## Three great shells in the pool of the Sounding Caves. They ring when touched, at any time and in any order. Once the one
## who sings there is known, she sings three notes, the shells light up as she does, and she waits for them to be sung back.
## Another note is only another note, and the shells show it again. There is no hurry: nothing here counts seconds.
## The cave says things late. When it has the song it sings it too, from further in.
## What was answered is kept with her: {"did": "pearl:song"}.

const WHO := "pearl"
const NOTES := [7, 12, 16]  ## In semitones, low to high: in tune with the stones further out, and above them.
const PHRASE := [0, 2, 1]
const BEAT := 0.95  ## Seconds from one note of hers to the next.
const AGAIN := 7.0  ## Seconds of nothing before it is shown again.
const SOON := 2.6  ## The same after a note that was another.
const NEAR := 4.5  ## Metres from which a shell answers without walking up to it.
const DEEP := Vector2(1.1, -5.6)  ## Where the cave's own voice comes from.
const VIEW := {"yaw": -0.10, "pitch": 0.20, "distance": 5.2, "fov": 50.0, "lift": 0.0}
const MIDDLE := Vector3(-2.12, 1.0, -3.2)

var _shore: Shore
var _lit := [0.0, 0.0, 0.0]
var _keeps := [0.0, 0.0, 0.0]  ## What each goes back to: a little light on those that were answered.
var _rings := []
var _round := -1.0  ## The light that goes round the walls, 0 to 1, or -1.
var _got := 0
var _idle := 0.0
var _wait_for := AGAIN
var _shows := false  ## She is singing. Shells can be touched all the same.
var _over := false
var _run := 0
var _look_round := 0.0  ## Seconds until it is seen whether anybody stands in the way.


func begin() -> void:
	_run += 1
	_got = 0
	if _shows:
		_she_sings(false)
	_shows = false
	_over = false
	_round = -1.0
	_rings.clear()
	_lit = [0.0, 0.0, 0.0]
	_keeps = [0.0, 0.0, 0.0]


func is_done() -> bool:
	return _did().has("song")


func _did() -> Dictionary:
	var kept_: Variant = Named.of(game.sim).get(WHO, {}).get("did")
	return kept_ if kept_ is Dictionary else {}


## Whether she is waiting for somebody to sing it back.
func is_asked() -> bool:
	return Named.is_told(game.sim, WHO, "met") and not is_done()


func _here() -> bool:
	return game.shore != null and game.shore.place == "sounding_caves" and game.shore.extras.has("pearl_shells")


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if not _here():
		return
	if _shore != game.shore:
		_shore = game.shore
		begin()
	for i in 3:
		_lit[i] = move_toward(_lit[i], _keeps[i], dt * 0.55)
	_shore.extras.pearl_shells.material_override.set_shader_parameter("lit", Vector3(_lit[0], _lit[1], _lit[2]))
	_step_rings(dt)
	if _round >= 0.0:
		_round += dt / 6.0
		if _round >= 1.0:
			_round = -1.0
	var wall: MeshInstance3D = _shore.extras.wall
	wall.material_override.set_shader_parameter("round_at", maxf(_round, 0.0))
	wall.material_override.set_shader_parameter("round_strong", sin(maxf(_round, 0.0) * PI) if _round >= 0.0 else 0.0)
	if on:
		_look_round -= dt
		if _look_round <= 0.0:
			_look_round = 0.5
			_make_nipper_room()
	if on and not _over and not _shows and not game.hud.is_open():
		_idle += dt
		if _idle > _wait_for:
			_sing()


## He may listen, but not from in front of the shells.
func _make_nipper_room() -> void:
	if game.nipper.body.get_parent() != _shore or not game.nipper._path.is_empty():
		return
	var him: Vector3 = game.nipper.body.position
	if Rect2(-4.0, -3.4, 4.2, 6.0).has_point(Vector2(him.x, him.z)):
		game.nipper.stand_back(MIDDLE + Vector3(-1.2, 0, 0), MIDDLE + Vector3(0, 0, 20.0), game.view.still)


func _step_rings(dt: float) -> void:
	var sent := PackedVector4Array()
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i].t += dt
		if _rings[i].t > 3.2:
			_rings.remove_at(i)
	for r: Dictionary in _rings.slice(-4):
		sent.append(Vector4(r.at.x, r.at.y, r.t * 1.15, r.strong * smoothstep(3.2, 0.8, r.t) * smoothstep(0.0, 0.12, r.t)))
	sent.resize(4)
	_shore.extras.pearl_rings.visible = not _rings.is_empty()
	_shore.extras.pearl_rings.material_override.set_shader_parameter("rings", sent)


func _rings_out(at: Vector2, strong: float) -> void:
	_rings.append({"at": at, "t": 0.0, "strong": strong})


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


# --- Sounding ----------------------------------------------------------------------------------------------------------


func ring(i: int, loud := 0.6) -> void:
	game.sound.effect("note", pow(2.0, NOTES[i] / 12.0), loud)
	_lights_up(i, 1.0)


func _lights_up(i: int, strong: float) -> void:
	_lit[i] = maxf(_lit[i], strong)
	var foot: Vector3 = PearlModels.SHELLS[i][0]
	_rings_out(Vector2(foot.x, foot.z), strong)


## Hers, one after another. The shells light up in turn, so that it can be followed without a sound.
func _sing() -> void:
	_shows = true
	_idle = 0.0
	_got = 0
	_keeps = [0.0, 0.0, 0.0]
	var run := _run
	_she_sings(true)
	for i: int in PHRASE:
		game.sound.effect("pad", pow(2.0, NOTES[i] / 12.0), 0.55)
		_lights_up(i, 0.8)
		await _wait(BEAT)
		if run != _run or not on:
			return
		if not _shows:  # Somebody has begun to answer already.
			return
	_shows = false
	_she_sings(false)
	_idle = 0.0
	_wait_for = AGAIN


## She is held as in a talk, or with somebody so near she would only stand and look at them.
func _she_sings(yes: bool) -> void:
	var s: NeighbourSpots = game.whereabouts.spots.get("sounding_caves")
	if not is_instance_valid(s) or not s.has(WHO) or game.whereabouts.talking_to() == WHO:
		return
	var her: NeighbourSpots.One = s.ones[WHO]
	if yes:
		s.hold(WHO, her.yaw)
		her.act = "sing"
	elif her.held:
		her.act = ""
		s.let_go(WHO)


func _touch(i: int) -> void:
	ring(i)
	game.buzz(0.18)
	if not on or _over:
		return
	_shows = false
	_she_sings(false)
	_idle = 0.0
	if i == PHRASE[_got]:
		_got += 1
		_keeps[i] = 0.35
		_wait_for = AGAIN
	else:
		_got = int(i == PHRASE[0])
		_keeps = [0.0, 0.0, 0.0]
		if _got:
			_keeps[i] = 0.35
		_wait_for = SOON if _got == 0 else AGAIN
	if _got == PHRASE.size():
		_answered()


func _answered() -> void:
	_over = true
	var run := _run
	_keep_it()
	await _wait(1.3)
	if run != _run:
		return
	late_voice()
	_round = 0.0
	await _wait(1.6)
	if run != _run:
		return
	game.sound.play("found")
	await _wait(3.6)
	if run == _run and on:
		leave()


func _keep_it() -> void:
	var now: float = game.clock.now()
	var rules: GDScript = load("res://core/named.gd")
	if rules.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "do"):
		rules.call("do", game.sim, WHO, "song", now)
	else:
		var hers: Dictionary = Named._kept(game.sim, WHO)
		if not hers.get("did") is Dictionary:
			hers.did = {}
		hers.did.song = now
	game.sim.dirty = true
	game.save()


## The cave says it again, late and low, from further in than anybody has been. `notes` are places in NOTES.
func late_voice(notes: Array = PHRASE, strong := 0.8) -> void:
	var run := _run
	for i: int in notes:
		if run != _run or not _here():
			return
		game.sound.effect("pad", pow(2.0, (NOTES[i] - 12) / 12.0), 0.5)
		game.sound.effect("note", pow(2.0, (NOTES[i] - 12) / 12.0), 0.16)
		_rings_out(DEEP + Vector2(0.35 * (i - 1), 0), strong)
		game.buzz(0.10)
		await _wait(1.25)


# --- Touches -----------------------------------------------------------------------------------------------------------


## The shell nearest to a touch, and how far off it was: [gap, which].
func _nearest(at: Vector2) -> Array:
	var best := [INF, -1]
	for i in 3:
		var gap: float = game.screen_gap(game.shore.global_transform * PearlModels.middle(i), at)
		if gap < best[0]:
			best = [gap, i]
	return best


func gap_ashore(at: Vector2) -> float:
	if not _here() or game.person.global_position.distance_to(game.shore.global_transform * MIDDLE) > 9.0:
		return INF
	return _nearest(at)[0]


func to_see() -> Vector3:
	return game.shore.global_transform * MIDDLE if _here() else Vector3.INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	var which: int = _nearest(at)[1]
	if not is_asked() and game.person.global_position.distance_to(game.shore.global_transform * MIDDLE) < NEAR:
		_touch(which)
		return true
	var shore: Shore = game.shore
	game.sound.play("step")
	game.walker.go([PearlPlace.STAND] as Array[Vector2i], false, func() -> void:
		if game.shore != shore:
			return
		if is_asked():
			if may_begin(shore):
				start()
		else:
			_touch(which))
	return true


## Straight into it, for when she has just asked.
func ask() -> void:
	if _here() and is_asked() and may_begin(game.shore):
		start()


func began() -> void:
	_run += 1
	_got = 0
	_over = false
	_shows = false
	_keeps = [0.0, 0.0, 0.0]
	_idle = 0.0
	_look_round = 0.0
	_wait_for = 1.6
	look_from = VIEW.duplicate()
	look_from.at = game.shore.global_transform * MIDDLE
	var to: Vector3 = MIDDLE - game.person.position
	game.person.rotation.y = atan2(to.x, to.z)
	_shore.extras.boulder.visible = false  # The view is where it stands.


func ended() -> void:
	if not _over:  # Otherwise the light is still on its way round.
		_run += 1
	_shows = false
	_keeps = [0.0, 0.0, 0.0]
	if is_instance_valid(_shore) and is_instance_valid(_shore.extras.get("boulder")):
		_shore.extras.boulder.visible = true
	_she_sings(false)


func next_step() -> Dictionary:
	return step_of("sing", Callable(), {"after": 2.0}) if _here() and not _shows and not _over else {}


func touched(event: InputEvent) -> void:
	if not event is InputEventScreenTouch or not event.pressed or not _here():
		return
	var hit := _nearest(event.position)
	if hit[0] < game.REACH * 1.4:
		_touch(hit[1])


## For whoever doesn't know that they can be touched.
func trail() -> Dictionary:
	if not on or _shows or _over or _idle < 3.0:
		return {}
	return {"id": "song", "path": PackedVector2Array([game.view.unproject_position(game.shore.global_transform * PearlModels.middle(PHRASE[_got]))]), "any": true}
