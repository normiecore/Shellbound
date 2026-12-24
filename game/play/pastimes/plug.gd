extends Pastime
## A rock pool at Washing Cove has a plug in it, on a chain. Pull it, and the water goes round and down, and the view with
## it, past everything that lives in the side, to see what is at the bottom. What it can be is in plug_ends.gd. When one
## leaves, the plug goes back and the pool is full again. Only which ones were seen lately is kept.

const PLACE := "washing_cove"
const POOL := Vector3(-5.35, 0.16, 6.45)  ## The middle of its water, see world/dress/washing_cove.gd.
const STAND := Vector2i(2, 12)
const PULL := 300.0  ## Points a thumb slides to have the plug out,
const SLIDE := 1000.0  ## and for the whole way down.
const TAP := 0.15
const FASTEST := 0.12  ## Of the whole way, each second.
const BY_ITSELF := 0.86
const ASIDE := Vector3(0, 120.0, 0)  ## Where the well is, out of sight above the cove.
const NIPPER := "One of the rock pools at Washing Cove has a plug in it. On a chain. I have never felt I ought to."
const FIRST := "Pull, and it comes out."

enum { FULL, GOING, THERE }

var stage := FULL
var pulled := 0.0  ## How far the chain is in, 1 is out.
var goal := 0.0
var into := 0.0
var found := ""
var bottom: PlugEnds.Bottom
var _shore: Shore
var _top := ShaderMaterial.new()  ## The water of the pool,
var _water := ShaderMaterial.new()  ## and that in the well.
var _rock := ShaderMaterial.new()
var _surface: Node3D
var _rest: Node3D
var _chain: Node3D
var _plug: Node3D
var _well: Node3D
var _level: Node3D
var _floor: Node3D
var _paints := {}
var _want := 0.0
var _out := -1.0  ## Seconds since the plug came out.
var _spin := 0.0
var _speed := 0.0
var _t := 0.0
var _clock := 0.0
var _down := false
var _slid := 0.0
var _pressed := 0.0
var _over := -1
var _gone := -1.0
var _link := 0
var _gurgle := 0.0


func build() -> void:
	_shore = game.ashore.shores.get(PLACE)
	if _shore == null:
		return
	for paint: ShaderMaterial in [_top, _water]:
		paint.shader = load("res://look/shaders/going_down.gdshader")
	_top.set_shader_parameter("wide", 3.4)
	_top.set_shader_parameter("deep", 0.10)
	_water.set_shader_parameter("wide", 2.2)
	_surface = _bare(PlugModels.water(), _top, _shore)
	_surface.position = POOL + Vector3(0, 0.02, 0)
	_surface.scale = Vector3(0.245, 0.245, 0.222)
	_rest = _put("rest", _shore, POOL)
	_shore.set_far(true)


