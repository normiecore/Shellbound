extends Pastime
## The old ferry bucket, brought home from River Mouth. Touch it and it goes out on a pole, down past the crab's eyes to
## the top of its head, where it used to go when there was room the other way about. The crab remembers what a bucket is
## for: it reaches down and puts something in. Draw it up and have a look. Let it down again and it gets something else.
## What it can be is in bucket_ends.gd. Kept: what is in it, and which were seen.

const BUCKET := "ferry_bucket"
const TIP := Vector3(0, 12.1, 7.55)  ## Of the pole, in the home.
const HUNG := 0.32  ## Rope between the tip and the handle when it is drawn up.
const PULL := 300.0  ## Points a thumb slides for the whole way.
const FASTEST := 0.42  ## Of the way, each second.
const EDGE := 4.38  ## How far forward it is set down to be looked into.
const ACROSS := 1.1  ## Seconds for the hop to the pole and back.
const TOUCH := 74.0

## Where the smaller claw goes, in the crab's own measures: when, its wrist and its tip.
const REST := [Vector3(-2.8, 1.7, 6.7), Vector3(-1.7, 1.5, 10.0)]
const DOWN := [Vector3(-2.9, 0.1, 7.4), Vector3(-2.2, -2.8, 9.6)]
const ROUND := [Vector3(-3.1, 4.3, 7.4), Vector3(-1.9, 6.0, 9.9)]
const OVER := [Vector3(-1.9, 4.9, 7.5), Vector3(-0.15, 5.45, 5.35)]
const FETCH := [[0.0, REST], [1.1, REST], [2.2, DOWN], [2.9, DOWN], [4.0, ROUND], [4.9, OVER], [5.5, OVER], [6.3, ROUND], [7.4, REST]]
const CLEAR := [[0.0, REST], [0.9, REST], [2.0, ROUND], [2.9, OVER], [3.3, OVER], [4.1, ROUND], [5.2, DOWN]]  ## Takes back what was in it first.
const TOOK := 3.1
const FOUND := 2.5
const DROPS := 5.1

enum { HOME, HANGING, GIVING, OPEN }

var stage := HOME
var low := 0.0  ## 0 drawn up, 1 standing on its head.
var goal := 0.0
var end: BucketEnds.End
var _speed := 0.0
var _root: Node3D
var _bucket: Node3D
var _rope: Node3D
var _pole: Node3D
var _uid := -1
var _from := Transform3D.IDENTITY
var _t := 9.0  ## Seconds into a hop.
var _g := 0.0  ## Seconds into being given something.
var _taking := false
var _falls := 9.0
var _bump := 9.0
var _side := 0.0  ## Where along the edge they stand.
var _shown: Node3D  ## What can be seen in it while it stands in the garden.
var _shown_id := ""
var _held := false
var _pressed := Vector2.ZERO
var _slid := 0.0
var _low_was := 0.0
var _clock := 0.0
var words: Dictionary


func begin() -> void:
	words = game.words.bucket
	_put_away()


func _put_away() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	end = null
	stage = HOME
	low = 0.0
	goal = 0.0
	_speed = 0.0
	_held = false
	game.crab.give = 0.0


func _seen() -> Array:
	return kept().get_or_add("seen", [])


func _holds() -> String:
	var id: String = str(kept().get("holds", ""))
	return id if BucketEnds.ALL.has(id) else ""


func _thing() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == BUCKET:
			return item
	return {}


func idea() -> Dictionary:
	var thing := _thing()
	if thing.is_empty() or not _seen().is_empty() or not game.home.things.has(int(thing.uid)):
		return {}
	return {"say": words.nipper, "at": game.home.things[int(thing.uid)].global_position}


func use(thing: Dictionary) -> bool:
	if thing.get("id") != BUCKET:
		return false
	game.walker.go([Sim.tile_of(thing)] as Array[Vector2i], true, func() -> void:
		if game.mode == game.Mode.HOME and not game.hud.is_open() and game.home.things.has(int(thing.uid)):
			start())
	return true


# --- Beginning and ending -----------------------------------------------------------------------------------------------


func began() -> void:
	_put_away()
	var thing := _thing()
	if thing.is_empty() or not game.home.things.has(int(thing.uid)):
		leave.call_deferred()
		return
	_uid = int(thing.uid)
	_make()
	_bucket.transform = game.home.things[_uid].transform
	_from = _bucket.transform
	game.home.show_thing(_uid, false)
	_show_end(_holds())
	_go_to_the_edge()
	stage = HANGING
	_t = 0.0
	_look_out()
	sound("rope", 0.5, 1.0)
	if _seen().is_empty():
		say(words.first, 5.0)


