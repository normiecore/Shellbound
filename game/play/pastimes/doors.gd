extends Pastime
## Round the side of the old shell, where nothing says to look, there is a bank with front doors in it, each the size of
## a biscuit. They have lights on. A touch on one knocks, and whoever lives there comes to see. Nobody ever mentions it.

const PLACE := "grass_shoulder"
const STAND := Vector2i(6, 6)
const MANY := 5
const LIVE := ["moss", "button", "berry", "reed", "button"]
const PAINTS := [Color("c8574a"), Color("d9a441"), Color("3f86a0"), Color("7a9a55"), Color("b9718f")]
const R := 0.105

var _shore: Shore
var _street: Node3D
var _doors: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _crabs: Array[Node3D] = []
var _out: Array[float] = []
var _stays: Array[float] = []
var _pressed := Vector2.INF
var _t := 0.0


func build() -> void:
	_shore = game.ashore.shores.get(PLACE)
	if _shore == null:
		return
	_street = Node3D.new()
	_shore.add_child(_street)
	var m := MeshKit.new(221)
	m.keep_shape = true
	var along := []
	var thick := []
	for i in 13:
		along.append(_spot(lerpf(-0.6, MANY - 0.4, i / 12.0), 4.66) + Vector3(0, 0.08, 0))
		thick.append(0.27 * (0.45 if i in [0, 12] else 1.0) + 0.02 * sin(i * 2.1))
	m.stuff = "grass"
	m.tube(along, thick, func(_u: float, _v: float, p: Vector3) -> Color: return Color("8a6a4c").lerp(Color("9a9450"), smoothstep(0.16, 0.24, p.y - along[6].y)), 12, 26)
	for i in MANY:
		var home := Transform3D(Basis(Vector3.UP, _faces(i)), _spot(i, 4.955) + Vector3(0, 0.115, 0))
		_homes.append(home)
		m.xf = home
		m.stuff = "stone"
		var ring := []
		for k in 17:
			ring.append(Vector3(cos(k * TAU / 16.0), sin(k * TAU / 16.0), 0) * (R + 0.012))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.020), Color("d9c9a8"), 6, 24)
		m.box(Vector3(0, -0.112, 0.055), Vector3(0.20, 0.025, 0.11), Color("c9b99a"), Vector3.ZERO, 0.004)
		m.stuff = ""
		m.glow = 0.75  # Somebody is in.
		m.ball(Vector3(0, 0, -0.045), Vector3(R, R, 0.02), Color("ffc877"), 14, 5)
		m.ball(Vector3(-0.150, 0.075, 0.035), Vector3(0.020, 0.028, 0.020), Color("ffd98c"), 8, 5)
		m.glow = 0.0
		m.stuff = "iron"
		m.stick(Vector3(-0.150, 0.110, 0.0), Vector3(-0.150, 0.105, 0.04), 0.006, Color("55565c"), 4)
		m.stuff = ""
		var a := MeshKit.new(222 + i)
		a.keep_shape = true
		a.stuff = "wood"
		a.ball(Vector3(R, 0, 0), Vector3(R, R, 0.016), PAINTS[i], 16, 6)
		a.stuff = "brass"
		a.ball(Vector3(R * 1.7, 0, 0.018), 0.011, Color("d9a94a"), 7, 5)
		a.stuff = ""
		var hinge := Node3D.new()
		hinge.transform = home * Transform3D(Basis.IDENTITY, Vector3(-R, 0, 0.004))
		_street.add_child(hinge)
		_quiet(game.look.put(a, hinge))
		_doors.append(hinge)
		_out.append(0.0)
		_stays.append(0.0)
	m.xf = Transform3D()
	_quiet(game.look.put(m, _street))
	_shore.set_far(true)


static func _quiet(node: MeshInstance3D) -> void:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _angle(i: float) -> float:
	return deg_to_rad(142.0 + 3.35 * i)


static func _faces(i: float) -> float:
	return PI * 0.5 - _angle(i)


