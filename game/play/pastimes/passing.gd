extends Pastime
## What the world does while somebody rests: a sail along the horizon, a whale's breath, paper lights on the tide, and
## bubbles from the giant crab. One small wordless thing at a time, two at most, chosen by the light and by what the view
## shows. None of it is ever mentioned. Each exists only while it goes by, and all of it moves by dt.
##
## Everything now going by is in _now, as a Dictionary: kind, t (seconds so far), all (seconds it lasts) and its nodes.
## For each kind there is a _begin_<kind>(p), which returns whether the view has a place for it, and a _run_<kind>(p, dt).

const WAIT := [20.0, 44.0]  ## Seconds from the start of one to the start of the next.
const BLOW := [150.0, 280.0]  ## And between chains of bubbles.
const AT_ONCE := 2
const AWAKE_BLOW := 14.0  ## Someone standing about without a touch this long is shown bubbles, too.
const CLIMB := [12, 14, 16, 19, 21, 24, 26, 28, 31]  ## Semitones: one bubble after another goes up the scale.
const IN_A_ROW := 7.0
const DROPS := 34
const FLIES := 14
## How likely each is, by light. What the view has no place for is passed over.
const KINDS := {
	"dawn": {"sail": 3, "whale": 2, "fish": 3, "bottle": 2, "petals": 2, "sparkle": 4},
	"day": {"sail": 3, "whale": 2, "fish": 3, "bottle": 2, "petals": 2, "cloud": 3},
	"dusk": {"sail": 3, "whale": 2, "fish": 2, "bottle": 2, "petals": 2, "sparkle": 5},
	"night": {"lanterns": 4, "star": 4, "jellies": 3, "whale": 1, "petals": 1},
}
const LARGE := ["lanterns", "jellies", "whale"]  ## One of these at a time is enough for a phone to draw.
const FLIGHTS := ["petals", "fish", "star"]  ## Left out for whoever wants less movement.
const ALL := {"sail": 90.0, "whale": 31.0, "fish": 15.0, "bottle": 80.0, "lanterns": 90.0, "star": 6.0, "petals": 17.0, "cloud": 40.0, "sparkle": 42.0, "jellies": 48.0,
	"bubbles": 60.0}

const CALF := 0.45  ## How large a young whale is beside its mother.
const ROAM := [70.0, 150.0]  ## Seconds until a whale goes by somebody who isn't resting, in their season. Once a visit.

var _now: Array[Dictionary] = []
var _lately: Array[String] = []
var _wait := 9.0
var _blow := 40.0
var _roam := 100.0
var _row := 0  ## Bubbles popped one after another.
var _row_for := 0.0
var _drops: MultiMeshInstance3D
var _drop := []  ## Each drop on its way: [where, how it moves, size, age].
var _flies: MultiMeshInstance3D
var _fly: Array[float] = []  ## How far each firefly has come, 0 to 1.
var _time := 0.0
var _flat: ShaderMaterial  ## Paint for the small bright things.
var _facing: ShaderMaterial  ## The same, turned to the eye.
var _glass: ShaderMaterial
var _paper: ShaderMaterial
var _shade: StandardMaterial3D


func begin() -> void:
	clear()
	_wait = 9.0
	_blow = randf_range(35.0, 70.0)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(int(game.clock.now()))
	_roam = luck.randf_range(ROAM[0], ROAM[1])


## Takes everything away at once.
func clear() -> void:
	for p in _now:
		_free(p)
	_now.clear()
	_drop.clear()
	for each: Variant in [_drops, _flies]:
		if is_instance_valid(each):
			each.queue_free()
	_drops = null
	_flies = null
	_fly.clear()


## Nothing hangs in the air over somebody else's home.
func _process(_dt: float) -> void:
	if not _now.is_empty() and game.together.away.on():
		clear()


## Calls one up now, whatever the hour. Returns whether the view had a place for it.
func passing(kind: String) -> bool:
	return _start(kind)


## The kinds now going by.
func going() -> Array[String]:
	var out: Array[String] = []
	for p in _now:
		out.append(p.kind)
	return out


func step(dt: float) -> void:
	var rests: bool = game.quiet.resting()
	_roams(dt, rests)
	if not rests and _now.is_empty() and _drop.is_empty() and _fly.is_empty() and game.travel.untouched < AWAKE_BLOW:
		return
	_time += dt
	_row_for -= dt
	if _row_for <= 0.0:
		_row = 0
	for p in _now.duplicate():
		p.t += dt
		call("_run_" + p.kind, p, dt)
		if p.t >= p.all - 8.0 and _lingers(p):
			p.all += 9.0
		if p.t >= p.all:
			_now.erase(p)
			_free(p)
	_fall(dt)
	_gather(dt, rests)
	_choose(dt, rests)


# --- What comes next --------------------------------------------------------------------------------------------------


func _choose(dt: float, rests: bool) -> void:
	if not rests and not _stands_about():
		return
	_blow -= dt
	if rests:
		_wait -= dt
	if _now.size() >= AT_ONCE or game._whale_t >= 0.0 or game.tides._t >= 0.0:
		return
	if _blow <= 0.0 and game.view.settled() and "bubbles" not in going():
		_blow = randf_range(BLOW[0], BLOW[1]) if _start("bubbles") else 6.0
		_wait = maxf(_wait, 12.0)
	elif rests and _wait <= 0.0 and game.view.settled():
		_wait = randf_range(WAIT[0], WAIT[1]) if _start(_pick()) else 2.5


## In their season a whale goes by whoever is up and about, too, on the open water they happen to be facing.
func _roams(dt: float, rests: bool) -> void:
	if _roam <= 0.0 or rests or game.mode not in [game.Mode.HOME, game.Mode.SHORE, game.Mode.LOOKING] or Season.within(game.clock.now(), Season.WHALES) < 0.3 \
			or game.sim.is_first_visit() or game.quiet._busy() or game._whale_t >= 0.0 or game.tides._t >= 0.0 or not _now.is_empty():
		return
	_roam -= dt
	if _roam <= 0.0 and not _start("whale"):
		_roam = 6.0


## Standing in the garden with nothing in hand and nothing to read.
func _stands_about() -> bool:
	return game.mode == game.Mode.HOME and game.travel.untouched > AWAKE_BLOW and int(game.sim.state.visit.number) >= 2 and not game.quiet._busy() and not game.pastimes.is_on()