func ended() -> void:
	if stage == GIVING and not _taking and _holds() == "":  # Called away as it was being handed something: that is in it now.
		_fill()
	_put_away()
	if game.home.things.has(_uid):
		game.home.show_thing(_uid, true)
		game.hands.keep_warm(_uid)  # What else it is good for lies beside it.
	_uid = -1
	game.person.action = ""
	if game.walker.is_walking() or game.walker.is_seated():
		game.walker.stop()


func _make() -> void:
	_root = Node3D.new()
	game.home.add_child(_root)
	_bucket = Node3D.new()
	_root.add_child(_bucket)
	game.look.put_mesh(BucketModels.piece("bucket"), _bucket)
	game.look.put_mesh(BucketModels.piece("water"), _bucket, Vector3(0, BucketModels.WATER, 0), false)
	_pole = game.look.put_mesh(BucketModels.piece("pole"), _root, TIP)
	_rope = game.look.put_mesh(SkyStringModels.piece("string"), _root)


func _show_end(id: String) -> void:
	if is_instance_valid(end):
		end.queue_free()
	end = null
	if id != "":
		end = BucketEnds.make(id, self)
		_bucket.add_child(end)
		end.position += Vector3(0, BucketModels.WATER, 0)


func _go_to_the_edge() -> void:
	var tile: Vector2i = game.free_tile_near(Vector2i(3, 5))
	for x: int in [3, 2, 4, 1, 0]:
		if game.open_at_home(Vector2i(x, 5)):
			tile = Vector2i(x, 5)
			break
	_side = game.home.tile_middle(tile).x
	game.walker.go([tile] as Array[Vector2i], false, func() -> void:
		if on:
			game.person.rotation.y = 0.0)


# --- What it is given ----------------------------------------------------------------------------------------------------


func _give() -> void:
	stage = GIVING
	_g = 0.0
	_taking = _holds() != ""
	_bump = 0.0
	game.buzz(0.35)
	sound("wood", 0.5, 0.8)
	game.sound.effect("crab_ask", 1.0, 0.6)
	if not _taking and _seen().is_empty():
		say(words.remembers % game.sentence_name(), 5.0)


func _fill() -> void:
	var id := BucketEnds.choose(_seen())
	_seen().append(id)
	while _seen().size() > 24:
		_seen().remove_at(1)  # Never the first: that it was given the chalk is kept.
	kept().holds = id
	game.sim.dirty = true


func _giving(dt: float) -> void:
	var before := _g
	_g += dt
	var crab: CrabModel = game.crab
	var path: Array = CLEAR if _taking else FETCH
	for i in path.size() - 1:
		if _g >= path[i][0] and _g < path[i + 1][0]:
			var k := smoothstep(0.0, 1.0, (_g - path[i][0]) / (path[i + 1][0] - path[i][0]))
			crab.give_wrist = (path[i][1][0] as Vector3).lerp(path[i + 1][1][0], k)
			crab.give_tip = (path[i][1][1] as Vector3).lerp(path[i + 1][1][1], k)
	var by := func(when: float) -> bool: return before < when and _g >= when
	if _taking:
		crab.give = smoothstep(0.0, 0.9, _g)
		if by.call(TOOK):
			sound("pick", 0.5, 0.8)
			kept().holds = ""
			game.sim.dirty = true
		if _g >= TOOK and is_instance_valid(end):
			_in_the_claw()
			if _g > 4.9:
				_show_end("")
				sound("plop", 0.5, 0.9)
		if _g >= 5.2:
			_taking = false
			_g = 2.2
		return
	crab.give = smoothstep(0.2, 1.1, _g) * smoothstep(7.6, 6.8, _g)
	if by.call(2.1):
		sound("plop", 0.7, 0.7)
	if by.call(FOUND) and not is_instance_valid(end):
		_fill()
		_show_end(_holds())
		game.sound.effect("bubbles", 0.8, 0.4)
	if _g >= FOUND and _g < DROPS and is_instance_valid(end):
		_in_the_claw()
	if by.call(DROPS):
		_falls = 0.0
		_from = end.transform if is_instance_valid(end) else Transform3D.IDENTITY
	if by.call(DROPS + 0.4):
		_bump = 0.0
		game.buzz(0.7)
		sound("plop", 0.8, 1.0)
		crab.happy = 3.0
		game.sound.effect("crab_yes", 1.0, 0.6)
	if _g >= 7.6:
		crab.give = 0.0
		stage = HANGING
		if kept().get("told", 0) < 2:
			kept().told = int(kept().get("told", 0)) + 1
			say(words.up, 4.0)