func _spot(i: float, r: float) -> Vector3:
	var p := Headland.SHELL_MIDDLE + Vector3(cos(_angle(i)), 0, sin(_angle(i))) * r
	return Vector3(p.x, _shore.floor_at(Headland.SHELL_MIDDLE.x + cos(_angle(2.0)) * 5.2, Headland.SHELL_MIDDLE.z + sin(_angle(2.0)) * 5.2), p.z)


func _here() -> bool:
	return _shore != null and game.shore == _shore and "s_old_shell" in game.sim.state.secrets and game.sim.walked_in == ""


func gap_ashore(at: Vector2) -> float:
	return game.screen_gap(_shore.to_global(_homes[2].origin), at) * 1.4 if _here() else INF


func tap_ashore(at: Vector2, _origin: Vector3, _ray: Vector3) -> bool:
	if gap_ashore(at) > game.REACH:
		return false
	game.sound.play("step")
	game.walker.go([STAND] as Array[Vector2i], false, func() -> void:
		if game.walker.tile == STAND and may_begin(_shore):
			start())
	return true


func began() -> void:
	_pressed = Vector2.INF
	for i in MANY:
		var crab: Node3D = game.look.put_mesh(SmallCrabModels.get_mesh(LIVE[i], "little"), _street, Vector3.ZERO)
		_crabs.append(crab)
		_out[i] = 0.0
		_stays[i] = 0.0
	_place()
	var middle: Vector3 = _homes[2].origin
	game.person.rotation.y = atan2(middle.x - game.person.position.x, middle.z - game.person.position.z)
	look_from = {"at": func() -> Vector3: return _shore.to_global(middle + Vector3(0, 0.12, 0)), "yaw": _faces(2.0), "pitch": 0.16, "distance": 3.7, "fov": 38.0, "lift": 0.0}
	game.person.visible = false


func ended() -> void:
	game.person.visible = true
	for crab in _crabs:
		crab.queue_free()
	_crabs.clear()
	for i in MANY:
		_doors[i].rotation.y = _faces(i)


func step(dt: float) -> void:
	if not on:
		return
	_t += dt
	for i in MANY:
		_stays[i] = maxf(0.0, _stays[i] - dt)
		_out[i] = move_toward(_out[i], float(_stays[i] > 0.0), dt / 0.7)
	_place()


func _place() -> void:
	for i in _crabs.size():
		_doors[i].rotation.y = _faces(i) - 1.9 * smoothstep(0.0, 0.45, _out[i])
		var k := smoothstep(0.30, 1.0, _out[i])
		_crabs[i].visible = _out[i] > 0.1
		_crabs[i].transform = _homes[i] * Transform3D(Basis(Vector3.UP, 0.22 * sin(_t * 1.7 + i)).scaled(Vector3.ONE * SmallCrabModels.size_of("little") * 0.42), Vector3(0, -0.098 + 0.012 * absf(sin(_t * 6.0 + i)) * k, lerpf(-0.12, 0.075, k)))


func touched(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.pressed:
		_pressed = event.position
		return
	if event.canceled or not _pressed.is_finite() or event.position.distance_to(_pressed) > 20.0:
		return
	var best := -1
	var least: float = game.REACH * 1.3
	for i in MANY:
		var gap: float = game.screen_gap(_shore.to_global(_homes[i].origin), event.position)
		if gap < least:
			least = gap
			best = i
	if best < 0:
		return
	if _stays[best] > 0.0:
		_stays[best] = 0.0
		sound("door", 0.2, 1.9)
		return
	sound("knock", 0.3, 1.8)
	game.buzz(0.12)
	var was := best
	await get_tree().create_timer(0.45).timeout
	if not on:
		return
	_stays[was] = 9.0
	sound("crab", 0.25, 1.9 + 0.12 * was)
	game.sound.effect("note", pow(2.0, ([0, 4, 7, 9, 12][was] + 7) / 12.0), 0.12)
