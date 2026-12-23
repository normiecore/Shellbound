class_name GoingBy
extends Node
## Those that only go by: swans in a line, an albatross low over the water, a whale shark under its own fin. One lot at a time,
## well away from the player, across the part of the picture that is sky or sea. Nothing is asked of anybody. What is said when
## one is noticed is in play/wildlife.gd, and who can pass, when and how is under "passes" in data/wildlife.json.

const FIRST := Vector2(45.0, 80.0)  ## Quiet seconds before the first of a visit.
const NEXT := Vector2(150.0, 280.0)
const SEEN_FOR := 1.5

var game: Node
var id := ""  ## Who is passing, or "".
var kind := 0
var _r := RandomNumberGenerator.new()
var _ones: Array[Animal] = []
var _places := PackedVector3Array()  ## Each one's place in the group.
var _how := {}
var _t := 0.0
var _secs := 1.0
var _middle := Vector3.ZERO
var _along := Vector3.ZERO
var _half := 20.0
var _wait := 60.0
var _seen := 0.0
var _told := false
var _under: ShaderMaterial


func _init(main: Node) -> void:
	game = main
	_r.seed = randi()  # Not randomize(), so that a test goes the same way each time.


func begin() -> void:
	end()
	_wait = _r.randf_range(FIRST.x, FIRST.y)


func end() -> void:
	for one in _ones:
		one.queue_free()
	_ones.clear()
	id = ""


func step(dt: float) -> void:
	if id != "":
		_run(dt)
		return
	if not _is_calm():
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = _r.randf_range(NEXT.x, NEXT.y) if pass_by() else 20.0


func _is_calm() -> bool:
	return game.mode in [game.Mode.HOME, game.Mode.SHORE, game.Mode.LOOKING] and game.sim.seen("water") and not game.hud.is_open() and not game.postcards.is_open() \
			and not game.is_coming_in() and game.tides._t < 0.0 and game.stories.inside < 0 and not game.together.away.on() and not game.sim.is_first_visit()


## Whoever could pass just now, in the light as it is: all of them, or only those of the "sky" or the "sea", or one by name.
func able(which := "") -> Array:
	var light: String = game.light_now()
	var weather: String = game.wildlife.weather()
	return Wildlife.all().values().filter(func(a: Dictionary) -> bool:
		if not a.has("passes") or which != "" and which not in [a.id, a.passes.where] or Animal.code(a.id) == null:
			return false
		return (not a.passes.has("light") or light in a.passes.light) and (not a.passes.has("weather") or weather in a.passes.weather))


## Sends somebody by. Returns false if nobody can be seen from here just now.
func pass_by(which := "") -> bool:
	if id != "":
		return false
	var can := able(which)
	while not can.is_empty():
		var total := 0.0
		var weight := func(a: Dictionary) -> float: return Wildlife.OFTEN[a.often] * (1.0 if Wildlife.has_met(game.sim, a.id) else 2.0)
		for a: Dictionary in can:
			total += weight.call(a)
		var at := _r.randf() * total
		var who: Dictionary = can[-1]
		for a: Dictionary in can:
			at -= weight.call(a)
			if at <= 0.0:
				who = a
				break
		if _find_way(who.passes):
			_begin(who)
			return true
		can.erase(who)
	return false


## A straight way across what the player sees now: some way up the picture for the sky, and on open water for the sea.
func _find_way(how: Dictionary) -> bool:
	var view: Camera3D = game.view
	var size := view.get_viewport().get_visible_rect().size
	var flat := Vector3(view.global_basis.x.x, 0, view.global_basis.x.z).normalized()
	_along = flat * (1.0 if _r.randf() < 0.5 else -1.0)
	var eye := view.global_position
	if how.where == "sky":
		var ray := view.project_ray_normal(Vector2(size.x * 0.5, size.y * _r.randf_range(0.14, 0.24)))
		_middle = eye + ray * float(how.get("far", 34.0))
		_middle.y = maxf(_middle.y, float(how.get("low", 5.0)))
		_half = float(how.get("far", 34.0)) * 0.62 + 6.0
		return _is_open_sky() and (view.is_position_in_frustum(_middle) or _middle.y <= float(how.get("low", 5.0)))
	for high: float in [0.24, 0.18, 0.30, 0.36, 0.42]:
		var ray := view.project_ray_normal(Vector2(size.x * 0.5, size.y * high))
		if ray.y > -0.01:
			continue
		var there := eye - ray * (eye.y / ray.y)
		var far := there.distance_to(eye)
		if far < 24.0 or far > 95.0:
			continue
		_middle = Vector3(there.x, 0, there.z)
		_half = far * 0.45 + 4.0
		if _is_open_water():
			return true
	return false