## Held between the claw and its finger, wherever that is.
func _in_the_claw() -> void:
	end.position = _bucket.transform.affine_inverse() * (game.home.to_local(game.crab.on_claw(Vector3(0.05, 0.0, 3.25))) - Vector3(0, 0.42, 0))


## Called by main.gd just before the crab moves.
func pose_crab(crab: CrabModel) -> void:
	crab.lean = 0.0
	crab.sit = 0.0
	crab.stare = 1.0
	crab.peek = 0.85
	crab.wander = -1
	for i in 2:
		crab.duck[i] = 0.0
	if is_instance_valid(_bucket):
		crab.look_at_point(game.home.to_global(_bucket.position + Vector3(0, 0.4, 0)), 0.3)


# --- The view --------------------------------------------------------------------------------------------------------------


func _look_out() -> void:
	look_from = {"at": func() -> Vector3: return game.home.to_global(Vector3(0, 8.2, 6.2)), "yaw": 0.42, "pitch": 0.16, "distance": 13.5, "fov": 50.0, "lift": 0.0}


func _look_in() -> void:
	look_from = {"at": func() -> Vector3: return game.home.to_global(_stands().origin + Vector3(0, 0.62, 0)), "yaw": 0.25, "pitch": 0.98, "distance": 2.5, "fov": 40.0, "lift": 0.0}


func _stands() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.25), Vector3(_side + 0.12, 9.7, EDGE))


## Where the top of the crab's head is, under the pole.
func _head() -> float:
	return game.home.to_local(game.crab.face()).y + 1.66


func _hangs() -> Transform3D:
	var still: bool = game.view.still
	var top := TIP.y - HUNG - BucketModels.HANDLE
	var bottom := _head()
	var y := lerpf(top, bottom, low)
	var on_it := smoothstep(0.97, 1.0, low)
	var swing := 0.0 if still else 0.05 * (1.0 - on_it) * sin(_clock * 1.7)
	y -= 0.10 * exp(-_bump * 6.0) * sin(minf(_bump * 14.0, PI)) * float(_bump < 1.0)
	return Transform3D(Basis.from_euler(Vector3(0.24 * on_it, 0.25, swing)), Vector3(swing * 1.2, y, TIP.z))


# --- Every frame ----------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_clock += dt
	_show_at_home()
	if not on or _bucket == null:
		return
	_t += dt
	_bump += dt
	if game.view.pace < 1.3:
		game.view.pace = 1.3
	match stage:
		HANGING: _move(dt)
		GIVING: _giving(dt)
	if stage == OPEN:
		_hop(_stands())
	else:
		_hop(_hangs())
	if _falls < 0.4 and is_instance_valid(end):
		_falls += dt
		var k := minf(_falls / 0.4, 1.0)
		var rest := Vector3(0, BucketModels.WATER, 0)
		end.position = Vector3(lerpf(_from.origin.x, 0.0, k), lerpf(_from.origin.y, rest.y, k * k), lerpf(_from.origin.z, 0.0, k))
	if is_instance_valid(end):
		end.time += dt
		end.since += dt
		if _falls >= 0.4 and not (stage == GIVING and _g < DROPS):
			end.position = Vector3(0, BucketModels.WATER, 0)
			end.live(dt)
	_ropes()
	if not game.walker.is_walking():
		game.person.action = "haul" if absf(_speed) > 0.03 else "hold" if stage != OPEN else ""
		game.person.look_at_point(_bucket.global_position + Vector3(0, 0.3, 0), 0.5)


## Over to where it belongs now, in a small arc.
func _hop(to: Transform3D) -> void:
	var k := 1.0 if game.view.still else smoothstep(0.0, 1.0, minf(_t / ACROSS, 1.0))
	_bucket.transform = to if k >= 1.0 else Transform3D(Basis(_from.basis.orthonormalized().get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)), _from.origin.lerp(to.origin, k) + Vector3(0, 0.9 * sin(k * PI), 0))