func _pick() -> String:
	var ways: Dictionary = KINDS[game.light_now()]
	var bag: Array[String] = []
	for kind: String in ways:
		if kind in _lately or kind in going() or kind in LARGE and _is_full() or game.view.still and kind in FLIGHTS:
			continue
		for i: int in (_whales() if kind == "whale" else ways[kind]):
			bag.append(kind)
	bag.shuffle()
	game.quiet.views._measure()
	for kind in bag:
		if _has_place(kind):
			return kind
	# Better one seen lately than nothing at all.
	for kind in _lately:
		if ways.has(kind) and kind not in going() and not (kind in LARGE and _is_full()) and _has_place(kind):
			return kind
	return ""


## They are on their way past from June to November, and one or another is late at any time of the year.
func _whales() -> int:
	return 1 + roundi(7.0 * Season.within(game.clock.now(), Season.WHALES))


func _is_full() -> bool:
	return going().any(func(k: String) -> bool: return k in LARGE)


## A quick look before anything is made: most kinds need water in the picture.
func _has_place(kind: String) -> bool:
	return _place(kind).size() > 0


func _place(kind: String) -> Dictionary:
	match kind:
		"sail": return _sea_spot(200.0, 300.0, 26.0, 5.0)
		"whale": return _sea_spot(62.0, 125.0, 15.0)
		"fish": return _sea_spot(24.0, 55.0, 8.0)
		"bottle": return _sea_spot(13.0, 42.0, 3.0)
		"lanterns": return _sea_spot(42.0, 85.0, 14.0)
		"sparkle": return _sun_path()
		"star": return _sky_spot()
		"petals": return {"ok": true} if game.view.focus_distance < 16.0 and not game.view.still else {}
		"cloud": return {"ok": true} if game.view.focus_distance < 90.0 and game.look.night < 0.1 else {}
		"jellies":
			var at := Vector3(game.crab.position.x, 0, game.crab.position.z)
			for i in 6:
				var a := i * TAU / 6.0
				if _in_picture(at + Vector3(cos(a), 0, sin(a)) * 9.0) and _seen(at + Vector3(cos(a), 0.1, sin(a)) * 9.0):
					return {"at": at}
			return {}
		"bubbles": return {"ok": true} if game.shore == null and not game.crab_is_moving() or game.shore != null else {}
	return {}


func _start(kind: String) -> bool:
	if kind == "" or kind in going() or not ALL.has(kind):
		return false
	game.quiet.views._measure()
	var place := _place(kind)
	if place.is_empty():
		return false
	var p := {"kind": kind, "t": 0.0, "all": ALL[kind], "nodes": [], "more": 0, "seed": randf()}
	p.merge(place)
	call("_begin_" + kind, p)
	call("_run_" + kind, p, 0.0)
	_now.append(p)
	if kind != "bubbles":
		_lately.append(kind)
		if _lately.size() > 2:
			_lately.pop_front()
	return true


## What is still in the picture when its time is up goes on a little, so that nothing ends under somebody's eyes.
func _lingers(p: Dictionary) -> bool:
	if p.kind not in ["sail", "bottle", "lanterns"] or p.more >= 4 or not _in_picture(p.at):
		return false
	p.more += 1
	return true


# --- What the view shows ----------------------------------------------------------------------------------------------


func _screen() -> Vector2:
	return Vector2(game.look.stage.size_2d_override)


func _in_picture(at: Vector3, edge := 0.0) -> bool:
	if game.view.is_position_behind(at):
		return false
	var size := _screen()
	return Rect2(Vector2.ZERO, size).grow(edge).has_point(game.view.unproject_position(at))


## Whether nothing solid stands between the eye and that point: garden, crab or land.
func _seen(at: Vector3) -> bool:
	var eye: Vector3 = game.view.global_position
	var views: QuietViews = game.quiet.views
	for i in views._boxes.size():
		var a := views._into[i] * eye
		if not views._boxes[i].has_point(a) and views._boxes[i].intersects_segment(a, views._into[i] * at):
			return false
	var into: Transform3D = game.home.global_transform.affine_inverse()
	for box: AABB in [AABB(Vector3(-3.6, 4.0, -7.6), Vector3(7.2, 5.6, 12.0)), AABB(Vector3(-2.6, 2.6, 4.0), Vector3(5.2, 5.4, 4.6))]:  # Its body and its head.
		if box.intersects_segment(into * eye, into * at):
			return false
	var body: Vector3 = game.person.global_position + Vector3(0, 0.95, 0)
	if Geometry3D.get_closest_point_to_segment(body, eye, at).distance_to(body) < 1.15:
		return false
	for i in range(1, 22):
		var q := eye.lerp(at, i / 22.0)
		if q.y < game.island.height(q.x, q.z) - 0.1:
			return false
	if game.shore:
		for i in range(1, 12):
			var q := eye + (at - eye).limit_length(24.0) * (i / 12.0)
			if q.y < views._ground(q):
				return false
	return true


## Open water somewhere in the picture between so near and so far: where, and which way is along the picture.
func _sea_spot(near: float, far: float, room: float, high := 0.6) -> Dictionary:
	var view: View = game.view
	var size := _screen()
	for i in 22:
		var ray := view.project_ray_normal(Vector2(size.x * randf_range(0.28, 0.72), size.y * 0.5))
		var way := Vector3(ray.x, 0, ray.z).normalized()
		var eye := view.global_position
		var far_off := randf_range(near, far)
		var at := Vector3(eye.x, 0, eye.z) + way * far_off
		var on := view.unproject_position(at)
		if view.is_position_behind(at) or on.y > size.y * 0.90 or on.y < size.y * 0.05:
			continue
		var along := Vector3(way.z, 0, -way.x)
		if not _is_sea(at) or not _is_sea(at + along * room) or not _is_sea(at - along * room) or not _seen(at + Vector3(0, high, 0)):
			continue
		if near < 100.0 and not (_seen(at + along * room * 0.5 + Vector3(0, high, 0)) and _seen(at - along * room * 0.5 + Vector3(0, high, 0))):
			continue
		# With the way the view wanders round, so that it stays in the picture longer.
		return {"at": at, "along": along * (signf(_pan()) if _pan() != 0.0 else (1.0 if randf() < 0.5 else -1.0)), "far": far_off, "away": way}
	return {}


## How fast the resting view turns by itself, in radians a second.
func _pan() -> float:
	return float(game.quiet._view.get("drift", 0.0)) if game.quiet.resting() and not game.view.still else 0.0


