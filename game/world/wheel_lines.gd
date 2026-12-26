class_name WheelLines
extends Node3D
## The ropes of the water wheel: buckets that go up full and come down empty, a post where each rope ends, and the belt to
## the saw. Where they go is up to core/wheel.gd. All ropes and posts are one drawing, and all the buckets another.

const Yard := preload("res://look/models/home/yard.gd")
const POST := 1.66  ## How high the rope ends.
const CORNER := Vector3(0.40, 0, 0.40)  ## Where the post stands on its square, out of the way of what grows there.
const APART := 0.15  ## Between the rope up and the rope down.
const EVERY := 1.45  ## Metres from one bucket to the next.
const MOST := 32  ## Buckets.
const SLOW := 0.16  ## Metres a second while the crab rests.
const FAST := 0.42
const PUSHED := 1.6  ## Seconds a push lasts.

var _home: Home
var _look: Look
var _was := ""
var _ropes: MeshInstance3D
var _buckets := MultiMeshInstance3D.new()
var _lines := []  ## [from, to, how long] for each, in the home's own space.
var _uids := []  ## Every water wheel.
var _along := 0.0
var _push := 0.0
var _speed := 0.0


func _init(home: Home) -> void:
	_home = home


func build(look: Look) -> void:
	_look = look
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _bucket()
	many.instance_count = MOST
	many.visible_instance_count = 0
	_buckets.multimesh = many
	_buckets.material_override = look.paint
	_buckets.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buckets.custom_aabb = AABB(Vector3(-20, 0, -20), Vector3(40, 40, 40))
	add_child(_buckets)


static func _bucket() -> Mesh:
	var m := MeshKit.new(3)
	m.stuff = "wood"
	m.tube([Vector3(0, -0.300, 0), Vector3(0, -0.295, 0), Vector3(0, -0.17, 0), Vector3(0, -0.165, 0)], [0.01, 0.058, 0.080, 0.066], Color("d9694a"), 9, 3)
	m.stuff = "smooth"
	m.ball(Vector3(0, -0.170, 0), Vector3(0.066, 0.008, 0.066), Color("7fd0d2"), 9, 4)
	m.stuff = "rope"
	m.tube([Vector3(-0.075, -0.17, 0), Vector3(-0.045, -0.06, 0), Vector3(0, 0, 0), Vector3(0.045, -0.06, 0), Vector3(0.075, -0.17, 0)], [0.009, 0.009, 0.013, 0.009, 0.009], HomeKit.ROPE, 4, 6)
	return m.mesh()


## Looks at the home afresh. `held` are things in the hand, which no rope goes to or from.
func read(sim: Sim, held: Dictionary) -> void:
	_uids = sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Wheel.ID).map(func(i: Dictionary) -> int: return int(i.uid))
	var wheel := Wheel.standing(sim)
	var now := ""
	var goes := []
	var saw := {}
	if not wheel.is_empty() and not held.has(int(wheel.uid)):
		goes = Wheel.landings(sim)
		saw = Wheel.saw(sim)
		if held.has(int(saw.get("uid", -1))):
			saw = {}
		now = "%s %s %s %s" % [wheel.tile, wheel.turn, goes, [] if saw.is_empty() else [saw.tile, saw.turn]]
	if now == _was:
		return
	_was = now
	_lines.clear()
	if _ropes:
		_ropes.queue_free()
		_ropes = null
	if goes.is_empty() and saw.is_empty():
		_buckets.multimesh.visible_instance_count = 0
		return
	var at := _home.rest_of(wheel)
	var m := MeshKit.new(11)
	for goal: Dictionary in goes:
		var foot := _home.tile_middle(goal.tile) + CORNER
		var from := at * ((Yard.MAST if goal.to == "channel" else Yard.LONG) + Vector3(0, 0, 0.085))
		_post(m, foot, from, goal.to)
		_line(m, from, foot + Vector3(0, POST, 0))
	if not saw.is_empty():
		_belt(m, at * Yard.TURNS, _home.rest_of(saw))
	_ropes = _look.put(m, self)


## Every point of a rope that hangs between two others, a little deeper in the middle.
static func hangs(from: Vector3, to: Vector3, k: float) -> Vector3:
	return from.lerp(to, k) - Vector3(0, 0.035 * from.distance_to(to) * 4.0 * k * (1.0 - k), 0)


