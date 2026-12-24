extends Pastime
## The palm at the right end of Long Sand leans out over the sea, and somebody has cut steps in it. Nobody says a word about
## them, here or anywhere else: they are for whoever wonders whether it would hold. From up there it is all sea and crab,
## and there is only one good way down.

const PLACE := "long_sand"
const FOOT := Vector3(7.55, 0.25, 4.35)  ## As world/dress/long_sand.gd puts it down.
const CROWN := Vector3(1.95, 5.1, 1.5)
const STAND := Vector2i(14, 12)
const BACK_AT := Vector2i(13, 13)
const LANDS := Vector3(11.6, -0.15, 8.6)
const CLIMBS := 2.4  ## Seconds up,
const FALLS := 1.05  ## and down.
const FLOATS := 2.2

enum { WAITING, CLIMBING, THERE, FALLING, IN }

var stage := WAITING
var beach: Shore
var _t := 0.0
var _pressed := Vector2.ZERO
var _slid := 0.0
var _step := 0


func build() -> void:
	beach = game.ashore.shores.get(PLACE)
	if beach == null:
		return
	var m := MeshKit.new(191)
	m.stuff = "wood"
	for i in 6:  # The steps, on the side anybody would come from.
		var p := trunk(0.10 + 0.115 * i)
		var way := (trunk(0.12 + 0.115 * i) - p).normalized()
		var out := (Vector3(-0.8, 0, -0.35) - way * way.dot(Vector3(-0.8, 0, -0.35))).normalized()
		m.stick(p + out * 0.17 - way.cross(out) * 0.14, p + out * 0.17 + way.cross(out) * 0.14, 0.032, Color("d9c199"), 5)
	m.stuff = "rope"
	for i in 3:
		var p := trunk(0.055 + 0.012 * i)
		var ring := []
		var thick := []
		for j in 11:
			ring.append(p + Vector3(cos(j * TAU / 10.0) * 0.25, 0, sin(j * TAU / 10.0) * 0.25))
			thick.append(0.024)
		m.tube(ring, thick, Color("e2cfa4"), 5, 14)
	var node: MeshInstance3D = game.look.put(m, beach, FOOT, false)
	node.material_override = game.look.paint
	node.set_meta("no_shadow", true)


## Along the trunk, from its foot.
static func trunk(k: float) -> Vector3:
	var middle := Vector3(CROWN.x * 0.25, CROWN.y * 0.5, CROWN.z * 0.25)
	return Vector3.ZERO.lerp(middle, k).lerp(middle.lerp(CROWN, k), k)


func _seat() -> Vector3:
	return FOOT + trunk(0.90) + Vector3(-0.10, 0.12, -0.05)


func begin() -> void:
	stage = WAITING


func gap_ashore(at: Vector2) -> float:
	if beach == null or game.shore != beach:
		return INF
	var best := INF
	for i in 6:
		var a: Vector3 = beach.global_transform * (FOOT + trunk(i / 6.0))
		var b: Vector3 = beach.global_transform * (FOOT + trunk((i + 1) / 6.0))
		if not game.view.is_position_behind(a) and not game.view.is_position_behind(b):
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, game.view.unproject_position(a), game.view.unproject_position(b))))
	return best * 1.6  # Whatever stands before it goes first.


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	game.sound.play("step")
	game.walker.go([STAND] as Array[Vector2i], false, func() -> void:
		if may_begin(beach) and game.walker.tile == STAND:
			start())
	return true


func began() -> void:
	stage = CLIMBING
	_t = 0.0
	_step = 0
	look_from = {"at": func() -> Vector3: return beach.global_transform * (FOOT + Vector3(1.6, 3.2, 1.2)), "yaw": 3.25, "pitch": 0.16, "distance": 11.0, "fov": 52.0, "lift": 0.0}
	beach.show_trees(true)


func ended() -> void:
	var wet := stage >= FALLING
	stage = WAITING
	game.person.action = ""
	game.person.gesture = ""
	game.person.rotation = Vector3(0, PI, 0)
	game.person.visible = true
	if game.shore:
		game.walker.enter(BACK_AT if wet else STAND, game.shore.at, game.shore.can_walk)