func _is_sea(at: Vector3) -> bool:
	var crab: Vector3 = game.crab.position
	return game.island.height(at.x, at.z) < -1.2 and Vector2(at.x - crab.x, at.z - crab.z).length() > 16.0


## Half the width of the picture so far away.
func _half(far_off: float) -> float:
	var size := _screen()
	return far_off * tan(deg_to_rad(game.view.fov) * 0.5) * size.x / size.y


func _sky_spot() -> Dictionary:
	var view: View = game.view
	var size := _screen()
	for i in 14:
		var ray := view.project_ray_normal(Vector2(size.x * randf_range(0.15, 0.85), size.y * randf_range(0.06, 0.24)))
		if ray.y > 0.10 and _seen(view.global_position + ray * 180.0):
			return {"at": view.global_position + ray * 420.0, "ray": ray}
	return {}


## The sea under a low sun, when the sun stands in the picture.
func _sun_path() -> Dictionary:
	var view: View = game.view
	var yaw: float = game.look.sun_yaw
	var way := Vector3(sin(yaw), 0, cos(yaw))
	var ahead := -view.global_basis.z
	if absf(wrapf(atan2(ahead.x, ahead.z) - yaw, -PI, PI)) > 0.30:
		return {}
	var eye := Vector3(view.global_position.x, 0, view.global_position.z)
	for far_off: float in [60.0, 110.0, 170.0]:
		var at := eye + way * far_off
		if _is_sea(at) and _seen(at + Vector3(0, 0.3, 0)):
			return {"at": at, "away": way, "along": Vector3(way.z, 0, -way.x), "eye": eye}
	return {}


# --- Making them ------------------------------------------------------------------------------------------------------


func _free(p: Dictionary) -> void:
	if p.kind == "jellies":
		game.tides.sea_glow = Vector3.ZERO
	for node: Node in p.nodes:
		if is_instance_valid(node):
			node.queue_free()


func _paint_flat(faces := false) -> ShaderMaterial:
	if _flat == null:
		_flat = ShaderMaterial.new()
		_flat.shader = load("res://look/shaders/passing.gdshader")
		_facing = _flat.duplicate()
		_facing.set_shader_parameter("faces", 1.0)
	return _facing if faces else _flat


## One thing with the game's own paint. It is far off, so it is lit without shadows.
func _one(p: Dictionary, mesh: Mesh) -> MeshInstance3D:
	var node: MeshInstance3D = game.look.put_mesh(mesh, game, Vector3.ZERO, false)
	game.look.set_far(node)
	p.nodes.append(node)
	return node


## Many of the same drawn at once.
func _many(mesh: Mesh, count: int, paint: Material, colors := false, own := false) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = colors
	many.use_custom_data = own
	many.mesh = mesh
	many.instance_count = count
	for i in count:
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = AABB(Vector3(-600, -60, -600), Vector3(1200, 500, 1200))
	game.look.set_far(node)
	game.add_child(node)
	return node


static func _none() -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -50, 0))


static func _sized(size: float, at: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), at)


# --- Far off ----------------------------------------------------------------------------------------------------------


func _begin_sail(p: Dictionary) -> void:
	var boat := _one(p, PassingModels.find("sail"))
	p.half = _half(p.far) + 9.0
	p.all = clampf(p.half * 2.0 / 1.45, 62.0, 118.0)
	p.middle = p.at
	# The picture itself moves along the horizon, often faster than so distant a boat. Then the boat is the one that is
	# overtaken, and it comes in at the side the view turns towards.
	var sweep := absf(_pan()) * float(p.far)
	p.pace = p.half * 2.0 / p.all
	var falls_behind: bool = sweep - p.pace > 0.6
	p.from = p.half if falls_behind else -p.half
	p.pace = sweep - p.pace if falls_behind else sweep + p.pace
	boat.scale = Vector3.ONE * 1.25


func _run_sail(p: Dictionary, _dt: float) -> void:
	var boat: MeshInstance3D = p.nodes[0]
	p.at = p.middle + p.along * (p.pace * p.t + p.from)
	# Over the swell: the bow lifts, and the whole boat leans a little away from the wind.
	boat.position = p.at + Vector3(0, 0.12 * sin(p.t * 0.9), 0)
	boat.rotation = Vector3(0.05 + 0.025 * sin(p.t * 0.7), atan2(-p.along.z, p.along.x), 0.03 * sin(p.t * 0.9 + 0.8))


## Two breaths, then the long dark back rolls through the water and the flukes go down after it.
func _begin_whale(p: Dictionary) -> void:
	_one(p, PassingModels.find("whale"))
	if Season.has_calves(game.clock.now()):
		_one(p, PassingModels.find("whale")).scale = Vector3.ONE * CALF
	p.go = (p.along + p.away * randf_range(-0.35, 0.35)).normalized()
	p.at -= p.go * 17.0 - p.along * absf(_pan()) * p.far * 20.0  # The long roll at the end comes in the middle.
	p.blown = 0


func _run_whale(p: Dictionary, dt: float) -> void:
	var back: MeshInstance3D = p.nodes[0]
	var t: float = p.t
	p.at += p.go * 1.15 * dt
	var up := maxf(smoothstep(0.5, 3.4, t) * (1.0 - smoothstep(6.0, 9.0, t)), smoothstep(11.0, 13.6, t) * (1.0 - smoothstep(16.0, 18.6, t)))
	var turn := 0.34 + 0.10 * sin(t * 0.8)
	var last := clampf((t - 19.0) / 11.0, 0.0, 1.0)
	if last > 0.0:
		up = smoothstep(0.0, 0.16, last) * (1.0 - smoothstep(0.90, 1.0, last)) * 1.12
		turn = lerpf(0.05, 2.45, smoothstep(0.0, 1.0, last) * 0.55 + last * 0.45)
	back.visible = up > 0.0
	back.transform = Transform3D(Basis(Vector3.UP, atan2(p.go.x, p.go.z)) * Basis(Vector3.RIGHT, turn), p.at + Vector3(0, -PassingModels.BEND - 1.9 + 2.7 * up, 0))
	if p.nodes.size() > 1:  # Its young one, close by on the near side and doing the same a little smaller.
		p.nodes[1].visible = up > 0.0
		p.nodes[1].transform = Transform3D(back.transform.basis.scaled(Vector3.ONE * CALF), p.at + p.go * 2.0 - p.away * 6.5 + Vector3(0, (-PassingModels.BEND - 1.9 + 2.7 * up) * CALF, 0))
	if p.blown < 2 and t > [3.2, 13.4][p.blown]:
		p.blown += 1
		game.sound.effect("whale", 1.0, 0.10)
		game.sound.effect("water", 0.55, 0.16)
		p.spout = 1.5
	if p.get("spout", 0.0) > 0.0:  # It goes up in a column and falls open at the top.
		p.spout -= dt
		p.due = p.get("due", 0.0) + dt * 20.0
		while p.due > 1.0:
			p.due -= 1.0
			var a := randf() * TAU
			_toss(p.at + p.go * 0.6 + Vector3(0, 0.9, 0), Vector3(cos(a) * 0.75, randf_range(6.4, 8.6) * (0.55 + 0.45 * p.spout), sin(a) * 0.75), randf_range(0.26, 0.52), 0.0, 5.2)


