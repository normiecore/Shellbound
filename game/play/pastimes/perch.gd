extends Pastime
## Two planks hung from the dead tree at River Mouth, level with the garden while the crab rests beside it. Nobody says a
## word about them, here or anywhere else: they are for whoever wonders whether it would hold. From there the player sees
## the crab as everybody else always has, from outside. A touch on it, and they wave at each other.

const ACROSS := 1.15  ## Seconds for the jump.
const WAVES := [[0.0, 0.0], [0.7, 1.0], [2.9, 1.0], [3.8, 0.0]]

enum { WALKING, OVER, THERE, HOMEWARD }

var stage := WALKING
var _tile := Vector2i.ZERO
var _t := 0.0
var _from := Vector3.ZERO
var _wave := 99.0
var _swing := 0.0
var _pressed := Vector2.ZERO
var _slid := 0.0
var _run := 0


func _tree() -> Shore:
	return game.ashore.shores.river_mouth


## Where they sit, in the world: on the end nearest home, with their legs over it.
func _seat() -> Vector3:
	return _tree().transform * (Shore.PLANKS + Vector3(0, -0.25, 0.78))


func _in_reach() -> bool:
	return not game.crab_is_moving() and game.sim.state.crab.place == "river_mouth" and game.shore == null and game.ashore.near == 0.0


func gap_to(at: Vector2) -> float:
	var best := INF
	for x: float in [-0.7, 0.0, 0.7]:
		best = minf(best, game.screen_gap(_tree().transform * (Shore.PLANKS + Vector3(0, 0.1, x)), at))
	return best


func tap_home(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if not _in_reach() or gap_to(at) > minf(game.REACH, game.ashore.hook_gap(at)):
		return false
	if not game.is_sure():
		return true
	var spot: Vector3 = game.home.to_local(_seat())
	var best := Vector2i(-99, 0)
	var least := INF
	for x in 6:
		for y in 6:
			var gap: float = game.home.tile_middle(Vector2i(x, y)).distance_to(spot)
			if gap < least and game.open_at_home(Vector2i(x, y)):
				least = gap
				best = Vector2i(x, y)
	if best.x < 0:
		return false
	game.walker.go([best] as Array[Vector2i], false, func() -> void:
		if _in_reach() and game.mode == game.Mode.HOME and not game.hud.is_open() and game.walker.tile == best:
			start())
	return true


func began() -> void:
	_run += 1
	_tile = game.walker.tile
	_from = game.home.tile_middle(_tile)
	_t = 0.0
	_wave = 99.0
	stage = OVER
	_look()
	_face(_seat())
	game.sound.play("step")


func ended() -> void:
	_run += 1
	stage = WALKING
	_claw_down()
	game.person.action = ""
	game.person.gesture = ""
	game.walker.enter(_tile, game.home.tile_middle, game.open_at_home)


## The button takes them back the way they came.
func back() -> void:
	if stage == THERE:
		_hop_home()


func _hop_home() -> void:
	stage = HOMEWARD
	_t = 0.0
	_claw_down()
	_wave = 99.0
	game.person.action = ""
	_face(game.home.to_global(_from))
	game.sound.play("step")


func _face(at: Vector3) -> void:
	var way: Vector3 = game.home.to_local(at) - game.person.position
	game.person.rotation = Vector3(0, atan2(way.x, way.z), 0)


## Past them, to the crab with everything on its back.
func _look() -> void:
	look_from = {"at": func() -> Vector3: return game.home.to_global(Vector3(3.0, 11.2, 6.2)), "yaw": 0.85, "pitch": 0.08, "distance": 24.0, "fov": 55.0, "lift": 0.0}


func step(dt: float) -> void:
	if not on:
		return
	if game.crab_is_moving():
		leave()
		return
	_t += dt
	var there := _seat() + Vector3(0, 0.0, 0)
	var here: Vector3 = game.home.to_global(_from)
	match stage:
		OVER, HOMEWARD:
			var k := 1.0 if game.view.still else clampf(_t / ACROSS, 0.0, 1.0)
			var a := here if stage == OVER else there
			var b := there if stage == OVER else here
			game.person.global_position = a.lerp(b, k) + Vector3(0, 1.5 * sin(k * PI), 0)
			if k >= 1.0:
				if stage == HOMEWARD:
					leave()
					return
				stage = THERE
				_swing = 1.0
				sound("wood", 0.7, 0.8)
				sound("creak", 0.6, 0.9)
				game.buzz(0.5)
				game.person.action = "sit"
				_face(game.crab.global_position)
		THERE:
			game.person.global_position = there + Vector3(0, -0.10 * exp(-_t * 2.0) * sin(minf(_t * 9.0, PI)) if _t < 1.0 else 0.0, 0)
	_wave += dt


func _claw_down() -> void:
	game.crab.tap_claw = 0.0
	game.crab.clack[1] = 0.0


## Called by main.gd just before the crab moves.
func pose_crab(crab: CrabModel) -> void:
	crab.lean = 0.0
	crab.sit = 0.0
	crab.stare = 1.0
	crab.peek = 0.9
	crab.wander = -1
	for i in 2:
		crab.duck[i] = 0.0
	crab.tap_side = 1  # The large one, on their side.
	crab.tap_claw = 0.0
	for i in WAVES.size() - 1:
		if _wave >= WAVES[i][0] and _wave <= WAVES[i + 1][0]:
			crab.tap_claw = lerpf(WAVES[i][1], WAVES[i + 1][1], smoothstep(WAVES[i][0], WAVES[i + 1][0], _wave)) * (1.0 - 0.05 * (1.0 + sin(_wave * 7.0)))
	crab.clack[1] = crab.tap_claw * maxf(0.0, sin(_wave * 7.0))
	crab.look_at_point(game.person.global_position + Vector3(0, 0.8, 0), 0.3)


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if stage == THERE and _slid > game.TAP_SLIP:  # A look round.
			look_from.yaw = clampf(look_from.yaw - event.relative.x * 0.004, 0.2, 1.3)
			look_from.pitch = clampf(look_from.pitch + event.relative.y * 0.003, -0.02, 0.7)
	elif event is InputEventScreenTouch and stage == THERE and _slid <= game.TAP_SLIP and not event.canceled:
		_answer(event.position)


func _answer(at: Vector2) -> void:
	var from: Vector3 = game.view.project_ray_origin(at)
	var way: Vector3 = game.view.project_ray_normal(at)
	if gap_to(at) < game.REACH:
		sound("creak", 0.4, 1.1)
		_t = 0.0
		return
	if game.home.tile_under(from, way) != null and game.crab.touched(from, way).get("what", "") not in ["eye", "claw", "face"]:
		_hop_home()
		return
	if _wave < WAVES[-1][0]:
		return
	game.person.play("wave")
	var run := _run
	await get_tree().create_timer(1.0).timeout
	if run == _run and stage == THERE:
		_wave = 0.0
		game.crab.happy = 3.0
		game.sound.effect("crab_yes", 1.0, 0.6)
		game.buzz(0.3)
