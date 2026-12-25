extends Pastime
## Footprints on Long Sand that only show where the sand is wet. A finger draws the sea up the beach after it, and
## wherever that has been there they are: somebody small in boots, and somebody a good deal smaller beside them. The water
## runs only so far from the last hollow it filled, so whoever wants to know where they went has to go the way they went.
## They end at a bit of stovepipe, and there the sand gives way. Nothing dries up that has been found, and a wrong way
## does no harm.
## Kept with the home: `at`, how many hollows are full, and `open`, once the hut is.

const PLACE := "long_sand"
const START := Vector2(2.9, 6.25)  ## Where they come up out of the sea.
const HOLLOWS := Guide.HOLLOWS  ## Across and towards the sea, in metres. The last is at the foot of the hut.
const WIDE := [0.46, 0.50, 0.52, 0.42]
const SEA := 0.44  ## The same of the little pool the sea keeps full, where the prints begin.
const LAPS := 5.0  ## Seconds from one small wave to the next, while nobody is following them. It shows what the sea does here.
const LAP := 1.25  ## How far up the way it runs.
## The way each of them went, from hollow to hollow.
const BOOTS := [
	[Vector2(2.9, 6.5), Vector2(2.75, 5.6), Vector2(3.35, 4.7), Vector2(3.1, 3.9)],
	[Vector2(3.1, 3.9), Vector2(2.75, 2.9), Vector2(1.95, 2.35), Vector2(1.5, 1.55), Vector2(1.2, 0.9)],
	[Vector2(1.2, 0.9), Vector2(0.45, 1.0), Vector2(-0.5, 0.75), Vector2(-1.3, 0.05), Vector2(-2.1, -0.35)],
	[Vector2(-2.1, -0.35), Vector2(-2.3, -1.2), Vector2(-1.5, -1.85), Vector2(-0.6, -1.7), Vector2(0.5, -2.05)],
]
const CLAWS := [
	[Vector2(3.35, 6.4), Vector2(3.15, 5.6), Vector2(3.7, 4.75), Vector2(3.5, 4.0)],
	[Vector2(3.5, 3.9), Vector2(3.6, 3.1), Vector2(2.9, 2.5), Vector2(2.4, 2.9), Vector2(2.1, 2.0), Vector2(1.9, 1.3), Vector2(1.55, 0.95)],
	[Vector2(0.9, 0.55), Vector2(0.2, 0.55), Vector2(-0.1, 1.35), Vector2(-0.75, 1.3), Vector2(-0.95, 0.45), Vector2(-1.6, 0.35), Vector2(-2.0, 0.0)],
	[Vector2(-1.9, -0.75), Vector2(-1.75, -1.35), Vector2(-1.1, -1.4), Vector2(-0.4, -1.3), Vector2(0.2, -1.65)],
]
const SET_DOWN := Vector2(0.62, 0.62)  ## Where somebody put something round down, and it got out and walked.
const RECT := Rect2(-4.5, -4.0, 9.0, 11.2)
const PER := 10  ## Cells of wet sand in a metre,
const FINE := 44  ## and points of the picture of the prints.
const REACH := 4.3  ## How far the water runs from the last hollow.
const PACE := 3.4
const FINDS := 0.70  ## How near a hollow it has to come.
const DRIES := 30.0
const NOTES := [0, 4, 7, 12, 16]
const VIEW := {"yaw": 0.0, "pitch": 1.24, "distance": 11.5, "fov": 46.0, "lift": 0.0}

var words: Dictionary
var beach: Shore
var _sheet: MeshInstance3D
var _paint := ShaderMaterial.new()
var _wet := PackedFloat32Array()  ## Two numbers to a cell, as the shader reads them.
var _wide := int(RECT.size.x * PER)
var _long := int(RECT.size.y * PER)
var _picture: ImageTexture
var _changed := false
var _mound: Node3D
var _hatch: Node3D
var _slid := 0.0  ## How far the sand has gone from the roof.
var _t := 100.0
var _front := START
var _to := START
var _holds := false
var _runs := 0.0
var _idle := 0.0
var _far := 0.0
var _full := [0.0, 0.0, 0.0, 0.0]
var _look := Vector2.ZERO
var _for := 0.0
var _hiss := 0.0
var _lap := 0.0
var _said := {}
var _busy := false
var _run := 0
var _smoke := 0.0
var _shows := false
var _legs := {}
var _shows_hut := false  ## The view is still to go there, once it is theirs again.


