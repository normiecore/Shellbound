class_name SeaLumps
extends Node
## The lump that the sea has left at the water's edge, until it is in the satchel. What is in it and when the next one
## comes is in core/sea_finds.gd. It lies in the shallows wherever the crab rests, one step from dry sand.
##
## It is never seen to appear. It is there when the crab gets to a place, or when somebody sets off down to the beach, or it
## comes while nobody is looking that way.

## The tile to pick it up from, and the way the water is from there. Each is low sand that runs gently into the sea, near where
## one steps ashore, with nothing of its own on it and clear of the crab. sea_lumps_test.gd looks at every one.
const EDGES := {
	"long_sand": [[13, 13, 0, 1], [14, 13, 0, 1], [1, 12, 0, 1]],
	"river_mouth": [[4, 14, 1, 0], [15, 14, -1, 0]],
	"grass_shoulder": [[11, 14, 0, 1], [8, 14, 0, 1], [4, 15, -1, 0]],
	"sounding_caves": [[13, 14, 0, 1], [14, 13, 0, 1], [9, 13, -1, 0]],
	"washing_cove": [[2, 12, 0, 1], [1, 12, 0, 1], [11, 12, 0, 1]],
}
const OUT := [0.46, 0.52, 0.58, 0.64, 0.70]  ## How far from the middle of that tile it lies: the first that is under water. The feet of whoever stands there stay clear of it.
const SHALLOW := -0.07
const HIGH := 0.18  ## Its middle, for a finger.
const EVERY := 0.5

var game: Node
var _node: Node3D
var _tile := Vector2i(-99, 0)
var _beach: Shore
var _laid := ""  ## Which lump it is and at which stop.
var _stop := ""  ## The stop that was looked over last.
var _nowhere := false  ## There is one, and this beach has no place for it.
var _busy := false
var _mode := -1
var _look_in := 0.0


func _init(main: Node) -> void:
	game = main


## A new visit, or another home.
func begin() -> void:
	_clear()
	_stop = ""
	_look_in = 0.0
	_busy = false


func step(dt: float) -> void:
	var sets_off: bool = game.mode == game.Mode.MOVING and _mode != game.Mode.MOVING and game.shore == null
	_mode = game.mode
	_look_in -= dt
	if _look_in <= 0.0 or sets_off:
		_look_in = EVERY
		_look_over(sets_off)
	_catch_light()


func _clear() -> void:
	if is_instance_valid(_node):
		_node.queue_free()
	_node = null
	_tile = Vector2i(-99, 0)
	_laid = ""


func _look_over(sets_off: bool) -> void:
	var sim: Sim = game.sim
	if _busy or sim.is_walking() or game.is_coming_in():
		return
	var stop := "%s %s" % [sim.state.crab.place, sim.state.crab.walks]
	var just_here := stop != _stop
	_stop = stop
	_nowhere = false
	if not SeaFinds.is_ashore(sim) or game.together.away.on():
		_clear()
		return
	var it := SeaFinds.lump(sim)
	var which := "%s %s %d" % [stop, it.id, int(it.n)]
	if which == _laid:
		return
	_clear()
	var edge := _edge(game.ashore.land(), which)
	_nowhere = edge.is_empty()
	if _nowhere:
		return
	var at := _lies(game.ashore.land(), edge)
	if just_here or sets_off or not _is_seen(game.ashore.land().global_transform * at):
		_lay(Vector2i(edge[0], edge[1]), at)
		_laid = which


func _lay(tile_: Vector2i, at: Vector3) -> void:
	_beach = game.ashore.land()
	_tile = tile_
	_node = Node3D.new()
	_beach.add_child(_node)
	_node.position = at
	_node.rotation.y = 0.6 * sin(tile_.x * 2.0 + tile_.y)
	Gather.edge(game.look.put_mesh(LumpModels.ashore(), _node), game.look)
	var star := Shore._star()
	star.name = "star"
	star.position = Vector3(0, 0.62, 0)
	star.visible = false
	_node.add_child(star)
	if _beach.is_far:
		for part: GeometryInstance3D in _node.find_children("*", "GeometryInstance3D", true, false):
			game.look.set_far(part)


## One of the places on this beach that is free now, the same for the whole of a stop, or [].
func _edge(beach: Shore, which: String) -> Array:
	var all: Array = EDGES.get(beach.place, [])
	var from := absi(hash(which))
	for i in all.size():
		var edge: Array = all[(from + i) % all.size()]
		if _is_free(beach, Vector2i(edge[0], edge[1])):
			return edge
	return []


func _is_free(beach: Shore, at: Vector2i) -> bool:
	var close := func(t: Vector2i) -> bool: return maxi(absi(t.x - at.x), absi(t.y - at.y)) <= 1
	return beach.can_walk(at) and not (beach.berg and Iceberg.has(at)) and not close.call(game.tides.tile()) and not game.crabs.lying_at().any(close)


