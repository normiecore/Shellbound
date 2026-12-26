class_name TeaTable
extends Node
## Tea at a dining table: the pot in the middle tips over a cup at every place without a dish, and whoever sits there
## drinks. The pot itself is kept on the table (Tea.pot_on). The cups and what is in them are only here for as long as
## somebody has tea, and are never saved. Tea never goes cold, and nothing here hurries anybody.

signal poured(table: Dictionary, blend: String)

const Models := preload("res://look/models/home/dining.gd")
const SIPS := 4  ## Out of a full cup.
const POURS := 2.0  ## Seconds the whole pouring takes, or a little more at a long table.
const MOVES := 0.26  ## Seconds from one cup to the next.
const HIGH := 0.20  ## How far over a cup the spout is.
const TIP := -0.62

var game: Node
var _table := {}
var _was := ""  ## How the table stood when the cups were put on it.
var _blend := ""
var _color := Color.WHITE
var _cups := {}  ## Place: {node, full: how much the pot has given or somebody has left, shown: how much is drawn}.
var _holder: Node3D  ## All of it, in the home, where the table is.
var _tea: MultiMeshInstance3D  ## What is in the cups, drawn at once.
var _pouring: Tween
var _pot: Node3D  ## The one that is up in the air.
var _homes := 0


func _init(main: Node) -> void:
	game = main


## Whether there is tea on this table: cups, and something in one of them.
func is_on(table: Dictionary) -> bool:
	return not _table.is_empty() and not table.is_empty() and int(table.get("uid", -1)) == int(_table.uid) and _cups.values().any(func(cup: Dictionary) -> bool: return cup.full > 0.0)


func blend() -> String:
	return _blend


func color() -> Color:
	return _color


## The table that has cups on it, or {}.
func table() -> Dictionary:
	return _table


func is_pouring() -> bool:
	return _pouring != null and _pouring.is_valid()


func cup_at(place: int) -> bool:
	return _cups.has(place)


## Whether there is any left in the cup at a place.
func is_left(place: int) -> bool:
	return cup_at(place) and _cups[place].full > 0.0


## Where the cup at a place stands, in the world. Without one, where it would.
func cup_spot(place: int) -> Vector3:
	if cup_at(place) and is_instance_valid(_cups[place].node):
		return _cups[place].node.global_position
	return Vector3.ZERO


## Whoever has the cup in their hand takes it off the table for that long. The tea goes with it.
func lift(place: int, up: bool) -> void:
	if cup_at(place):
		_cups[place].node.visible = not up
		_draw_tea()


## Somebody drinks from the cup at a place. False if there was nothing in it.
func sip(place: int) -> bool:
	if not is_left(place):
		return false
	var left: float = _cups[place].full - 1.0 / SIPS
	_cups[place].full = left if left > 0.01 else 0.0
	return true


## The pot comes round again.
func top_up(place: int) -> void:
	if not cup_at(place) or is_pouring() or _cups[place].full >= 1.0:
		return
	_pour([place])


## A cup at every place without a dish, and the pot fills one after the other.
func fill(at_table: Dictionary, leaves: Array) -> void:
	clear()
	var node: Node3D = game.home.things.get(int(at_table.get("uid", -1)))
	if at_table.get("id", "") not in Meals.TABLES or node == null:
		return
	_table = at_table
	_was = _stands()
	_homes = game.homes
	_blend = Tea.blend(leaves)
	_color = Tea.color(leaves)
	_holder = Node3D.new()
	game.home.add_child(_holder)
	_holder.transform = Transform3D(Basis(Vector3.UP, node.rotation.y).scaled(Vector3.ONE * House.scale_under(game.sim, at_table)), node.position)
	var slots: Array = Models.SLOTS[at_table.id]
	for place in slots.size():
		if Holds.on(at_table)[place] == null:
			var cup: Node3D = game.look.put_mesh(Models.tea_cup(place), _holder, slots[place], false)
			cup.rotation.y = 0.35 if place < slots.size() / 2 else PI + 0.35  # The handle to the right hand of whoever sits there.
			_cups[place] = {"node": cup, "full": 0.0, "shown": 0.0}
	if _cups.is_empty():
		clear()
		return
	_tea = MultiMeshInstance3D.new()
	_tea.multimesh = MultiMesh.new()
	_tea.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_tea.multimesh.mesh = Models.tea_top(_color)
	_tea.multimesh.instance_count = slots.size()
	_tea.material_override = game.look.paint
	_tea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tea.custom_aabb = AABB(Vector3(-1.5, 0.5, -0.6), Vector3(3.0, 0.6, 1.2))
	_holder.add_child(_tea)
	_draw_tea()
	_pour(_round(), func() -> void: poured.emit(_table, _blend))


## All of it goes. The pot stays where it is.
func clear() -> void:
	if _pouring != null:
		_pouring.kill()
		_pouring = null
	_put_down()
	if is_instance_valid(_holder):
		_holder.queue_free()
	_holder = null
	_tea = null
	_cups = {}
	_table = {}
	_blend = ""