# --- On the water nearby ----------------------------------------------------------------------------------------------


## Eight in a ring, each up and over after the one before it, three times round.
func _begin_fish(p: Dictionary) -> void:
	p.nodes.append(_many(PassingModels.find("fish"), 8, game.look.paint, true))
	for i in 8:
		p.nodes[0].multimesh.set_instance_color(i, PassingModels.FISH[i % 3])
	p.size = clampf(p.far * 0.046, 1.3, 2.5)
	p.wet = [false, false, false, false, false, false, false, false]


func _run_fish(p: Dictionary, _dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	var size: float = p.size
	for i in 8:
		var beat: float = p.t - 0.6 - i * 0.30
		var round_ := floorf(beat / 4.1)
		var k := (beat - round_ * 4.1) / 1.25
		var out := beat > 0.0 and round_ < 3.0 and k < 1.0
		var a := i * TAU / 8.0 + (0.0 if round_ < 0.0 else round_ * 0.2)
		var edge := Vector3(cos(a), 0, sin(a)) * 1.75 * size
		var way := Vector3(-sin(a), 0, cos(a))
		var here: Vector3 = p.at + edge + way * (k - 0.5) * 1.9 * size
		if out != p.wet[i]:
			p.wet[i] = out
			for j in 4:
				var b := randf() * TAU
				_toss(here * Vector3(1, 0, 1) + Vector3(0, 0.1, 0), Vector3(cos(b) * 0.8, randf_range(1.6, 2.6), sin(b) * 0.8) * sqrt(size), 0.075 * size)
			if i % 2 == 0:
				game.sound.effect("water", 1.5 + 0.05 * i, 0.07)
		if out:
			here.y = (1.35 * sin(k * PI) - 0.12) * size
			many.set_instance_transform(i, Transform3D(Basis.looking_at(-(way + Vector3(0, 1.5 * cos(k * PI), 0)).normalized(), Vector3.UP).scaled_local(Vector3.ONE * size * 1.25), here))
		else:
			many.set_instance_transform(i, _none())


## It only wants to be looked at. Touched, it lets out what is rolled up in it.
func _begin_bottle(p: Dictionary) -> void:
	_one(p, PassingModels.find("bottle"))
	p.size = clampf(p.far * 0.055, 1.0, 2.3)
	p.at -= p.along * 5.0
	p.dip = 0.0


func _run_bottle(p: Dictionary, dt: float) -> void:
	var node: MeshInstance3D = p.nodes[0]
	var t: float = p.t
	var read: bool = p.has("sheet")
	if not read:
		p.at += p.along * 0.13 * dt
	else:
		p.all = maxf(p.all, p.t + 6.0)
	p.dip = move_toward(p.dip, 0.0, dt * 0.9)
	var here := smoothstep(0.0, 2.5, t) * (1.0 - smoothstep(p.all - 2.5, p.all, t))
	node.scale = Vector3.ONE * p.size
	node.position = p.at + Vector3(0, (0.02 + 0.07 * sin(t * 1.25) - 1.0 * (1.0 - here) - 0.22 * sin(p.dip * PI)) * p.size, 0)
	node.basis = (Basis(Vector3.UP, t * 0.06 + p.seed * TAU) * Basis(Vector3.BACK, 0.62 + 0.13 * sin(t * 0.95 + 1.0)) * Basis(Vector3.UP, 0.5 * sin(t * 0.3))).scaled_local(Vector3.ONE * p.size)
	if read:
		_read(p, dt)


## The sheet comes up out of the bottle to where it can be seen, opens, and after a while rolls itself up and goes back.
func _read(p: Dictionary, dt: float) -> void:
	p.open_t += dt
	var t: float = p.open_t
	var sheet: MeshInstance3D = p.sheet
	var view: View = game.view
	if game.pastimes.is_on() and p.closing <= 0.0:  # Something else has begun, and it must not hang in front of that.
		p.close_in = minf(p.close_in, 0.001)
	if p.close_in > 0.0:
		p.close_in -= dt
		if p.close_in <= 0.0:
			p.closing = 0.001
			sound("page", 0.35, 1.2)
	if p.closing > 0.0:
		p.closing += dt
	var still: bool = view.still
	var come := smoothstep(0.0, 1.5, t) * (1.0 - smoothstep(0.8, 2.3, p.closing))
	var open := smoothstep(1.0, 2.3, t) * (1.0 - smoothstep(0.0, 0.9, p.closing))
	if still:
		come = 1.0
	var from: Vector3 = p.nodes[0].global_transform * Vector3(0, 1.1, 0)
	var far_off := 3.3
	var to := view.global_transform * Vector3(0, 0.12 + 0.02 * sin(t * 1.1), -far_off)
	var at := from.lerp(to, come) + Vector3(0, 0.9 * sin(come * PI), 0)
	var size := lerpf(0.55 * p.size, 0.86 * minf(1.0, _half(far_off) / 0.55), come)
	if still:
		size *= smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(0.9, 1.4, p.closing))
	var turn := view.global_basis * Basis(Vector3.BACK, 0.04 * sin(t * 0.9) + 1.3 * (1.0 - come))
	sheet.global_transform = Transform3D(turn.scaled_local(Vector3.ONE * maxf(size, 0.001)), at)
	_paper.set_shader_parameter("open", open)
	if p.closing > 2.3:
		sheet.queue_free()
		p.nodes.erase(sheet)
		p.erase("sheet")
		p.dip = 1.0