## Goes higher where hills are in the way. The giant crab is not flown through.
func _is_open_sky() -> bool:
	var ways := range(21).map(func(i: int) -> Vector3: return _middle + _along * lerpf(-_half, _half, i / 20.0))
	for p: Vector3 in ways:
		_middle.y = maxf(_middle.y, game.island.height(p.x, p.z) + 2.5)
	return _middle.y > 24.0 or ways.all(func(p: Vector3) -> bool: return Vector2(p.x - game.crab.position.x, p.z - game.crab.position.z).length() > 9.0)


func _is_open_water() -> bool:
	for i in 11:
		var p := _middle + _along * lerpf(-_half, _half, i / 10.0)
		if game.island.height(p.x, p.z) > -0.4 or Vector2(p.x - game.crab.position.x, p.z - game.crab.position.z).length() < 15.0:
			return false
	return true


func _begin(who: Dictionary) -> void:
	_how = who.passes
	id = who.id
	kind = Wildlife._kind(game.sim, id, _r)
	_t = 0.0
	_seen = 0.0
	_told = false
	_secs = _half * 2.0 / float(_how.get("speed", 4.0))
	var many := _r.randi_range(int(_how.get("least", 1)), int(_how.get("most", 1)))
	var gap := float(_how.get("gap", 1.6))
	_places.clear()
	for i in many:
		var side := 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
		var row := ceilf(i / 2.0)
		match _how.get("shape", "loose"):
			"vee":
				_places.append(Vector3(side * row * gap, 0.12 * row, -row * gap * 0.9))
			"line":
				_places.append(Vector3(0.2 * sin(i * 2.1), 0.15 * sin(i * 1.3), -i * gap))
			_:
				_places.append(Vector3(side * (row * gap + _r.randf_range(0, gap * 0.5)), _r.randf_range(-0.4, 0.4) * gap, -_r.randf_range(0.2, 1.0) * row * gap))
	for i in many:
		var one := Animal.make(game.look, id, kind if i == 0 or not _how.get("mixed", false) else _r.randi_range(0, Animal.kinds(id).size() - 1))
		game.add_child(one)
		one.scale = Vector3.ONE * float(_how.get("size", 2.0))
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.layers = 2
		if _how.where == "sea":
			one.material_override = _paint()
		one.play("fly" if _how.where == "sky" else "swim")
		_ones.append(one)
	_run(0.0)
	if not Wildlife.has_met(game.sim, id) and game.ideas_on and game.hud.toast_text() == "":
		var lines: Array = Wildlife._data.words["look_" + _how.where]
		game.nipper.later(lines[hash(id) % lines.size()])


func _paint() -> ShaderMaterial:
	if _under == null:
		_under = ShaderMaterial.new()
		_under.shader = load("res://look/shaders/under.gdshader")
		_under.set_shader_parameter("level", 0.0)
	return _under


func _run(dt: float) -> void:
	_t += dt
	var k := _t / _secs
	if k >= 1.0:
		end()
		return
	var ahead := Basis(Vector3.UP.cross(_along).normalized(), Vector3.UP, _along)  # x is to its left, and z is the way it goes.
	var at := _middle + _along * lerpf(-_half, _half, k)
	var view: Camera3D = game.view
	var on_show := false
	for i in _ones.size():
		var one := _ones[i]
		var was := one.position
		var p := at + ahead * _places[i]
		p.y += 0.5 * sin(_t * 0.4 + i) if _how.where == "sky" else -float(_how.get("deep", 0.1))
		var lift := 0.0
		if _how.has("leap"):  # Out of the water and in again, one after another.
			var beat := fposmod(_t * 0.17 + i * 0.23, 1.0) / 0.22
			if beat < 1.0:
				lift = Animal.arc(beat)
				p.y += lift * float(_how.leap)
		one.position = p
		var pitch := 0.0
		if dt > 0.0 and _how.has("leap"):
			pitch = clampf(atan2(p.y - was.y, Vector2(p.x - was.x, p.z - was.z).length()), -1.0, 1.0)
		one.basis = (ahead * Basis(Vector3.RIGHT, -pitch)).scaled_local(Vector3.ONE * float(_how.get("size", 2.0)))
		if _how.get("shows", true) and i == 0:
			var act: String = "fly" if _how.where == "sky" else "swim"
			one.play("habit" if fposmod(_t, 13.0) > 7.0 else act)
		if view.is_position_in_frustum(p):
			on_show = true
			one.step(dt, dt * float(_how.get("speed", 4.0)) / float(_how.get("size", 2.0)))
	_seen = _seen + dt if on_show and not game.hud.is_open() else 0.0
	if _seen > SEEN_FOR and not _told:
		_told = game.wildlife.saw(id, kind)
		if _told:
			game.wildlife.call_from(id, _middle, 0.5)


func tap(at: Vector2) -> bool:
	for one in _ones:
		if game.view.is_position_in_frustum(one.position) and game.screen_gap(one.position, at) < game.REACH:
			_told = true
			game.wildlife.tell(id, kind)
			return true
	return false