static func _across(from: Vector3, to: Vector3) -> Vector3:
	return (to - from).cross(Vector3.UP).normalized() * APART * 0.5


func _line(m: MeshKit, from: Vector3, to: Vector3) -> void:
	_lines.append([from, to, from.distance_to(to)])
	m.stuff = "rope"
	for s: float in [-1.0, 1.0]:
		var aside := _across(from, to) * s
		m.tube(range(9).map(func(k: int) -> Vector3: return hangs(from, to, k / 8.0) + aside), range(9).map(func(_k: int) -> float: return 0.012), HomeKit.ROPE, 4, 8)
	m.stuff = ""


## A pole with an arm for the rope, and a lip under it that sends the water down.
static func _post(m: MeshKit, foot: Vector3, from: Vector3, to: String) -> void:
	m.stuff = "wood"
	m.stick(foot, foot + Vector3(0, POST + 0.12, 0), 0.030, Color("7f624c"), 7)
	var aside := _across(from, foot) * 1.7
	m.stick(foot + Vector3(0, POST + 0.02, 0) - aside, foot + Vector3(0, POST + 0.02, 0) + aside, 0.022, Color("a98a66"), 6)
	var lip := foot + Vector3(0, POST - 0.52, 0)
	var low := foot - CORNER * 0.62 + Vector3(0, POST - 0.80, 0)
	m.tube([lip, lip.lerp(low, 0.5), low], [0.052, 0.046, 0.040], Color("dcb765"), 7, 3)  # A piece of bamboo.
	m.stuff = "smooth"
	m.ball(foot + Vector3(0, POST + 0.14, 0), 0.042, Color("d9694a") if to == "channel" else Color("6fa0a8"), 8, 5)
	m.stuff = ""


func _belt(m: MeshKit, from: Vector3, saw: Transform3D) -> void:
	var ends := [saw * Vector3(-0.40, 1.72, 0), saw * Vector3(0.40, 1.72, 0)]
	var to: Vector3 = ends[0] if from.distance_to(ends[0]) < from.distance_to(ends[1]) else ends[1]
	var aside := (to - from).cross(Vector3.UP).cross(to - from).normalized() * 0.06
	m.stuff = "rope"
	for s: float in [-1.0, 1.0]:
		m.tube(range(7).map(func(k: int) -> Vector3: return hangs(from, to, k / 6.0) + aside * s), range(7).map(func(_k: int) -> float: return 0.015), HomeKit.ROPE, 4, 6)
	m.stuff = ""


## Somebody gave the wheel a push.
func push() -> void:
	_push = PUSHED


func step(dt: float, crab_is_moving: bool) -> void:
	if _uids.is_empty():
		return
	_push = maxf(0.0, _push - dt)
	_speed = lerpf(_speed, (FAST if crab_is_moving else SLOW) + 1.5 * _push / PUSHED, minf(1.0, dt * 3.0))
	for uid: int in _uids:
		var wheel := _home.part_of(uid, "wheel")
		if wheel:
			wheel.rotation.z = fposmod(wheel.rotation.z - dt * _speed / 0.76 * 1.6, TAU)
	if _lines.is_empty():
		return
	_along = fposmod(_along + dt * _speed, 1000.0 * EVERY)
	var n := 0
	for one: Array in _lines:
		var round_ := maxf(EVERY, roundf(one[2] * 2.0 / EVERY) * EVERY)  # So that they stay as far apart where the rope turns back.
		for i in roundi(round_ / EVERY):
			if n >= MOST:
				break
			var k := fposmod(_along + i * EVERY, round_) / round_ * 2.0
			var is_up := k < 1.0
			var at := hangs(one[0], one[1], k if is_up else 2.0 - k) + _across(one[0], one[1]) * (1.0 if is_up else -1.0)
			var turn := Basis(Vector3.UP, atan2(one[1].x - one[0].x, one[1].z - one[0].z))
			var tips := smoothstep(0.93, 1.0, k) * (1.0 - smoothstep(1.0, 1.07, k))  # Over the lip, and upright again.
			_buckets.multimesh.set_instance_transform(n, Transform3D(turn * Basis(Vector3.RIGHT, tips * 1.7), at))
			n += 1
	_buckets.multimesh.visible_instance_count = n