func _open_bottle(p: Dictionary) -> void:
	if p.has("sheet"):
		if p.open_t > 1.4 and p.closing <= 0.0:  # One that is rolling itself up already goes on doing so.
			p.close_in = 0.001
		return
	if _paper == null:
		_paper = ShaderMaterial.new()
		_paper.shader = load("res://look/shaders/letter.gdshader")
		_paper.set_shader_parameter("drawings", load("res://look/tex/bottle_drawings.png"))
	var mine := kept()
	var which := int(mine.get("drawing", randi() % 3)) % 3
	mine.drawing = which + 1
	_paper.set_shader_parameter("which", float(which))
	_paper.set_shader_parameter("open", 0.0)
	var sheet := _one(p, PassingModels.bare("letter"))
	sheet.material_override = _paper
	sheet.extra_cull_margin = 3.0
	p.merge({"sheet": sheet, "open_t": 0.0, "close_in": 11.0, "closing": 0.0}, true)
	p.dip = 1.0
	game.quiet._left = maxf(game.quiet._left, 15.0)  # The view stays while it is being looked at.
	sound("page", 0.4, 0.95)
	sound("clay", 0.35, 1.6)


## A dozen, on the tide, each with its light lying on the water in front of it.
func _begin_lanterns(p: Dictionary) -> void:
	p.nodes.append(_many(PassingModels.bare("lantern"), 12, _paint_flat(), false, true))
	p.size = clampf(p.far * 0.026, 1.25, 2.1)
	p.spread = clampf(_half(p.far) * 1.7, 9.0, 26.0)
	p.middle = p.at


func _run_lanterns(p: Dictionary, _dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	var eye: Vector3 = game.view.global_position
	var t: float = p.t
	var go: float = lerpf(-1.0, 1.0, t / ALL.lanterns) * p.spread * 0.55
	p.at = p.middle + p.along * go
	for i in 12:
		var out := smoothstep(0.35 * i, 0.35 * i + 3.0, t) * (1.0 - smoothstep(p.all - 7.0 + 0.3 * i, p.all - 3.5 + 0.3 * i, t))
		var beside: float = (fposmod(i * 0.618 + 0.13, 1.0) - 0.5) * p.spread + 0.5 * sin(t * 0.13 + i * 2.0)
		var behind: float = (fposmod(i * 0.381 + 0.4, 1.0) - 0.35) * p.far * 0.55 + 0.7 * sin(t * 0.11 + i)
		var at: Vector3 = p.at + p.along * beside + p.away * behind
		if game.island.height(at.x, at.z) > -0.6:
			out = 0.0
		var to := eye - at
		var gap := Vector2(to.x, to.z).length()
		var size: float = p.size * (0.85 + 0.3 * fposmod(i * 0.77, 1.0))
		at.y = 0.05 * sin(t * 1.1 + i * 1.9) - 1.3 * size * (1.0 - out)
		var lean := Basis(Vector3.UP, atan2(to.x, to.z)) * Basis(Vector3.BACK, 0.07 * sin(t * 0.9 + i * 2.3))
		many.set_instance_transform(i, Transform3D(lean.scaled_local(Vector3.ONE * size), at) if out > 0.0 else _none())
		var long := clampf(2.3 * size * gap / maxf(to.y, 1.0) / size, 2.0, 15.0) * out
		many.set_instance_custom_data(i, Color(long, fposmod(i * 0.37, 1.0), 0.93 + 0.07 * sin(t * (2.0 + 0.3 * (i % 5)) + i), 0.0))


## Under a low sun the sea throws back small sharp lights, here and gone.
func _begin_sparkle(p: Dictionary) -> void:
	p.nodes.append(_many(PassingModels.bare("glint"), 46, _paint_flat(true), true))
	p.spots = []
	for i in 46:
		p.spots.append([_glint_at(p, i), randf() * 3.0, randf_range(0.7, 1.5)])


func _glint_at(p: Dictionary, _i: int) -> Vector3:
	var far_off := 34.0 + 190.0 * pow(randf(), 1.6)
	return p.eye + p.away * far_off + p.along * randfn(0.0, 0.085) * far_off + Vector3(0, 0.18, 0)


func _run_sparkle(p: Dictionary, dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	var here := smoothstep(0.0, 6.0, p.t) * (1.0 - smoothstep(p.all - 7.0, p.all, p.t))
	var gold := Color(1.0, 0.95, 0.74)
	for i in 46:
		var spot: Array = p.spots[i]
		spot[1] += dt / spot[2]
		if spot[1] > 2.0:
			spot[1] = 0.0
			spot[0] = _glint_at(p, i)
			spot[2] = randf_range(0.7, 1.5)
		var on := sin(clampf(spot[1], 0.0, 1.0) * PI) * float(float(i) / 46.0 < here)
		var far_off: float = (spot[0] as Vector3).distance_to(p.eye)
		many.set_instance_transform(i, _sized(on * far_off * (0.0060 + 0.0035 * (i % 3)), spot[0] + Vector3(0, on * far_off * 0.009, 0)) if on > 0.01 and _is_sea(spot[0]) else _none())
		many.set_instance_color(i, gold.lerp(Color(1.0, 0.74, 0.42), 0.5 * float(i % 4 == 0)))


## Jellyfish come up round the crab's feet and light the water there.
func _begin_jellies(p: Dictionary) -> void:
	p.nodes.append(_many(PassingModels.bare("bell"), 21, _paint_flat(), true, true))
	for i in 21:
		p.nodes[0].multimesh.set_instance_color(i, [Color(0.46, 0.92, 0.96), Color(0.95, 0.66, 0.96), Color(0.62, 0.74, 1.0), Color(0.55, 0.98, 0.84)][i % 4])


func _run_jellies(p: Dictionary, _dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	var t: float = p.t
	var middle := Vector3(game.crab.position.x, 0, game.crab.position.z)
	for i in 21:
		var here := smoothstep(0.25 * i, 0.25 * i + 4.0, t) * (1.0 - smoothstep(p.all - 9.0 + 0.2 * i, p.all - 4.0 + 0.2 * i, t))
		var beat := fposmod(t * 0.42 + i * 0.37, 1.0)
		var push := pow(sin(beat * PI), 2.0)  # Closes quickly, opens slowly.
		var a := i * 2.39996 + 0.02 * t
		var far_off := 3.0 + 11.5 * sqrt(fposmod(i * 0.7548, 1.0)) + 0.5 * sin(t * 0.2 + i)
		var size := (0.55 + 0.55 * fposmod(i * 0.329, 1.0)) * here
		var at := middle + Vector3(cos(a) * far_off, -0.30 * (1.0 - here) + 0.02 + 0.05 * push, sin(a) * far_off)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size * (1.12 - 0.20 * push), size * (0.7 + 0.45 * push), size * (1.12 - 0.20 * push))), at) if here > 0.01 else _none())
		many.set_instance_custom_data(i, Color(0, 0, 0.80 + 0.28 * push, 0))
	var all := smoothstep(0.0, 6.0, t) * (1.0 - smoothstep(p.all - 7.0, p.all, t))
	game.tides.sea_glow = Vector3(middle.x, middle.z, all * (0.85 + 0.15 * sin(t * 1.2)))