func _put(id: String, to: Node3D, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	return game.look.put_mesh(PlugModels.piece(id), to, at, shadow)


func _bare(mesh: Mesh, paint: ShaderMaterial, to: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(node)
	return node


func begin() -> void:
	_put_away()


func idea() -> Dictionary:
	if _shore == null or game.sim.state.crab.place != PLACE or game.sim.is_walking() or (kept().get("seen", []) as Array).size() > 2:
		return {}
	return {"say": NIPPER, "at": _shore.to_global(POOL)}


func to_see() -> Vector3:
	return _shore.to_global(POOL) if _shore != null and game.shore == _shore and game.sim.walked_in == "" else Vector3.INF


func gap_ashore(at: Vector2) -> float:
	return gap_to(at) * game.REACH if _shore != null and game.shore == _shore and game.sim.walked_in == "" else INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	game.sound.play("step")
	game.walker.go([STAND] as Array[Vector2i], false, func() -> void:
		if may_begin(_shore):
			start())
	return true


## How far a touch is from the pool or the ring of the chain. 1 is as far as a touch still counts.
func gap_to(at: Vector2) -> float:
	var best := INF
	for p: Array in [[POOL, 1.0], [POOL + Vector3(0, 0, -1.4), 0.5]]:
		var middle := _shore.to_global(p[0])
		if game.view.is_position_behind(middle):
			continue
		var here: Vector2 = game.view.unproject_position(middle)
		best = minf(best, at.distance_to(here) / maxf(30.0, here.distance_to(game.view.unproject_position(middle + game.view.global_basis.x * p[1]))))
	return best


# --- Beginning and ending ---------------------------------------------------------------------------------------------


func began() -> void:
	_put_away()
	_make()
	_t = 0.0
	_down = false
	_shore.show_trees(false)
	_rest.visible = false
	_chain.visible = true
	_lay_chain()
	game.person.action = "hold"
	look_from = {"at": func() -> Vector3: return _shore.to_global(POOL + Vector3(0, 0.25, -0.45)), "yaw": -0.42, "pitch": 0.66, "distance": 4.6, "fov": 50.0, "lift": 0.0}
	hear("pick", 0.9, 0.4)
	if not kept().has("told"):
		kept().told = true
		say(FIRST, 4.5)


func ended() -> void:
	_down = false
	if _shore:
		_shore.show_trees(true)
	game.person.action = ""
	game.view.turn = 0.0
	if stage != FULL:
		game.view.blink()
		_gone = 0.22
		hear("plop", 0.7, 0.4)
	else:
		_put_away()


func _put_away() -> void:
	_gone = -1.0
	stage = FULL
	pulled = 0.0
	_want = 0.0
	_out = -1.0
	goal = 0.0
	into = 0.0
	_speed = 0.0
	found = ""
	if is_instance_valid(bottom):
		bottom.queue_free()
	bottom = null
	if _shore:
		_rest.visible = true
		_surface.position.y = POOL.y + 0.02
		_top.set_shader_parameter("pull", 0.0)
	if is_instance_valid(_chain):
		_chain.visible = false
	if is_instance_valid(_well):
		_well.visible = false


func _make() -> void:
	if is_instance_valid(_well):
		return
	_chain = Node3D.new()
	_shore.add_child(_chain)
	_put("chain", _chain)
	_plug = _put("plug", _chain)
	_rock.shader = load("res://look/shaders/well.gdshader")
	_well = Node3D.new()
	_well.position = POOL + ASIDE
	_shore.add_child(_well)
	_bare(PlugModels.well(), _rock, _well)
	_put("shelves", _well)
	_floor = _put("floor", _well, Vector3.ZERO, false)
	_level = _bare(PlugModels.water(), _water, _well)
	_well.visible = false


## The way the clouds outside are lit, for steam.
func cloud_paint() -> ShaderMaterial:
	if not _paints.has("cloud"):
		var paint := ShaderMaterial.new()
		paint.shader = load("res://look/shaders/cloud_pile.gdshader")
		for what: Array in [["lit", Color("fffdf6")], ["shade", Color("c9d3ea")], ["hollow", Color("9aa9d2")], ["edge", Color("ffffff")]]:
			paint.set_shader_parameter(what[0], Vector3(what[1].r, what[1].g, what[1].b))
		_paints.cloud = paint
	return _paints.cloud


## In there it is always the same hour, whatever it is outside.
func hour() -> float:
	return 12.0 if stage != FULL and _well.visible else -1.0


func show_end(id: String) -> void:
	found = id
	if is_instance_valid(bottom):
		bottom.queue_free()
	bottom = PlugEnds.make(id, self)
	_well.add_child(bottom)
	_floor.visible = not bottom.bare
	bottom.live(0.0)


func hear(what: String, pitch := 1.0, loud := 0.4) -> void:
	if game.sound.has(what):
		game.sound.effect(what, pitch, loud)


# --- The thumb --------------------------------------------------------------------------------------------------------


## The chain upwards, and then the same all the way down.
func trail() -> Dictionary:
	return {"id": "plug", "path": across([[0.5, 0.62], [0.5, 0.36]]), "any": true} if stage != THERE and goal < 1.0 else {}


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_down = true
			_slid = 0.0
			_pressed = _clock
			_over = -1
			if stage == THERE:
				_touch_bottom(event.position)
		elif _down:
			_down = false
			if not event.canceled and _slid <= 14.0 and _clock - _pressed < 0.8 and stage != THERE:
				_go(TAP * SLIDE)
	elif event is InputEventScreenDrag and _down:
		_slid += event.relative.length()
		if stage == THERE:
			if _over < 0:
				_touch_bottom(event.position)
			if _over < 0:
				game.view.turn = clampf(game.view.turn - event.relative.x * 0.0022, -0.45, 0.45)
		elif _slid > 14.0:
			_go(event.relative.length())


func _go(points: float) -> void:
	if stage == FULL:
		_want = clampf(_want + points / PULL, 0.0, minf(1.0, pulled + 0.5))
		return
	goal = clampf(goal + points / SLIDE, 0.0, into + 0.30)
	if goal > BY_ITSELF:
		goal = 1.0


func _touch_bottom(at: Vector2) -> void:
	if not is_instance_valid(bottom):
		return
	var best := 1.0
	var which := -1
	for i in bottom.spots.size():
		var middle := bottom.to_global(bottom.spot(i))
		if game.view.is_position_behind(middle):
			continue
		var here: Vector2 = game.view.unproject_position(middle)
		var edge: Vector2 = game.view.unproject_position(middle + game.view.global_basis.x * float(bottom.spots[i][1]))
		var gap := at.distance_to(here) / maxf(30.0, here.distance_to(edge))
		if gap < best:
			best = gap
			which = i
	if which >= 0 and which != _over:
		bottom.touch(which)
		game.buzz(0.12)
	if which >= 0:
		_over = which


# --- Every frame ------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if _shore == null:
		return
	if _gone > 0.0:
		_gone -= dt
		if _gone <= 0.0:
			_put_away()
	if game.shore != _shore and not on:
		if stage != FULL:
			_put_away()
		return
	_clock += dt
	_spin += dt * (1.0 if game.view.still else 3.4)
	_top.set_shader_parameter("spin", _spin)
	_top.set_shader_parameter("dim", _late() * 1.7)
	if not on:
		return
	_t += dt
	game.view.pace = maxf(game.view.pace, 1.4)
	if stage == FULL:
		_haul(dt)
		return
	_well.visible = _t > 0.2 or stage == THERE  # Not before the picture is dark.
	if stage == GOING:
		_travel(dt)
	_show_level()
	bottom.time += dt
	if stage == THERE:
		bottom.seen += dt
	bottom.live(dt)


func _haul(dt: float) -> void:
	var to: Vector3 = POOL - game.person.position
	game.person.rotation.y = lerp_angle(game.person.rotation.y, atan2(to.x, to.z), 1.0 - exp(-dt * 5.0))
	if _out < 0.0:
		pulled = move_toward(pulled, _want, dt * 1.1)
		game.person.action = "haul" if pulled < _want else "hold"
		var link := int(pulled * 9.0)
		if link != _link:
			_link = link
			hear("clink", 0.8 + 0.04 * link, 0.14)
			game.buzz(0.08)
		if pulled >= 1.0:  # Out it comes.
			_out = 0.0
			hear("plop", 0.6, 0.8)
			hear("bubbles", 0.8, 0.4)
			game.buzz(0.6)
	else:
		_out += dt
		_top.set_shader_parameter("pull", smoothstep(0.0, 0.7, _out))
		_surface.position.y = POOL.y + 0.02 - 0.04 * smoothstep(0.3, 1.2, _out)
		if _out > 1.25:
			_enter()
			return
	_lay_chain()


## From the plug to the hands, and further through them the more it is pulled.
func _lay_chain() -> void:
	var foot := POOL
	var hands: Vector3 = game.person.position + Vector3(0, 0.62, 0) + (POOL - game.person.position).normalized() * 0.28
	var way := (hands - foot).normalized()
	var pop := smoothstep(0.0, 0.25, _out) if _out >= 0.0 else 0.0
	var side := way.cross(Vector3.RIGHT).normalized()
	_chain.transform = Transform3D(Basis(way.cross(side).normalized(), way, side).orthonormalized(), foot + way * (0.04 * pulled + 0.55 * pop))
	_plug.basis = _chain.basis.inverse().slerp(Basis.IDENTITY, pop)  # It lies flat until it is out.
	_chain.get_child(0).scale.y = maxf(0.1, (hands.distance_to(_chain.position)) / 3.2)


func _enter() -> void:
	stage = GOING
	_t = 0.0
	var seen: Array = kept().get_or_add("seen", [])
	show_end(PlugEnds.choose(seen))
	seen.append(found)
	while seen.size() > 40:
		seen.pop_front()
	game.sim.dirty = true
	goal = 0.10
	game.person.action = ""
	_show_level()
	look_from = {"at": _look_at, "yaw": 0.0, "pitch": 0.72, "distance": 5.0, "fov": 60.0, "lift": 0.0, "cut": true}
	game.view.blink()


func level() -> float:
	return lerpf(PlugModels.DEEP, -0.35, into)


func _look_at() -> Vector3:
	return _well.to_global(Vector3(0, maxf(level() + 0.55, 0.74), 0))


func _show_level() -> void:
	var y := level()
	_level.position.y = y
	_level.visible = y > -0.30
	look_from.distance = lerpf(5.0, 4.8, smoothstep(0.80, 1.0, into))
	var dim := _late()
	_water.set_shader_parameter("spin", _spin)
	_water.set_shader_parameter("pull", lerpf(0.55, 1.0, clampf(_speed / FASTEST, 0.0, 1.0)))
	_water.set_shader_parameter("dim", dim)
	_rock.set_shader_parameter("dim", dim)
	_rock.set_shader_parameter("level", y)
	_rock.set_shader_parameter("t", _clock)


## 1 when it is night outside.
func _late() -> float:
	var at: float = game.shown_hour(0.0)
	return maxf(smoothstep(17.5, 20.5, at), smoothstep(7.0, 5.0, at))


func _travel(dt: float) -> void:
	if _t < 0.35:
		return
	var want := clampf((goal - into) * 3.0, 0.0, FASTEST)
	if goal == 1.0:
		want = clampf((1.0 - into) * 1.1 + 0.02, 0.0, FASTEST)
	if game.view.still and goal > into:
		game.view.blink()
		into = 1.0
	_speed = lerpf(_speed, want, 1.0 - exp(-dt * 4.0))
	into = clampf(into + _speed * dt, 0.0, 1.0)
	_gurgle -= dt * (0.4 + _speed / FASTEST)
	if _gurgle <= 0.0:
		_gurgle = 0.55 + 0.35 * randf()
		hear("bubble" if randf() < 0.6 else "drip", lerpf(1.2, 0.7, into), 0.22)
		game.buzz(0.05)
	if into > 0.999:
		into = 1.0
		stage = THERE
		hear("bubbles", 0.6, 0.5)
		hear("chimes", 1.0, 0.35)