## The button takes them down the way they came up, with no jumping.
func back() -> void:
	if stage in [CLIMBING, THERE]:
		game.view.blink()
		leave()


func step(dt: float) -> void:
	if not on:
		return
	_t += dt
	var person: PersonModel = game.person
	match stage:
		CLIMBING:
			var k := 1.0 if game.view.still else clampf(_t / CLIMBS, 0.0, 1.0)
			var on_trunk := FOOT + trunk(0.90 * k) + Vector3(-0.16, 0.05, -0.07) * (1.0 - k)
			person.position = beach.at(STAND).lerp(on_trunk, smoothstep(0.0, 0.10, k)).lerp(_seat(), smoothstep(0.86, 1.0, k))
			person.rotation.y = atan2(CROWN.x, CROWN.z)
			person.action = "haul"
			if int(k * 8.0) != _step:
				_step = int(k * 8.0)
				sound("wood", 0.35, 1.0 + 0.05 * _step)
				game.buzz(0.08)
			if k >= 1.0:
				stage = THERE
				_t = 0.0
				person.action = "sit"
				sound("creak", 0.4, 0.8)
				look_from = {"at": func() -> Vector3: return beach.global_transform * (_seat() + Vector3(0.6, 0.9, 1.6)), "yaw": 2.80, "pitch": 0.20, "distance": 8.0, "fov": 62.0, "lift": 0.0}
		THERE:
			person.position = _seat() + Vector3(0, 0.03 * sin(_t * 1.1), 0)
			person.rotation.y = 0.35
		FALLING:
			var k := clampf(_t / FALLS, 0.0, 1.0)
			person.position = _seat().lerp(LANDS, k) + Vector3(0, 6.4 * k * (1.0 - k), 0)
			person.rotation = Vector3(0 if game.view.still else TAU * smoothstep(0.12, 0.88, k), atan2(LANDS.x - _seat().x, LANDS.z - _seat().z), 0)
			if k >= 1.0:
				stage = IN
				_t = 0.0
				person.rotation.x = 0.0
				person.action = ""
				sound("splash", 1.0, 0.8)
				sound("bubbles", 0.5, 0.9)
				game.buzz(0.7)
				game.crab.look_at_point(beach.global_transform * LANDS, 3.0)
				for i in 7:
					game.hands.puff(beach.global_transform * (LANDS + Vector3(cos(i * 0.9) * 0.45, 0.35 + 0.1 * (i % 3), sin(i * 0.9) * 0.45)), 1.1)
		IN:
			# Right under, and up again like a cork.
			person.position = LANDS + Vector3(0, -1.5 * exp(-_t * 3.0) - 0.62 + 0.05 * sin(_t * 3.0), 0)
			if _t > 0.9 and person.gesture == "" and _t < 1.2:
				person.play("cheer")
			if _t > 1.0 and _t - dt <= 1.0:
				game.crab.happy = 3.0
				game.sound.effect("crab_yes", 1.0, 0.5)
			if _t > FLOATS:
				game.view.blink()
				leave()


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if stage == THERE and _slid > game.TAP_SLIP:  # A look round.
			look_from.yaw = clampf(look_from.yaw - event.relative.x * 0.004, 1.9, 3.7)
			look_from.pitch = clampf(look_from.pitch + event.relative.y * 0.003, 0.0, 0.8)
	elif event is InputEventScreenTouch and stage == THERE and _slid <= game.TAP_SLIP and not event.canceled and _t > 0.4:
		if game.view.project_ray_normal(event.position).y < 0.02:  # The sea.
			stage = FALLING
			_t = 0.0
			game.person.action = ""
			look_from = {"at": func() -> Vector3: return beach.global_transform * LANDS.lerp(_seat(), 0.35), "yaw": look_from.yaw, "pitch": 0.24, "distance": 11.0, "fov": 58.0, "lift": 0.0}
			sound("creak", 0.6, 1.3)
		else:
			game.person.play("wave")