# --- In the sky and the air -------------------------------------------------------------------------------------------


## Slow enough to be pointed at. Now and then three.
func _begin_star(p: Dictionary) -> void:
	p.many = 3 if randf() < 0.14 else 1
	p.all = 3.6 + 1.5 * (p.many - 1)
	p.nodes.append(_many(PassingModels.bare("star"), p.many, _star_paint()))
	var side: Vector3 = game.view.global_basis.x * (1.0 if game.view.unproject_position(p.at).x < _screen().x * 0.5 else -1.0)
	p.way = (side - Vector3.UP * randf_range(0.30, 0.55)).normalized()


var _far_light: ShaderMaterial


func _star_paint() -> ShaderMaterial:
	if _far_light == null:
		_far_light = _paint_flat().duplicate()
		_far_light.set_shader_parameter("haze", 0.0)
	return _far_light


func _run_star(p: Dictionary, _dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	for i in p.many:
		var k := clampf((p.t - 1.5 * i) / 3.4, 0.0, 1.0)
		var on := smoothstep(0.0, 0.16, k) * (1.0 - smoothstep(0.62, 1.0, k))
		var at: Vector3 = p.at + p.way * (125.0 * k - 40.0) + Vector3(0, 26.0 * i, 0) + game.view.global_basis.x * 24.0 * i * (1.0 if i % 2 else -1.0)
		var stretch := lerpf(0.4, 1.25, smoothstep(0.0, 0.4, k))
		many.set_instance_transform(i, Transform3D(Basis(Quaternion(Vector3.DOWN, p.way)).scaled_local(Vector3(3.5 * on, 5.0 * stretch * on, 3.5 * on)), at) if on > 0.01 else _none())


## On the wind through the garden, turning over as they go.
func _begin_petals(p: Dictionary) -> void:
	p.nodes.append(_many(PassingModels.find("petal"), 30, game.look.paint, true))
	var fluff := randf() < 0.35
	for i in 30:
		p.nodes[0].multimesh.set_instance_color(i, [Color(0.98, 0.98, 0.86), Color(1, 1, 1), Color(0.90, 0.95, 0.80)][i % 3] if fluff else [Color(1, 1, 1), Color(1.0, 0.90, 0.84), Color(1.0, 0.97, 0.80)][i % 3])
	var view: View = game.view
	var far_off := clampf(view.focus_distance, 5.0, 13.0)
	p.half = _half(far_off) * 1.5 + 0.8
	var side := view.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
	p.side = Vector3(side.x, 0, side.z).normalized()
	p.at = view.global_position - view.global_basis.z * far_off
	p.deep = Vector3(p.side.z, 0, -p.side.x)
	p.up = _half(far_off) * 1.25


func _run_petals(p: Dictionary, _dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	for i in 30:
		var late := 0.28 * i + 0.9 * fposmod(i * 0.61, 1.0)
		var last := 6.2 + 1.2 * fposmod(i * 0.43, 1.0)
		var k: float = (p.t - late) / last
		if k < 0.0 or k > 1.0:
			many.set_instance_transform(i, _none())
			continue
		var gust := k + 0.05 * sin(k * 9.0 + i)
		var high: float = (fposmod(i * 0.377, 1.0) - 0.28) * p.up * 1.5 - k * 0.7 * p.up + 0.26 * sin(k * 11.0 + i * 1.3)
		var at: Vector3 = p.at + p.side * lerpf(-p.half, p.half, gust) + Vector3(0, high, 0) + p.deep * ((fposmod(i * 0.71, 1.0) - 0.5) * 3.2)
		var t: float = p.t * (1.6 + 0.3 * (i % 4)) + i * 2.0
		var size := (0.135 + 0.06 * fposmod(i * 0.29, 1.0)) * smoothstep(0.0, 0.05, k) * smoothstep(1.0, 0.95, k)
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(t, t * 0.7, 0.8 * sin(t * 0.6))).scaled_local(Vector3.ONE * size), at))


## Its shadow goes over the garden, the crab and the sea. The cloud itself is behind you.
func _begin_cloud(p: Dictionary) -> void:
	var over := MeshInstance3D.new()
	over.mesh = PassingModels.find("cloud")
	over.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	over.material_override = game.look.paint  # What is see-through throws no shadow.
	game.add_child(over)
	var on_sea := MeshInstance3D.new()
	on_sea.mesh = over.mesh
	on_sea.material_override = _shade_paint()
	on_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.add_child(on_sea)
	p.nodes.append_array([over, on_sea])
	var side: Vector3 = game.view.global_basis.x * (1.0 if randf() < 0.5 else -1.0)
	p.way = (Vector3(side.x, 0, side.z).normalized() + Vector3(side.z, 0, -side.x).normalized() * randf_range(-0.3, 0.3)).normalized()
	p.at = Vector3(game.person.global_position)
	p.turn = randf() * TAU


func _shade_paint() -> StandardMaterial3D:
	if _shade == null:
		_shade = StandardMaterial3D.new()
		_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shade.albedo_color = Color(0.03, 0.06, 0.20, 0.42)
	return _shade


func _run_cloud(p: Dictionary, _dt: float) -> void:
	var key: Vector3 = game.look._sun.global_basis.z  # Towards the light.
	var size := smoothstep(0.0, 0.12, p.t / p.all) * (1.0 - smoothstep(0.88, 1.0, p.t / p.all))
	var at: Vector3 = p.at + p.way * lerpf(-50.0, 50.0, p.t / p.all)
	var turn := Basis(Vector3.UP, p.turn + 0.1 * sin(p.t * 0.1)).scaled_local(Vector3.ONE * maxf(size, 0.01) * 1.35)
	p.nodes[0].global_transform = Transform3D(turn, at + key * (14.0 / maxf(key.y, 0.2)))
	p.nodes[1].global_transform = Transform3D(turn, at - key * ((at.y - 0.07) / maxf(key.y, 0.2)))