## Once a frame: what has been poured or drunk is seen to rise or sink, and with the table gone there are no cups.
func step(dt: float) -> void:
	if _table.is_empty():
		return
	if not is_instance_valid(_holder) or _homes != game.homes or _holder.get_parent() != game.home or game.shore != null or not is_same(game.sim.by_uid(int(_table.uid)), _table) or _stands() != _was:
		clear()
		return
	var on := Holds.on(_table)
	var moved := false
	for place: int in _cups.keys():
		var cup: Dictionary = _cups[place]
		if on[place] != null:  # A dish has been laid there.
			cup.node.queue_free()
			_cups.erase(place)
			moved = true
		elif cup.shown != cup.full:
			cup.shown = move_toward(cup.shown, cup.full, dt * 2.4)
			moved = true
	if moved:
		_draw_tea()
	if _cups.is_empty():
		clear()


## Which table it is, where, and whether there is a pot on it.
func _stands() -> String:
	return "%s %s %s %s" % [_table.id, _table.tile, _table.turn, not Tea.pot_on(_table).is_empty()]


func _draw_tea() -> void:
	for place in _tea.multimesh.instance_count:
		var cup: Dictionary = _cups.get(place, {})
		var there: bool = not cup.is_empty() and cup.node.visible
		_tea.multimesh.set_instance_transform(place, Transform3D(Basis.IDENTITY, cup.node.position if there else Vector3.ZERO) * Models.tea_in(cup.shown if there else 0.0))


## The places with a cup, in the order the pot goes round: along the edge, so that it needn't cross what stands beside it.
func _round() -> Array:
	var slots: Array = Models.SLOTS[_table.id]
	var vase: Vector3 = Models.VASE_AT[_table.id]
	var from := atan2(vase.z, vase.x)
	var out := _cups.keys()
	out.sort_custom(func(a: int, b: int) -> bool: return fposmod(atan2(slots[a].z, slots[a].x) - from, TAU) < fposmod(atan2(slots[b].z, slots[b].x) - from, TAU))
	return out


## Lifts the pot, tips it over each of these cups, and sets it down again. Then does `then`.
func _pour(places: Array, then := Callable()) -> void:
	var node: Node3D = game.home.things.get(int(_table.uid))
	_pot = node.get_node_or_null("teapot") if node else null
	_pouring = _holder.create_tween()
	if _pot == null or game.view.still:  # Less movement: the cups fill, and that is all.
		_pot = null
		for place: int in places:
			_pouring.tween_callback(_fill_cup.bind(place))
			_pouring.tween_interval(0.25)
	else:
		_pot.set_meta("rest", _pot.transform)
		var runs := maxf(0.24, (POURS - MOVES) / places.size() - MOVES)
		var from: Transform3D = _pot.transform
		for place: int in places:
			var over := _over(place)
			_pouring.tween_method(_carry.bind(from, over, 0.10), 0.0, 1.0, MOVES).set_trans(Tween.TRANS_SINE)
			var tipped := over * Transform3D(Basis(Vector3.BACK, TIP), Vector3.ZERO)
			tipped.origin += over * Models.SPOUT - tipped * Models.SPOUT  # It turns about its spout.
			_pouring.tween_method(_carry.bind(over, tipped, 0.0), 0.0, 1.0, 0.10)
			_pouring.tween_callback(_run.bind(place, tipped * Models.SPOUT, runs))
			_pouring.tween_interval(runs)
			from = tipped
		_pouring.tween_method(_carry.bind(from, _pot.transform, 0.10), 0.0, 1.0, MOVES + 0.1).set_trans(Tween.TRANS_SINE)
	_pouring.tween_callback(func() -> void:
		_put_down()
		_pouring = null
		if then.is_valid():
			then.call())


## The pot upright beside a cup, on the side of its own place, with the spout over it.
func _over(place: int) -> Transform3D:
	var at: Array = Models.POT_AT[_table.id]
	var cup: Vector3 = Models.SLOTS[_table.id][place]
	var way: Vector3 = (cup - at[0]) * Vector3(1, 0, 1)
	var out := Transform3D(Basis(Vector3.UP, atan2(-way.z, way.x)).scaled(Vector3.ONE * at[2]), Vector3.ZERO)
	out.origin = cup + Vector3(0, 0.12 + HIGH, 0) - out * Models.SPOUT
	return out


func _carry(k: float, from: Transform3D, to: Transform3D, hop: float) -> void:
	if is_instance_valid(_pot):
		_pot.transform = from.interpolate_with(to, k)
		_pot.position.y += hop * sin(k * PI)


func _run(place: int, from: Vector3, seconds: float) -> void:
	if not cup_at(place):
		return
	_fill_cup(place)
	var to: Vector3 = _cups[place].node.position + Vector3(0, 0.07, 0)
	var stream: MeshInstance3D = game.look.put_mesh(preload("res://look/models/home/kitchen.gd").stream(from, to, _color), _holder, Vector3.ZERO, false)
	var t := stream.create_tween()
	t.tween_interval(seconds)
	t.tween_callback(stream.queue_free)


func _fill_cup(place: int) -> void:
	if cup_at(place):
		_cups[place].full = 1.0
		game.furniture.sets.dining.sound("pour", "water", 1.5, 0.6)


func _put_down() -> void:
	if is_instance_valid(_pot) and _pot.has_meta("rest"):
		_pot.transform = _pot.get_meta("rest")
	_pot = null