func _move(dt: float) -> void:
	if _t < ACROSS and not game.view.still:
		return
	var want := clampf((goal - low) * (9.0 if _held else 2.2), -FASTEST * (3.0 if _held else 1.0), FASTEST * (3.0 if _held else 1.0))
	_speed = lerpf(_speed, want, 1.0 - exp(-dt * (12.0 if _held else 3.4)))
	low = clampf(low + _speed * dt, 0.0, 1.0)
	if absf(goal - low) < 0.004 and absf(_speed) < 0.05:
		low = goal
		_speed = 0.0
	if _held:
		return
	if low == 1.0 and goal == 1.0 and _bump > 1.0:
		if not _given:
			_given = true
			_give()
	elif low < 0.9:
		_given = false
	if low == 0.0 and goal == 0.0 and _holds() != "" and _wanted:
		_open()


var _given := false  ## It has had something since it came down.
var _wanted := true  ## It was drawn up by the player, so they want to see.


func _open() -> void:
	stage = OPEN
	_t = 0.0
	_from = _bucket.transform
	_look_in()
	sound("place", 0.5, 0.9)
	var id := _holds()
	if _seen().count(id) == 1 and not kept().get_or_add("lines", []).has(id):
		kept().lines.append(id)
		say(words.ends[id], 6.0)


func _ropes() -> void:
	_pole.visible = stage != OPEN and (_t >= ACROSS * 0.35 or stage != HANGING or low > 0.0)
	var at := _bucket.transform * Vector3(0, BucketModels.HANDLE, 0)
	_rope.visible = stage != OPEN and _t >= ACROSS
	if _rope.visible:
		(load("res://play/pastimes/string.gd") as GDScript).stretch(_rope, at, TIP)


## What the crab gave it last can be seen in it as it stands in the garden.
func _show_at_home() -> void:
	var thing := _thing()
	var node: Node3D = null if thing.is_empty() else game.home.things.get(int(thing.uid))
	var id := _holds() if node else ""
	if is_instance_valid(_shown) and not _shown.is_queued_for_deletion() and _shown.get_parent() == node and _shown_id == id:
		return
	if is_instance_valid(_shown):
		_shown.queue_free()
	_shown = null
	_shown_id = id
	if id != "":
		var one := BucketEnds.make(id, self)
		_shown = Node3D.new()  # Not a mesh itself, or the garden would join it to the rest.
		node.add_child(_shown)
		_shown.add_child(one)
		one.position += Vector3(0, BucketModels.WATER, 0)
		one.live(0.01)


# --- A thumb ----------------------------------------------------------------------------------------------------------------


func next_step() -> Dictionary:
	if stage == OPEN and _t > ACROSS * 0.7:
		return step_of("again", _again)
	if stage == HANGING and _t >= ACROSS and low < 0.05 and goal == 0.0 and _holds() == "":
		return step_of("down", _send.bind(true))
	if stage == HANGING and low == 1.0 and goal == 1.0 and _holds() != "":
		return step_of("up", _send.bind(false))
	return {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pressed = event.position
		_slid = 0.0
		_low_was = low
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if stage == HANGING and _slid > game.TAP_SLIP and _t >= ACROSS:
			_held = true
			goal = clampf(_low_was + (event.position.y - _pressed.y) / PULL, 0.0, 1.0)
	elif event is InputEventScreenTouch:
		var tapped: bool = _slid <= game.TAP_SLIP and not event.canceled
		if stage == HANGING:
			if tapped:
				_send(goal < 0.5)
			elif _held:
				_send(goal > 0.5 if absf(goal - _low_was) < 0.10 else goal > _low_was)
		elif stage == OPEN and _t > ACROSS * 0.7:
			if tapped and event.position.distance_to(game.view.unproject_position(_bucket.global_position + Vector3(0, 0.6, 0))) < TOUCH * 1.6:
				_touch_end()
			elif tapped or not event.canceled:  # Anywhere else lets it down again.
				_again()
		_held = false


func _touch_end() -> void:
	if not is_instance_valid(end):
		return
	end.since = 0.0
	end.touch()
	end.times += 1
	game.buzz(0.15)


func _send(down: bool) -> void:
	if (goal > 0.5) != down or _held:
		sound("rope", 0.45, 1.0 if down else 1.12)
	goal = float(down)
	_wanted = true


func _again() -> void:
	stage = HANGING
	_t = 0.0
	_from = _bucket.transform
	_look_out()
	_wanted = false
	_send(true)