# --- Bubbles ----------------------------------------------------------------------------------------------------------


func _begin_bubbles(p: Dictionary) -> void:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = load("res://look/shaders/bubble.gdshader")
	var count := randi_range(3, 9)
	p.nodes.append(_many(PassingModels.bare("disc"), count, _glass, false, true))
	p.bubbles = []
	var wide := randf_range(0.2, 0.8)
	for i in count:
		# Each goes its own way through the picture, but they keep together.
		wide = clampf(wide + randf_range(-0.24, 0.24), 0.16, 0.84)
		var far_off := _bubbles_far() * randf_range(0.85, 1.3)
		p.bubbles.append({"born": 0.6 + i * 1.25 + randf() * 0.4, "wide": wide, "high": randf_range(0.24, 0.50), "far": far_off, "on": randf_range(3.5, 6.5) * (1.0 + far_off / 45.0),
			"lean": Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.4, "size": clampf(far_off * 0.040, 0.34, 1.3) * randf_range(0.72, 1.22), "seed": randf(),
			"at": Vector3.ZERO, "from": Vector3.ZERO, "by": Vector3.ZERO, "gone": -1.0, "all": randf_range(19.0, 24.0)})
	p.all = 0.6 + count * 1.65 + 26.0
	game.crab.slow_blink = maxf(game.crab.slow_blink, 1.5)
	game.crab.happy = maxf(game.crab.happy, count * 1.2 + 2.0)


## Never closer to the eye than eight metres.
func _bubbles_far() -> float:
	return clampf(game.view.focus_distance, 8.5, 72.0)


## Where one is to come by, in the picture as it is when it leaves the mouth.
func _way_by(b: Dictionary) -> Vector3:
	var size := _screen()
	var eye: Vector3 = game.view.global_position
	var ray: Vector3 = game.view.project_ray_normal(Vector2(size.x * b.wide, size.y * b.high))
	var low: float = game.person.global_position.y + 1.6 if game.shore == null else 2.4
	var far_off: float = b.far
	if ray.y < 0.0:  # Looking down, it stays above the garden.
		far_off = minf(far_off, maxf((eye.y - low) / -ray.y, 8.0))
	var at := eye + ray * far_off
	at.y = maxf(at.y, low)
	return at


## Beside its mouth.
func _mouth() -> Vector3:
	var ahead := Vector3(sin(game.crab.yaw()), 0, cos(game.crab.yaw()))
	return game.crab.face() + ahead * 0.35 + Vector3(ahead.z, 0, -ahead.x) * 1.0 + Vector3(0, -0.25, 0)


func _run_bubbles(p: Dictionary, dt: float) -> void:
	var many: MultiMesh = p.nodes[0].multimesh
	var still: bool = game.view.still
	var ahead := Vector3(sin(game.crab.yaw()), 0, cos(game.crab.yaw()))
	var left := 0
	for i in p.bubbles.size():
		var b: Dictionary = p.bubbles[i]
		var t: float = p.t - b.born
		var size: float = b.size
		if b.gone > 1.0:
			many.set_instance_transform(i, _none())
			continue
		left += 1
		if t < 0.0:
			many.set_instance_transform(i, _none())
			continue
		if t < 1.0:  # Still held at the mouth, filling.
			size *= smoothstep(-0.05, 1.0, t)
			b.at = _mouth() + ahead * size * 0.7
			b.from = b.at
			b.by = _way_by(b)
			if not b.has("said"):
				b.said = true
				sound("bubble", 0.16, randf_range(0.8, 1.1))
		else:
			var k: float = (t - 1.0) / b.all
			var a: Vector3 = b.from
			var c: Vector3 = b.by
			var side := a + ahead * 3.0 + Vector3(0, maxf(2.0, (c.y - a.y) * 0.55), 0)
			var top: Vector3 = c + Vector3(b.lean.x, b.on, b.lean.z)
			# Off quickly on its breath, then slower and slower, up past the picture.
			var u := (1.0 - pow(1.0 - minf(k / 0.46, 1.0), 1.35)) * 0.62 if k < 0.46 else 0.62 + 0.38 * pow((k - 0.46) / 0.54, 1.15)
			if u < 0.33:
				b.at = a.cubic_interpolate(side, a - ahead * 2.0, c, u / 0.33)
			elif u < 0.66:
				b.at = side.cubic_interpolate(c, a, top, (u - 0.33) / 0.33)
			else:
				b.at = c.cubic_interpolate(top, side, top + Vector3(0, b.on, 0), (u - 0.66) / 0.34)
			if not still:
				var loose := smoothstep(0.0, 0.1, k)
				b.at += Vector3(0.24 * sin(t * 0.9 + b.seed * 9.0), 0.16 * sin(t * 1.3 + b.seed * 20.0), 0.24 * cos(t * 0.75 + b.seed * 5.0)) * loose
			if k >= 1.0 and b.gone < 0.0:
				_burst(b, 0.10)
		if b.gone >= 0.0:
			b.gone += dt / 0.09  # A last quick swelling, and only the drops are left.
			size *= 1.0 + 0.16 * minf(b.gone, 1.0)
		many.set_instance_transform(i, _sized(size, b.at))
		many.set_instance_custom_data(i, Color(b.seed, 0.0 if still else 1.0 + 1.6 * (1.0 - smoothstep(1.0, 2.4, t)), b.seed * TAU + t * 0.25, 0))
	if left == 0:
		p.all = minf(p.all, p.t)


func _burst(b: Dictionary, loud: float) -> void:
	if b.gone >= 0.0:
		return
	b.gone = 0.0
	sound("bubble", loud * 1.4, randf_range(1.1, 1.3))
	for i in 6:
		var a: float = i * TAU / 6.0 + b.seed
		var out: Vector3 = game.view.global_basis * Vector3(cos(a), sin(a), 0.25)
		_toss(b.at + out * b.size * 0.92, out * 0.7 * sqrt(b.size) + Vector3(0, 0.7, 0), b.size * (0.15 + 0.04 * (i % 3)), 0.0, 4.2)


