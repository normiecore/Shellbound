class_name Room
extends Home
## The inside of a house. To everything that lifts, places, walks and lights it is a home like the one outside, with one
## level and nobody living in it. Drawn as a doll's house: the walls between the player and the room are left out.

const DOOR_ROW := {"room_hut": 2, "room_cottage": 3}  ## How far down the right-hand wall the door is, in tiles.

var level := ""
var style := "boards"
var below := "boards"  ## The look of the floor, one of the same.
var middle := Vector3.ZERO  ## Of the floor.
var _walls := {}
var _panes := {}
var _spill: MeshInstance3D
var _light := ""
var _finish: Array[Node] = []  ## The floor and the walls, which change with the room's look.


func build(look: Look, rules: Sim) -> void:
	_look = look
	sim = rules
	level = sim.state.home.terraces[0]
	_batch = Batch.new(look)
	add_child(_batch)
	add_child(_contact)
	var b := _bounds(level)
	wall_gap = 0.085
	middle = Vector3(b.get_center().x, TOP[level], b.get_center().y)
	dress()
	refresh()


## Puts up the floor and the walls in the look the room is saved with, in place of any that stood there.
func dress() -> void:
	for node in _finish:
		node.queue_free()
	_finish.clear()
	_walls.clear()
	_panes.clear()
	_light = ""
	var b := _bounds(level)
	style = Rooms.STYLES[clampi(int(sim.state.home.get("style", 0)), 0, Rooms.STYLES.size() - 1)]
	below = Rooms.STYLES[Rooms.floor_of(sim.state.home)]
	_finish.append(_look.put_mesh(RoomModels.ground(b.size, style, below), self, middle))
	_finish.append(_look.put_mesh(RoomModels.mat(), self, tile_middle(door_tile()) + Vector3(0.26, 0, 0), false))
	_spill = _look.put_mesh(null, self, middle, false)
	_finish.append(_spill)
	for side: String in RoomModels.SIDES:
		var turned := Basis(Vector3.UP, RoomModels.SIDES[side])
		var across: bool = side in ["back", "front"]
		var node := Node3D.new()
		node.transform = Transform3D(turned, middle - turned * Vector3(0, 0, (b.size.y if across else b.size.x) * 0.5))
		add_child(node)
		_finish.append(node)
		_walls[side] = node
		var long := _long(side)
		# They throw no shadow, or the room would lie in the dark.
		_look.put_mesh(RoomModels.wall(side, long, _door_at(), style), node, Vector3.ZERO, false)
		if RoomModels.window_of(side, long) != Vector2.ZERO:
			_panes[side] = _look.put_mesh(null, node, Vector3.ZERO, false)


func _long(side: String) -> float:
	var size := _bounds(level).size
	return size.x if side in ["back", "front"] else size.y


## How far along its wall the door is.
func _door_at() -> float:
	return DOOR_ROW[level] + 0.5 - Content.rect_of(level).size.y * 0.5


## The tile just inside the door.
func door_tile() -> Vector2i:
	var r := Content.rect_of(level)
	return Vector2i(r.end.x - 1, r.position.y + DOOR_ROW[level])


func door_points() -> Array[Vector3]:
	var wall := _bounds(level).end.x
	var on_mat := tile_middle(door_tile()) + Vector3(0.26, 0.03, 0)
	var out: Array[Vector3] = [on_mat]
	if _walls.right.visible:
		for y: float in [0.45, 0.9, 1.35]:
			out.append(Vector3(wall, on_mat.y + y, on_mat.z))
	return out


## How far a touch is from the nearest window that shows, in points.
func window_near(at: Vector2, view: View) -> float:
	var out := INF
	for side: String in _panes:
		if _walls[side].visible:
			out = minf(out, view.unproject_position(_walls[side].global_transform * RoomModels.window_at(side, _long(side))).distance_to(at))
	return out


## The bare wall that a touch falls on, or "".
func wall_under(origin: Vector3, ray: Vector3) -> String:
	for side: String in _walls:
		if not _walls[side].visible:
			continue
		var back: Transform3D = _walls[side].global_transform.affine_inverse()
		var from := back * origin
		var way := back.basis * ray
		if way.z < -0.001:
			var at := from - way * (from.z / way.z)
			if absf(at.x) < _long(side) * 0.5 and at.y > 0.0 and at.y < RoomModels.TALL:
				return side
	return ""


## New walls go up one after another.
func raise_walls() -> void:
	var after := 0.0
	for side: String in _walls:
		if _walls[side].visible:
			_walls[side].scale.y = 0.02
			_walls[side].create_tween().tween_property(_walls[side], "scale:y", 1.0, 0.45).set_delay(after).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			after += 0.12


## Leaves out the walls that are between the camera and the room.
func look_from(eye: Vector3) -> void:
	for side: String in _walls:
		var node: Node3D = _walls[side]
		node.visible = (node.transform.affine_inverse() * to_local(eye)).z > 0.0
	show_hung()


func wall_shows(tile: Vector2i, side: int) -> bool:
	if Inner.kind_at(sim, tile, side) != "":
		return _inner_shows(tile, side)
	return _walls[["back", "right", "front", "left"][side]].visible


## What the windows show, and the light on the floor.
func light_up(light: String) -> void:
	if light == _light:
		return
	_light = light
	for side: String in _panes:
		_panes[side].mesh = RoomModels.pane(side, _long(side), light)
	_spill.mesh = RoomModels.spill(_bounds(level).size, below, light)


## After dark there is always a little warmth in here, even without a lamp.
func lamps() -> Array[Vector4]:
	var out := super()
	var w := global_transform * (middle + Vector3(0, 1.9, 0))
	out.push_front(Vector4(w.x, w.y, w.z, 0.75 if out.is_empty() else 0.40))
	return out


# --- Nobody else lives in here ------------------------------------------------------------------------------------------


func show_animals() -> void:
	pass


func show_frost(_on: bool) -> void:
	pass


func open_terrace(_id: String) -> void:
	pass


func call_to_drink(_bowl: Vector2i, _seconds: float) -> void:
	pass


func animate(_time: float, dt: float, _watcher: Vector3, _night: bool, _crab_is_moving: bool) -> void:
	_batch.step(dt, things)
