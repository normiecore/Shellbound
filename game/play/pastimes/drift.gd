extends Pastime
## The red boat beside the jetty in Washing Cove is only tied with one rope, and it is a long one. Nobody says a word about
## it, here or anywhere else: it is for whoever wonders whether they could get in. It goes out as far as the crab and no
## further. There is nothing to row with and nothing to do. A touch rocks it. The button pulls it in again.

const PLACE := "washing_cove"
const MOORED := Vector3(-3.4, 0.2, 6.4)
const TURNED := 0.2
const POST := Vector3(-1.05, 0.45, 6.9)  ## Where the rope is tied.
const STAND := Vector2i(7, 14)
const OUT := Vector3(-5.2, 0.2, 10.4)
const BOW := Vector3(0, 0.74, -1.52)
const HOPS := 0.7  ## Seconds to get in,
const GOES := 9.0  ## and to get there.

enum { WAITING, HOPPING, OUT_THERE }

var stage := WAITING
var beach: Shore
var _boat: Node3D
var _rope: Array[Node3D] = []
var _t := 0.0
var _gone := 0.0  ## How far out it is, from 0 to 1.
var _spin := 0.0
var _turned := 0.0
var _rock := 0.0
var _pressed := Vector2.ZERO
var _slid := 0.0


func build() -> void:
	beach = game.ashore.shores.get(PLACE)
	if beach == null:
		return
	var m := MeshKit.new(197)
	Scenery.boat(m, Vector3.ZERO, 0.0, Color("c9533c"))
	_boat = game.look.put(m, beach, MOORED)
	for i in 8:
		var r := MeshKit.new(1)
		r.stick(Vector3(0, 0, 0), Vector3(0, 0, 1), 0.022, Color("e2cfa4"), 5)
		var piece: Node3D = game.look.put(r, beach, POST, false)
		piece.set_meta("no_shadow", true)
		piece.visible = false
		_rope.append(piece)
	_place()


func begin() -> void:
	stage = WAITING
	_gone = 0.0
	_turned = 0.0
	if is_instance_valid(_boat):
		_place()


func gap_ashore(at: Vector2) -> float:
	if beach == null or game.shore != beach or not is_instance_valid(_boat):
		return INF
	var least := INF
	for along: float in [-1.1, 0.0, 1.1]:  # All of it, not only the middle.
		least = minf(least, game.screen_gap(beach.global_transform * (_boat.transform * Vector3(0, 0.3, along)), at))
	return least * 1.3  # Whatever stands before it goes first.


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH * 1.3:
		return false
	game.sound.play("step")
	game.walker.go([STAND] as Array[Vector2i], false, func() -> void:
		if may_begin(beach) and game.walker.tile == STAND:
			start())
	return true


func began() -> void:
	stage = HOPPING
	_t = 0.0
	_spin = 0.0
	look_from = {"at": func() -> Vector3: return beach.global_transform * (_boat.position + Vector3(0, 0.9, 0)), "yaw": 3.0, "pitch": 0.32, "distance": 8.0, "fov": 52.0, "lift": 0.5, "clear": true}


func ended() -> void:
	stage = WAITING
	_gone = 0.0
	_turned = 0.0
	game.person.action = ""
	game.person.gesture = ""
	game.person.rotation = Vector3(0, PI, 0)
	_place()
	if game.shore:
		game.walker.enter(STAND, game.shore.at, game.shore.can_walk)


## The button: hand over hand along the rope, with the eyes shut for the dull part.
func back() -> void:
	game.view.blink()
	sound("rope", 0.6, 1.0)
	leave()


func step(dt: float) -> void:
	if beach == null or game.shore != beach:
		return
	_t += dt
	_rock = move_toward(_rock, 0.0, dt * 0.25)
	if not on:
		_place()
		return
	var person: PersonModel = game.person
	if stage == HOPPING:
		var k := 1.0 if game.view.still else clampf(_t / HOPS, 0.0, 1.0)
		person.position = beach.at(STAND).lerp(_seat(), k) + Vector3(0, 1.6 * k * (1.0 - k), 0)
		person.rotation.y = -PI * 0.5
		if k >= 1.0:
			stage = OUT_THERE
			_t = 0.0
			_rock = 1.0
			person.action = "recline"
			sound("splash", 0.35, 1.2)
			sound("creak", 0.4, 1.1)
			game.buzz(0.25)
			look_from = {"at": func() -> Vector3: return beach.global_transform * (_boat.position + Vector3(0, 1.6, 1.0)), "yaw": 3.75, "pitch": 0.14, "distance": 9.0, "fov": 60.0, "lift": 0.0, "clear": true}
	else:
		_gone = 1.0 if game.view.still else minf(_gone + dt / GOES, 1.0)
		_spin = (_spin - _turned * dt * 1.6) * exp(-dt * 0.35)  # It swings on its rope, and settles.
		_turned += _spin * dt
	_place()
	if stage == OUT_THERE:
		person.position = _seat()
		person.rotation = Vector3(0, _boat.rotation.y, 0)


func _seat() -> Vector3:
	return _boat.transform * Vector3(0, 0.06, -0.35)


func _place() -> void:
	var time: float = game.time()
	var way := smoothstep(0.0, 1.0, _gone)
	var calm := 0.35 if game.view.still else 1.0
	_boat.position = MOORED.lerp(OUT, way) + Vector3(sin(time * 0.31) * 0.35 * way, 0.035 * sin(time * 1.2) * calm, cos(time * 0.27) * 0.25 * way)
	_boat.rotation = Vector3((0.035 * sin(time * 1.05) + 0.16 * _rock * sin(time * 3.4)) * calm, TURNED + _turned, 0.03 * sin(time * 0.8) * calm)
	# The rope hangs from the post into the water, and shows only while it is paying out.
	var bow: Vector3 = _boat.transform * BOW
	for i in _rope.size():
		var a := _along(bow, i / 8.0)
		var b := _along(bow, (i + 1) / 8.0)
		_rope[i].visible = on
		if a.distance_to(b) > 0.01:
			_rope[i].transform = Transform3D(Basis.looking_at(a - b, Vector3.UP) * Basis.from_scale(Vector3(1, 1, a.distance_to(b))), a)


func _along(bow: Vector3, k: float) -> Vector3:
	var p := POST.lerp(bow, k)
	p.y -= 1.0 * k * (1.0 - k)
	return p


func pose_crab(crab: CrabModel) -> void:
	crab.stare = 1.0
	crab.wander = -1
	crab.look_at_point(game.person.face(), 0.3)


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pressed = event.position
		_slid = 0.0
	elif event is InputEventScreenDrag:
		_slid = maxf(_slid, event.position.distance_to(_pressed))
		if stage == OUT_THERE and _slid > game.TAP_SLIP:  # A look round.
			look_from.yaw -= event.relative.x * 0.004
			look_from.pitch = clampf(look_from.pitch + event.relative.y * 0.003, 0.02, 0.9)
	elif event is InputEventScreenTouch and stage == OUT_THERE and _slid <= game.TAP_SLIP and not event.canceled:
		_rock = 1.0
		_spin += 0.7
		sound("splash", 0.3, 1.3)
		game.buzz(0.2)
		if _gone > 0.7 and game.crab.happy <= 0.0:
			game.crab.happy = 3.0
			game.sound.effect("crab_yes", 1.0, 0.5)