func _pop(b: Dictionary) -> void:
	_burst(b, 0.30)
	game.sound.effect("note", pow(2.0, CLIMB[mini(_row, CLIMB.size() - 1)] / 12.0), 0.42)
	_row += 1
	_row_for = IN_A_ROW


# --- Drops ------------------------------------------------------------------------------------------------------------


func _toss(at: Vector3, way: Vector3, size: float, floor_ := 0.0, pull := 7.5) -> void:
	if _drop.size() < DROPS:
		_drop.append([at, way, size, 0.0, floor_, pull])


func _fall(dt: float) -> void:
	if _drop.is_empty():
		if is_instance_valid(_drops):
			_drops.queue_free()
		_drops = null
		return
	if not is_instance_valid(_drops):
		_drops = _many(PassingModels.bare("drop"), DROPS, _paint_flat())
	var keep := []
	for d: Array in _drop:
		d[3] += dt
		d[1] += Vector3(0, -d[5] * dt, 0)
		d[0] += d[1] * dt
		if d[0].y > d[4] and d[3] < 2.6:
			keep.append(d)
	_drop = keep
	_drops.multimesh.visible_instance_count = _drop.size()
	for i in _drop.size():
		var d: Array = _drop[i]
		_drops.multimesh.set_instance_transform(i, _sized(d[2] * smoothstep(0.0, 0.06, d[3] + 0.02) * (1.0 - smoothstep(1.0, 2.5, d[3])), d[0]))


# --- Fireflies --------------------------------------------------------------------------------------------------------


## They come to whoever sits still at night, two at first and a few more each minute, and scatter when they get up.
func _gather(dt: float, rests: bool) -> void:
	var want := 0
	if rests and game.light_now() == "night" and game.mode in [game.Mode.HOME, game.Mode.SHORE] and game.quiet.still_for() > 25.0:
		want = mini(FLIES, 2 + int((game.quiet.still_for() - 25.0) / 60.0 * 2.5))
	if want == 0 and _fly.is_empty():
		return
	if not is_instance_valid(_flies):
		_flies = _many(PassingModels.bare("firefly"), FLIES, _paint_flat(), false, true)
	while _fly.size() < want:
		_fly.append(0.0)
	var still: bool = game.view.still
	var middle: Vector3 = game.person.global_position
	var any := false
	_flies.multimesh.visible_instance_count = _fly.size()
	for i in _fly.size():
		_fly[i] = move_toward(_fly[i], float(i < want), dt / (7.0 if i < want else 3.5))
		var here := smoothstep(0.0, 1.0, _fly[i])
		any = any or _fly[i] > 0.0
		var t := _time * (0.0 if still else 0.32 + 0.05 * (i % 4)) + i * 7.3
		var near := 1.0 + 1.5 * fposmod(i * 0.618, 1.0)
		var at := func(s: float) -> Vector3:
			var a := i * 2.4 + 0.5 * s + 0.6 * sin(s * 0.7)
			var out := near + 0.35 * sin(s * 1.3) + (0.0 if still else (1.0 - here) * 7.0)
			return middle + Vector3(cos(a) * out, 0.55 + 1.5 * fposmod(i * 0.377, 1.0) + 0.30 * sin(s * 1.7 + i) + (1.0 - here) * 1.8, sin(a) * out)
		var now: Vector3 = at.call(t)
		var way: Vector3 = at.call(t + 0.1) - now
		var turn := Basis.looking_at(-way.normalized(), Vector3.UP) if way.length() > 0.001 and absf(way.normalized().y) < 0.98 else Basis.IDENTITY
		var glow := smoothstep(-0.55, 0.35, sin(_time * (0.9 + 0.12 * (i % 5)) + i * 1.9))
		_flies.multimesh.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3.ONE * maxf(0.001, (0.034 + 0.020 * glow) * smoothstep(0.0, 0.25, _fly[i]))), now))
		_flies.multimesh.set_instance_custom_data(i, Color(0, 0, 0.66 + 0.40 * glow, 0))
	if not any and want == 0:
		_fly.clear()
		_flies.queue_free()
		_flies = null


# --- Touches ----------------------------------------------------------------------------------------------------------


## A bubble or a bottle under the thumb. `only` is how much nearer it has to be, when something else is there as well.
func _touch(at: Vector2, more := 16.0, least := 34.0) -> bool:
	for p in _now:
		if p.kind == "bubbles":
			var best := {}
			var nearest := INF
			for b: Dictionary in p.bubbles:
				if b.gone >= 0.0 or p.t < b.born + 0.3 or game.view.is_position_behind(b.at):
					continue
				var on: Vector2 = game.view.unproject_position(b.at)
				var wide := on.distance_to(game.view.unproject_position(b.at + game.view.global_basis.x * b.size))
				var gap := on.distance_to(at)
				if gap < maxf(wide + more, least) and gap < nearest:
					nearest = gap
					best = b
			if not best.is_empty():
				_pop(best)
				return true
		elif p.kind == "bottle":
			if p.has("sheet") and p.open_t > 1.0:  # Anywhere on the open sheet puts it back.
				var on: Vector2 = game.view.unproject_position(p.sheet.global_position)
				if absf(at.x - on.x) < _screen().x * 0.5 and absf(at.y - on.y) < _screen().x * 0.38:
					_open_bottle(p)
					return true
			if game.screen_gap(p.nodes[0].global_transform * Vector3(0, 0.45, 0), at) < 36.0 and _seen(p.at + Vector3(0, 1.0, 0)):
				_open_bottle(p)
				return true
	return false


func tap_resting(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return _touch(at)


func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return _touch(at)


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	return _touch(at)


## A bubble in front of something in the garden is popped, if the thumb was right on it.
func use(_thing: Dictionary) -> bool:
	return not _now.is_empty() and _touch(game.hands.finger, 2.0, 18.0)


# --- For the tests ----------------------------------------------------------------------------------------------------


## What all of it costs now: drawings and triangles.
func cost() -> Vector2i:
	var out := Vector2i.ZERO
	var nodes := []
	for p in _now:
		nodes.append_array(p.nodes)
	nodes.append_array([_drops, _flies])
	for node: Variant in nodes:
		if not is_instance_valid(node) or not node.visible:
			continue
		out.x += 1
		if node is MultiMeshInstance3D:
			var many: MultiMesh = node.multimesh
			out.y += PassingModels.triangles(many.mesh) * (many.instance_count if many.visible_instance_count < 0 else many.visible_instance_count)
		else:
			out.y += PassingModels.triangles(node.mesh)
	return out