static func _lies(beach: Shore, edge: Array) -> Vector3:
	var foot := beach.at(Vector2i(edge[0], edge[1]))
	var at := Vector3.ZERO
	for out: float in OUT:
		at = foot + Vector3(edge[2], 0, edge[3]) * out
		at.y = beach.floor_at(at.x, at.z) - 0.02
		if at.y < SHALLOW:
			break
	return at


## Whether somebody would see it come.
func _is_seen(at: Vector3) -> bool:
	return [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0.6, 0)].any(func(by: Vector3) -> bool: return game.view.is_position_in_frustum(at + by))


func _catch_light() -> void:
	if not is_instance_valid(_node):
		return
	var star: Node3D = _node.get_node("star")
	if _busy:
		star.visible = false
	elif game.nipper.asks_for("lump"):
		game.nipper.shine(star)
	else:
		var s := (fposmod(game.time() + 0.6, 3.4) - 1.1) / 0.85
		star.visible = s > 0.0 and s < 1.0
		star.scale = Vector3.ONE * maxf(0.01, sin(clampf(s, 0.0, 1.0) * PI))


## Where to stand for it, for Nipper.
func tile() -> Vector2i:
	return _tile if is_instance_valid(_node) else Vector2i(-99, 0)


## Whether an idea about fetching it would lead somewhere. Not on a beach without a place for it, nor until it has been laid
## there for somebody who is on it already.
func can_be_fetched() -> bool:
	return not _nowhere and (game.shore == null or tile().x > -90)


## How far a touch is from it, or INF when it is too far or there is nothing.
func gap(at: Vector2) -> float:
	if not is_instance_valid(_node) or _busy or game.shore == null or game.sim.walked_in != "" or game.together.away.on():
		return INF
	var away: float = game.screen_gap(_node.global_position + Vector3(0, HIGH, 0), at)
	return away if away < game.REACH * 1.15 else INF


func tap_ashore(at: Vector2) -> bool:
	if gap(at) == INF:
		return false
	game.sound.play("tap")
	game.walker.go([_tile] as Array[Vector2i], false, _reach)
	return true


func _reach() -> void:
	if _busy or not is_instance_valid(_node) or game.shore != _beach or not SeaFinds.is_ashore(game.sim):
		return
	_busy = true
	var way: Vector3 = _node.global_position - game.person.global_position
	game.person.rotation.y = atan2(way.x, way.z) - game.shore.rotation.y
	game.person.action = "pick"
	await get_tree().create_timer(0.45).timeout
	if game.person.action == "pick":
		game.person.action = ""
	_busy = false
	if not is_instance_valid(_node) or game.shore != _beach:
		return
	var it := SeaFinds.lump(game.sim)
	if not SeaFinds.take(game.sim):
		return
	game.sound.effect("splash", 0.9, 0.7)
	game.sound.play("pick")
	game.hands.puff(_node.global_position * Vector3(1, 0, 1), 0.5)
	var node := _node
	_node = null
	_clear()
	node.get_node("star").queue_free()
	game.into_satchel(node, node.queue_free)
	_tell(it)
	game.save()


## What it looks like under all that, the first time there is one of its kind, and once ever where it is cleaned.
func _tell(it: Dictionary) -> void:
	var said: Dictionary = game.words.sea_lumps
	var told: Dictionary = SeaFinds.of(game.sim).told
	if int(it.n) > 0:
		game.hud.got(said.name)
		return
	var line: String = SeaFinds.all()[it.id].crusted
	if not told.has("where"):
		told.where = true
		line += " " + said.where
		for idea: String in ["lump", "lump_home", "lump_clean", "lump_mend"]:  # He has said it now, and needn't explain it again.
			game.nipper.knows(idea)
			game.sim.mark_seen(Arrivals.GOT + Tasks.LUMP + ":" + idea)
	game.nipper.say(line)


# --- From the satchel ---------------------------------------------------------------------------------------------------


## Over to the workbench with it, as a touch on the bench does, or to whatever comes before that.
func to_bench() -> void:
	game.hud.cloth.open = false
	if game.travel.seated:
		game.travel.leave()
	var bench := _bench()
	if bench.is_empty() and game.rooms.on():
		await game.rooms.leave()
		if game.rooms.on() or game.mode != game.Mode.HOME:
			return
		bench = _bench()
	if not bench.is_empty():
		game.uses.touch(bench, game.hands.finger)
		return
	var house := Rooms.house_with(game.sim, SeaFinds.BENCH)
	if house.has("uid"):
		game.nipper.say(game.words.guide.lump_inside.say)
		game.nipper.point_out(int(house.uid))
	elif not house.is_empty():
		game.satchel.open("", house.id)
	else:
		game.satchel.open("" if game.sim.stored_count(SeaFinds.BENCH) > 0 else "making", SeaFinds.BENCH)


func _bench() -> Dictionary:
	for item: Dictionary in game.sim.state.home.items:
		if item.id == SeaFinds.BENCH:
			return item
	return {}