func build() -> void:
	words = game.words.prints
	beach = game.ashore.shores.get(PLACE)
	if beach == null:
		return
	game.look.set_far(game.look.put_mesh(HutModels.piece("roof"), beach, HutModels.HUT))
	_hatch = game.look.put_mesh(HutModels.piece("hatch"), beach, HutModels.HUT + HutModels.HINGE, false)
	_hatch.set_meta("no_shadow", true)
	_mound = game.look.put_mesh(HutModels.piece("mound"), beach, HutModels.HUT, false)
	_mound.set_meta("no_shadow", true)


## The sheet and the pictures on it, for whoever gets that far.
func _make() -> void:
	if _sheet:
		return
	var m := [PackedVector3Array(), PackedInt32Array()]
	var nx := int(RECT.size.x * 4.0)
	var nz := int(RECT.size.y * 4.0)
	for j in nz + 1:
		for i in nx + 1:
			var p := RECT.position + Vector2(i, j) * 0.25
			var y := 0.0
			for k in 9:
				y = maxf(y, Ground.height(PLACE, p.x + (k % 3 - 1) * 0.12, p.y + (k / 3 - 1) * 0.12))
			m[0].append(Vector3(p.x, y + 0.012, p.y))
	for j in nz:
		for i in nx:
			var k := j * (nx + 1) + i
			m[1].append_array([k, k + 1, k + nx + 2, k, k + nx + 2, k + nx + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = m[0]
	arrays[Mesh.ARRAY_INDEX] = m[1]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_paint.shader = load("res://look/shaders/wet_trail.gdshader")
	_paint.set_shader_parameter("rect", Vector4(RECT.position.x, RECT.position.y, RECT.size.x, RECT.size.y))
	_paint.set_shader_parameter("prints", ImageTexture.create_from_image(_draw_prints()))
	_picture = ImageTexture.create_from_image(Image.create_empty(_wide, _long, false, Image.FORMAT_RGF))
	_paint.set_shader_parameter("wet", _picture)
	_sheet = MeshInstance3D.new()
	_sheet.mesh = mesh
	_sheet.material_override = _paint
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.set_meta("no_shadow", true)
	_sheet.visible = false
	beach.add_child(_sheet)


# --- What they left -----------------------------------------------------------------------------------------------------


static func curve(points: Array) -> Curve2D:
	var c := Curve2D.new()
	for i in points.size():
		var way: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		c.add_point(points[i], -way, way)
	return c


func _draw_prints() -> Image:
	var picture := Image.create_empty(int(RECT.size.x * FINE), int(RECT.size.y * FINE), false, Image.FORMAT_L8)
	var side := 1.0
	for i in 4:
		var c := curve(BOOTS[i])
		var along := 0.12
		while along < c.get_baked_length() - 0.10:
			var at := c.sample_baked(along)
			var way := (c.sample_baked(along + 0.06) - at).normalized()
			var foot := at + way.orthogonal() * side * 0.140
			_dent(picture, foot + way * 0.070, way, Vector2(0.132, 0.088), 0.95)  # The sole,
			_dent(picture, foot - way * 0.120, way, Vector2(0.074, 0.070), 1.0)  # and the heel.
			side = -side
			along += 0.36
		c = curve(CLAWS[i])
		along = 0.05
		var n := 0
		while along < c.get_baked_length():
			var at := c.sample_baked(along)
			var way := (c.sample_baked(along + 0.06) - at).normalized()
			for s: float in [-1.0, 1.0]:
				for k in 2:
					_dent(picture, at + way.orthogonal() * s * (0.075 + 0.05 * k) + way * (0.035 * ((n + k) % 2) - 0.02 * k), (way.orthogonal() * s + way * 0.5).normalized(), Vector2(0.042, 0.023), 0.95)
			n += 1
			along += 0.135
	for k in 26:  # Round, and set down in a hurry.
		var way := Vector2.from_angle(k * TAU / 26.0)
		_dent(picture, SET_DOWN + way * 0.20, way.orthogonal(), Vector2(0.036, 0.024), 0.95)
	picture.generate_mipmaps()
	return picture


static func _dent(picture: Image, at: Vector2, way: Vector2, half: Vector2, deep: float) -> void:
	var middle := (at - RECT.position) * FINE
	var r := ceili(maxf(half.x, half.y) * FINE) + 2
	for y in range(int(middle.y) - r, int(middle.y) + r + 1):
		for x in range(int(middle.x) - r, int(middle.x) + r + 1):
			if x < 0 or y < 0 or x >= picture.get_width() or y >= picture.get_height():
				continue
			var off := (Vector2(x + 0.5, y + 0.5) - middle) / FINE
			var d := Vector2(off.dot(way) / half.x, off.dot(way.orthogonal()) / half.y).length()
			var v := deep * smoothstep(1.12, 0.72, d)
			if v > picture.get_pixel(x, y).r:
				picture.set_pixel(x, y, Color(v, v, v))


# --- As it was left ---------------------------------------------------------------------------------------------------


func is_open() -> bool:
	return bool(kept().get("open", false))


func _at() -> int:
	return clampi(int(kept().get("at", 0)), 0, 4)


## Not before there is a teapot to wonder about, and never on somebody's first day.
func is_out() -> bool:
	return Guide.prints_out(game.sim)


func begin() -> void:
	if beach == null:
		return
	_run += 1
	_busy = false
	_said = {}
	_shows = false
	_shows_hut = false
	_slid = float(is_open())
	_settle_mound()


func _lay_out() -> void:
	_shows = true
	_make()
	_wet.clear()
	_wet.resize(_wide * _long * 2)
	_t = 100.0
	_keep_wet(START, 0.95)
	for k in 6:  # Enough of them above the water to be seen from the beach.
		_keep_wet(curve(BOOTS[0]).sample_baked(0.25 * k), 0.70)
	for i in _at():
		_keep_way(i)
		_full[i] = 1.0
	for i in range(_at(), 4):
		_full[i] = 0.0
	_front = _spring()
	_to = _front
	_send()


func _settle_mound() -> void:
	_mound.position = HutModels.HUT + Vector3(0, -1.35 * _slid, 0.0)
	_mound.scale = Vector3(1.0 + 0.10 * _slid, 1.0 - 0.45 * _slid, 1.0 + 0.10 * _slid)
	_mound.visible = _slid < 1.0
	_hatch.rotation.x = -1.95 * smoothstep(0.7, 1.0, _slid)


## Where the water comes from now: the last hollow it has filled, or the sea.
func _spring() -> Vector2:
	return HOLLOWS[_at() - 1] if _at() > 0 else START


## Stays wet for good: the way they went, as far as it is known, and a little of what comes after it.
func _keep_way(i: int) -> void:
	var c := curve(BOOTS[i])
	var along := 0.0
	while along <= c.get_baked_length():
		_keep_wet(c.sample_baked(along), 0.62)
		along += 0.2
	_keep_wet(HOLLOWS[i], 1.15)


func _keep_wet(at: Vector2, r: float) -> void:
	_stamp(at, r, 1)


## Water is here now.
func _wets(at: Vector2, r: float) -> void:
	_stamp(at, r, 0)


func _stamp(at: Vector2, r: float, which: int) -> void:
	var middle := (at - RECT.position) * PER
	var far := ceili(r * PER * 1.25)
	for y in range(maxi(0, int(middle.y) - far), mini(_long, int(middle.y) + far + 1)):
		for x in range(maxi(0, int(middle.x) - far), mini(_wide, int(middle.x) + far + 1)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(middle) / (r * PER)
			var k := (y * _wide + x) * 2 + which
			var v := smoothstep(1.2, 0.7, d)
			_wet[k] = maxf(_wet[k], v if which == 1 else _t - DRIES * (1.0 - v))
	_changed = true


func _send() -> void:
	if _changed:
		_changed = false
		_picture.update(Image.create_from_data(_wide, _long, false, Image.FORMAT_RGF, _wet.to_byte_array()))


# --- Every frame --------------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if beach == null:
		return
	var here: bool = game.shore == beach
	if here and not _shows and is_out() and not is_open():
		_lay_out()
	if _sheet:
		_sheet.visible = here and _shows and (not is_open() or _slid < 1.0 or on)
	if _shows_hut and game.mode == game.Mode.SHORE:
		_shows_hut = false
		if here:
			game.view.reframe("hut")
	if here and is_open():
		_smokes(dt)
		if game.view.shot == "hut" and game.mode == game.Mode.SHORE and not game.walker.is_walking() and game.walker.tile.distance_to(HutModels.BY_HATCH) > 3.0:
			game.view.reframe("shore")
	if not here or not _shows or not _sheet.visible:
		return
	_t += dt
	if on:
		_for += dt
		_flow(dt)
		_look = _look.lerp(_spring().lerp(_front, 0.45) + Vector2(0, -0.9), 1.0 - exp(-dt * 1.6))
		var here_: Transform3D = beach.global_transform
		game.look.keep_clear(game.view.global_position, here_ * Vector3(_look.x, 0.5, _look.y), true)
	elif not is_open():
		_laps(dt)
	for i in 4:
		_full[i] = move_toward(_full[i], 1.0 if i < _at() else 0.0, dt / 1.1)
	_send()
	var pools := PackedVector4Array()
	for i in 4:
		pools.append(Vector4(HOLLOWS[i].x, HOLLOWS[i].y, WIDE[i], smoothstep(0.0, 1.0, _full[i]) * (1.0 - _slid if i == 3 else 1.0)))
	pools.append(Vector4(START.x, START.y, SEA, 1.0 - _slid))
	_paint.set_shader_parameter("pools", pools)
	_paint.set_shader_parameter("now", _t)
	_paint.set_shader_parameter("front", _front)
	_paint.set_shader_parameter("runs", _runs)
	_paint.set_shader_parameter("still_", float(game.view.still))
	var late: float = game.shown_hour(0.0)
	_paint.set_shader_parameter("light", lerpf(1.0, 0.34, maxf(smoothstep(17.0, 20.0, late), smoothstep(7.0, 5.0, late))))


## A small wave runs a little way up over the first of the dry ones, and sinks in, again and again.
func _laps(dt: float) -> void:
	if game.view.still or game.mode != game.Mode.SHORE or _on_beach(_spring()).distance_to(game.person.global_position) > 16.0:
		_runs = 0.0
		return
	_lap = fposmod(_lap + dt, LAPS)
	var c := curve(BOOTS[mini(_at(), 3)])
	var k := smoothstep(0.0, 1.5, _lap)
	_runs = smoothstep(0.0, 0.3, _lap) * smoothstep(1.9, 1.4, _lap)
	if _runs > 0.0:
		_front = c.sample_baked(LAP * k)
		_wets(_front, 0.42)
	else:
		_front = _spring()


## The head of the water goes after the finger, as far as there is water behind it.
func _flow(dt: float) -> void:
	var was := _front
	if _busy:
		_runs = move_toward(_runs, 0.0, dt * 2.0)
		return
	var from := _spring()
	var to := from + (_to - from).limit_length(REACH)
	_front = _front.move_toward(to, PACE * dt)
	var gone := was.distance_to(_front)
	if gone > 0.001:
		_idle = 0.0
		var steps := ceili(gone / 0.2)
		for i in steps:
			_wets(was.lerp(_front, (i + 1.0) / steps), 0.50)
		_runs = move_toward(_runs, 1.0, dt * 4.0)
		_hiss -= dt
		if _hiss <= 0.0:
			_hiss = randf_range(0.35, 0.55)
			sound("water", 0.20, randf_range(1.25, 1.6))
			game.buzz(0.05)
	else:
		_idle += dt
		_runs = move_toward(_runs, 0.0, dt * 1.2)
		if _holds and _to.distance_to(from) > REACH + 0.4:  # Pulling at the end of it.
			_far += dt
			if _far > 0.7 and not _said.has("far"):
				_said.far = true
				say(words.far, 6.0)
		if not _holds and _idle > 2.2 and _front != from:  # It has all sunk in, and the next comes from the hollow again.
			_front = from
			_to = from
	if _at() < 4 and _front.distance_to(HOLLOWS[_at()]) < FINDS:
		_fills(_at())


func _fills(i: int) -> void:
	kept().at = i + 1
	game.sim.dirty = true
	_front = HOLLOWS[i]
	_to = _front
	_holds = false
	_far = 0.0
	_keep_way(i)
	_wets(HOLLOWS[i], 1.0)
	sound("pour", 0.5, 1.1)
	sound("bubbles", 0.35, 1.2)
	game.buzz(0.3)
	game.sound.effect("note", pow(2.0, (NOTES[i] - 5) / 12.0), 0.30)
	say(words.hollows[i], 7.0)
	if i < 3:
		_walk_to(HOLLOWS[i])
	else:
		_opens()


## Whoever is looking for them goes along beside.
func _walk_to(p: Vector2) -> void:
	game.walker.go([_beside(p)] as Array[Vector2i], false, func() -> void:
		var way := p - Vector2(game.person.position.x, game.person.position.z)
		game.person.rotation.y = atan2(way.x, way.y))


## Where to stand to look at the next of them.
func stands_at() -> Vector2i:
	return _beside(_spring())


## Whether anybody on this tile would cover those that can be seen now.
func is_on_them(tile: Vector2i) -> bool:
	if beach == null or game.shore != beach or not _shows or is_open():
		return false
	if not _legs.has(tile):  # The first of the four ways each of them went that comes over this tile, once worked out.
		var there := Vector2(beach.at(tile).x, beach.at(tile).z)
		var over := range(4).filter(func(i: int) -> bool:
			return minf(curve(BOOTS[i]).get_closest_point(there).distance_to(there), curve(CLAWS[i]).get_closest_point(there).distance_to(there)) < 0.75)
		_legs[tile] = 4 if over.is_empty() else over[0]
	return _legs[tile] <= mini(_at(), 3)


## The nearest place to stand that is next to them and not on them.
func _beside(p: Vector2) -> Vector2i:
	var best := Vector2i(floori(p.x + 8.95), floori(p.y + 8.0))
	var least := INF
	for x in 16:
		for y in 16:
			var t := Vector2i(x, y)
			if not beach.can_walk(t):
				continue
			var there := Vector2(beach.at(t).x, beach.at(t).z)
			var gap := there.distance_to(p)
			for i in 4:
				if curve(BOOTS[i]).get_closest_point(there).distance_to(there) < 0.85 or curve(CLAWS[i]).get_closest_point(there).distance_to(there) < 0.7:
					gap += 4.0
			if gap < least:
				least = gap
				best = t
	return best


# --- The sand gives way -------------------------------------------------------------------------------------------------


func _opens() -> void:
	_busy = true
	kept().open = true  # Whatever calls them away now, it will be open when they are back.
	game.sim.mark_seen("hut_open")
	game.sim.dirty = true
	_run += 1
	var run := _run
	game.walker.go([HutModels.BY_HATCH + Vector2i(1, 1)] as Array[Vector2i], false, func() -> void:
		game.person.rotation.y = PI)
	await pause(1.8)
	if run != _run:
		return
	for i in 3:  # It goes down somewhere.
		sound("bubble", 0.6, 1.0 - 0.14 * i)
		game.buzz(0.15)
		await pause(0.42)
		if run != _run:
			return
	look_from = {"at": beach.global_transform * (HutModels.HUT + Vector3(0, 0.55, 0.6)), "yaw": 0.12, "pitch": 0.52, "distance": 8.6, "fov": 48.0, "lift": 0.0}
	await pause(1.0)
	if run != _run:
		return
	game.sound.play("rumble")
	sound("scoop", 0.35, 0.6)
	game.buzz(0.55)
	var t := 0.0
	var seconds := 0.5 if game.view.still else 3.0
	while t < 1.0:
		await get_tree().process_frame
		if run != _run:
			return
		var was := t
		t = minf(1.0, t + get_process_delta_time() / seconds)
		_slid = smoothstep(0.0, 1.0, t)
		_settle_mound()
		if not game.view.still and int(t * 6.0) != int(was * 6.0):
			game.hands.puff(beach.global_transform * (HutModels.HUT + Vector3(randf_range(-1.1, 1.1), 0.3, 1.2)), 0.9)
			sound("scoop", 0.35, randf_range(0.7, 0.95))
	_slid = 1.0
	_settle_mound()
	sound("creak", 0.7, 0.9)
	sound("knock", 0.6, 0.8)
	game.sound.play("found")
	game.save()
	say(words.open, 6.5)
	await pause(3.2)
	if run != _run:
		return
	_busy = false
	leave()


## Somebody has left the stove in.
func _smokes(dt: float) -> void:
	_smoke -= dt
	if _smoke <= 0.0 and game.mode == game.Mode.SHORE:
		_smoke = 2.8
		game.hands.puff(beach.global_transform * (HutModels.HUT + HutModels.PIPE_TOP), 0.45)


# --- Beginning and ending -----------------------------------------------------------------------------------------------


func idea() -> Dictionary:
	if beach == null or game.shore != beach or not is_out() or is_open():
		return {}
	return {"say": words.nipper, "at": _on_beach(_spring())}


func _on_beach(p: Vector2, up := 0.0) -> Vector3:
	return beach.global_transform * Vector3(p.x, maxf(0.06, Ground.height(PLACE, p.x, p.y)) + up, p.y)


func _points() -> Array:
	if beach == null or game.shore != beach or game.sim.walked_in == "middle":  # From up there it is hidden, or a dot.
		return []
	if is_open():
		return [_door(), beach.global_transform * (HutModels.HUT + HutModels.PIPE_TOP)]
	if not is_out():
		return []
	var out := [_on_beach(_spring()), _on_beach(START)]
	for i in mini(_at() + 1, 4):  # Any of them that can be seen, and the wet sand they are in.
		var c := curve(BOOTS[i])
		var along := 0.0
		while along < (c.get_baked_length() if i < _at() else LAP):
			out.append(_on_beach(c.sample_baked(along)))
			along += 0.4
	return out


func _door() -> Vector3:
	return beach.global_transform * (HutModels.HUT + HutModels.HATCH)


func gap_ashore(at: Vector2) -> float:
	return _points().reduce(func(least: float, p: Vector3) -> float: return minf(least, game.screen_gap(p, at)), INF)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.2:
		return false
	game.sound.play("step")
	if is_open():
		if not _busy:
			game.view.reframe("hut")
			game.walker.go([HutModels.BY_HATCH] as Array[Vector2i], false, func() -> void:
				if game.shore == beach and game.walker.tile == HutModels.BY_HATCH:
					_go_in())
		return true
	var beside := _beside(_spring())
	game.walker.go([beside] as Array[Vector2i], not beach.can_walk(beside), func() -> void:
		if may_begin(beach):
			start())
	return true


func _go_in() -> void:
	if game.together.party:
		game.stories.say("company", 4.0)
	else:
		game.pastimes.named("hut").enter(beach)


func began() -> void:
	if not _shows:
		_lay_out()
	_for = 0.0
	_idle = 0.0
	_far = 0.0
	_holds = false
	_front = _spring()
	_to = _front
	_look = _spring() + Vector2(0, -0.9)
	look_from = VIEW.duplicate()
	look_from.at = func() -> Vector3: return beach.global_transform * Vector3(_look.x, 0.2, _look.y)
	game.sim.mark_seen("prints")
	if not _said.has("first"):
		_said.first = true
		say(words.first if _at() == 0 else words.again, 6.5)


func ended() -> void:
	_run += 1
	_holds = false
	if _busy:  # Called away in the middle of it.
		_busy = false
		_slid = 1.0
		_settle_mound()
	_runs = 0.0
	if game.walker.is_walking():
		game.walker.stop()
	game.person.action = ""
	_shows_hut = is_open()


## The way the next few prints go.
func trail() -> Dictionary:
	if _busy or _for < 1.0 or _at() > 3:
		return {}
	var c := curve(BOOTS[_at()])
	var path := PackedVector2Array()
	for i in 13:
		var at := _on_beach(c.sample_baked(1.5 * i / 12.0))
		if game.view.is_position_behind(at):
			return {}
		path.append(game.view.unproject_position(at))
	return {"id": "prints", "path": path, "any": true}


func next_step() -> Dictionary:
	return step_of("pull") if not _busy and _at() < 4 else {}


func touched(event: InputEvent) -> void:
	if _busy or _for < 0.4:
		return
	if event is InputEventScreenTouch and not event.pressed:
		if event.canceled:
			_to = _front
		_holds = false
		return
	var view: View = game.view
	var inv := beach.global_transform.affine_inverse()
	var o := inv * view.project_ray_origin(event.position)
	var d := inv.basis * view.project_ray_normal(event.position)
	if d.y > -0.02:
		return
	var p := o + d * ((0.2 - o.y) / d.y)
	if event is InputEventScreenTouch:
		_holds = true
		_far = 0.0
	if _holds:
		_to = Vector2(p.x, p.z).clamp(RECT.position + Vector2.ONE * 0.4, RECT.end - Vector2.ONE * 0.4)


## Stands them beside the hatch, for the way back out of it.
func out_of_the_hatch() -> void:
	game.walker.enter(HutModels.BY_HATCH, beach.at, beach.can_walk)
	game.person.rotation.y = 0.0
	_shows_hut = true
