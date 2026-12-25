class_name Home
extends Node3D
## The home on the crab's back: terraces, everything placed on them, and whoever has moved in.
## It draws what the rules say is there. The floor above a terrace is HouseView.STOREY higher. Tile (0, 0) is the back left corner of the first terrace.

const TOP := {"above_terrace_1": 12.0, "above_terrace_2": 13.05, "above_terrace_3": 14.1, "terrace_1": 9.7, "terrace_2": 10.75, "terrace_3": 11.8, "room_hut": 9.7, "room_cottage": 9.7}
const FRONT := 4.3  ## Where the front edge of the first terrace is, towards the crab's face.
const MARGIN := 0.42
const LADDER := Vector3(3.05, 9.7, 4.0)

var sim: Sim
var things := {}  ## uid to node
var animals := {}
var bartle: PersonModel
var _basking := -1  ## The flat stone the water dragon has taken.
var _look: Look
var _penguin_out := false  ## Away from here with its neighbours.
var dusk := false  ## Whether it is only getting dark, for whoever is somewhere else just then.
var _ask_in := 0.0  ## Seconds until it is asked again.
var _asked_when := []  ## What was so then.
var _shown := {}
var _stood := 0  ## What House went by when this home was last looked at.
var _hung := []  ## What hangs on walls.
var _inner := []  ## Walls inside the houses.
var _sees := {}
var _full := {}  ## Those of them that are drawn as high as they are, by line: which side the eye is on, -1 or 1. The others are drawn low.
var wall_gap := 0.0  ## How much further back the walls are than in a drawn house.
var _rests := {}  ## uid to where it was put when it was last looked at.
var _crusts := {}
var _sprouts := {}  ## What grows through the next crust: {id, count, node}.
var _grounds := {}
var _covered := {}  ## Tiles with something flat on them.
var _tufts := {}  ## By terrace: the tufts where its tiles meet, and the corners that are covered, as text.
var _fringes := {}  ## By terrace: the long grass along its edge, and what has been laid against that, as text.
var _frost: MeshInstance3D
var _drink_at := Vector2i.ZERO  ## A bowl with fresh water in it, and how long small animals stay round it.
var _drink_for := 0.0
var sitter: Node3D  ## Whoever has settled down here and sits quite still, or null.
var still_for := 0.0  ## And for how many seconds.
var falling := {}  ## Things on their way down after being let go.
var rising := {}  ## Things still being put together. Held, but standing on the ground.
var _stakes: MeshInstance3D  ## Where boards could be laid, while some are in the hand.
var _tweens := {}
var _batch: Batch
static var _lawns := {}  ## Terrace to mesh. A friend's garden has the same lawns as one's own.
static var _lamp_points := {}  ## Where the light of each kind of thing is, or INF. Asked of everything here on every frame.
var _contact := Contact.new()
var houses := HouseView.new()  ## The rooms drawn with the Build button.
var _joins := Joins.new()  ## Which way fences, walls and paths run on into each other.


func _init() -> void:
	add_child(houses)


func build(look: Look, rules: Sim) -> void:
	_look = look
	sim = rules
	_batch = Batch.new(look)
	add_child(_batch)
	add_child(_contact)
	for id: String in sim.content.terraces:
		if id in sim.state.home.terraces:
			_show_terrace(id)
		else:
			_show_crust(id)
	_build_ladder()
	refresh()


static func at(tile: Vector2i, level: String) -> Vector3:
	return Vector3(House.down(tile).x - 2.8, TOP.get(level, 9.7), tile.y - 5.5 + FRONT)


func tile_middle(tile: Vector2i) -> Vector3:
	var level := sim.terrace_of(tile)
	return at(tile, level if level != "" else (House.level_up(tile) if House.is_up(tile) else Content.land_level(tile)))  # Or where boards or a floor could go.


## Middle of everything a thing covers.
func thing_middle(id: String, tile: Vector2i, turn: int, plant: bool) -> Vector3:
	var size := Vector2i.ONE if plant else sim.content.size_of(id, turn)
	return tile_middle(tile) + Vector3((size.x - 1) * 0.5, 0, (size.y - 1) * 0.5)


## Which tile a ray meets first, or null. Give it in world space.
func tile_under(origin: Vector3, direction: Vector3) -> Variant:
	var inv := global_transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * direction
	var best := INF
	var found: Variant = null
	for id: String in sim.levels():
		if not TOP.has(id) or absf(d.y) < 0.001:
			continue
		var t: float = (TOP[id] - o.y) / d.y
		var p := o + d * t
		var tile := Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT))
		if id.begins_with("above_"):
			tile = House.up(tile)
			if not houses.shows(tile):
				continue
		if t > 0.0 and t < best and sim.terrace_of(tile) == id:
			best = t
			found = tile
	var shut := houses.hit(o, d.normalized())
	if shut[0] < best * d.length():
		return shut[1]
	return found


## Opens the house somebody is in towards the eye. What stands on a floor above comes and goes with it.
func look_in(on: Vector2i, eye: Vector3) -> void:
	for one: Array in houses.step(on, eye):
		for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
			var uid := int(thing.uid)
			if things.has(uid) and Sim.tile_of(thing) in one[0] and things[uid].visible != one[1]:
				show_thing(uid, one[1])
	show_hung()


## Whatever hangs on a wall goes out of the picture with it.
func show_hung() -> void:
	for thing: Dictionary in _hung:
		var uid := int(thing.uid)
		if things.has(uid):
			var on: bool = _batch.held.has(uid) and not rising.has(uid) or wall_shows(Sim.tile_of(thing), int(thing.turn))
			if things[uid].visible != on:
				things[uid].visible = on
				_batch.disturb(uid)


## A wall inside a house is only drawn as high as it is behind whoever is in there, seen from the eye. In front of them, and
## when `low` is asked for, a low one is left, as with the outer walls. Call it before look_in().
func show_inner(on: Vector2i, eye: Vector3, low: bool) -> void:
	var known := sim.terrace_of(on) != ""
	var here := tile_middle(on) if known else Vector3.ZERO
	for wall: Dictionary in _inner:
		var uid := int(wall.uid)
		if not things.has(uid):
			continue
		var tile := Sim.tile_of(wall)
		var side := int(wall.turn) % 4
		var line := Rims.line(tile, side)
		var out := Vector3(1, 0, 0) if line.z == 1 else Vector3(0, 0, 1)  # The same from both sides of it.
		var on_it := tile_middle(tile) + Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y) * 0.5
		var gap := out.dot(eye - on_it)
		if absf(gap) > 0.2 or not _sees.has(line):  # Seen along its edge it stays as it was.
			_sees[line] = 1 if gap > 0.0 else -1
		var full: bool = not low and (not known or out.dot(here - on_it) * _sees[line] > 0.0) or _batch.held.has(uid)
		if full:
			_full[line] = _sees[line]
		else:
			_full.erase(line)
		var small: Node3D = things[uid].get_node_or_null("low")
		if small and small.visible == full:
			small.visible = not full
			things[uid].get_child(0).visible = full
			_batch.disturb(uid)


## Whether that side of a tile has a wall that is in the picture now.
func wall_shows(tile: Vector2i, side: int) -> bool:
	return _inner_shows(tile, side) if Inner.kind_at(sim, tile, side) != "" else houses.wall_shows(tile, side)


func _inner_shows(tile: Vector2i, side: int) -> bool:
	return _full.get(Rims.line(tile, side), 0) == (1 if side % 4 in [0, 3] else -1)


## How much further off the walls of this home stand than those that are drawn with Build.
func gap_at(tile: Vector2i, side: int) -> float:
	return wall_gap if wall_gap > 0.0 and Inner.kind_at(sim, tile, side) == "" else 0.0


## Whether ground or a house stands between the eye and somewhere. A floor above counts with its house.
func covers(eye: Vector3, place: Vector3) -> bool:
	var inv := global_transform.affine_inverse()
	var from := inv * eye
	var way := inv * place - from
	var far := way.length() - 0.3
	for id: String in sim.state.home.terraces:
		if not TOP.has(id) or absf(way.y) < 0.001:
			continue
		var t: float = (TOP[id] - from.y) / way.y
		var p := from + way * t
		if t > 0.0 and t * way.length() < far and sim.terrace_of(Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT))) == id:
			return true
	return houses.hit(from, way.normalized())[0] < far


## Whether a step from this tile goes through no wall.
func can_cross(from: Vector2i, d: Vector2i) -> bool:
	return House.can_cross(sim, from, d)


## The tile this place in the home's own space is on, on whichever floor.
func tile_at(place: Vector3) -> Vector2i:
	var tile := Vector2i(roundi(place.x + 2.8), roundi(place.z + 5.5 - FRONT))
	return House.up(tile) if House.floors(sim).has(House.up(tile)) and place.y > tile_middle(House.up(tile)).y - 0.5 else tile


func is_in_room(tile: Vector2i) -> bool:
	return House.at(sim, tile).get("wall", "") != ""


## Every tile inside four walls, {tile: true}. Nothing wild goes in there, where nobody would see it.
func room_tiles() -> Dictionary:
	var out := {}
	for room: Array in House.plan(sim).rooms:
		for t: Vector2i in room:
			out[t] = true
	return out


## Whether a wall or a floor is in the way of a hop straight from one tile to another.
func is_walled(from: Vector2i, to: Vector2i) -> bool:
	if House.map(sim).is_empty() and House.plan(sim).stops.is_empty():  # A cottage has no drawn tiles, but may have walls inside.
		return false
	if House.is_up(from) != House.is_up(to):
		return true
	var gap := to - from
	var n := maxi(absi(gap.x), absi(gap.y))
	var here := from
	for i in n:
		var next := from + Vector2i((Vector2(gap) * (i + 1) / n).round())
		if not can_cross(here, next - here):
			return true
		here = next
	return false


## Which way somebody on a thing faces. Where four walls meet, that is out between two of them.
func way_out(thing: Dictionary) -> Basis:
	return rest_of(thing).basis * Basis(Vector3.UP, PI * 0.25 if drawn(thing).ends_with("~cross") else 0.0)


# --- Ground ---------------------------------------------------------------------------------------------------


static func _bounds(id: String) -> Rect2:
	var r: Rect2i = Content.rect_of(id)
	return Rect2(r.position.x - 3.3, r.position.y - 6.0 + FRONT, r.size.x, r.size.y)


func _show_terrace(id: String) -> void:
	if not _lawns.has(id):
		_lawns[id] = _draw_terrace(id)
	_grounds[id] = _look.put_mesh(_lawns[id], self)
	Look.lighten_shadow(_grounds[id])
	_show_fringe(id)
	_show_tufts(id)


## The outline of a terrace, from its middle, a little ragged.
static func _edge(a: float, id: String) -> Vector2:
	var b := _bounds(id)
	var half := b.size * 0.5 + Vector2.ONE * MARGIN
	var x := cos(a)
	var z := sin(a)
	var k := pow(pow(absf(x), 7.0) + pow(absf(z), 7.0), -1.0 / 7.0) * (1.0 + 0.012 * sin(a * 9.0) + 0.012 * sin(a * 17.0 + 1.0))
	var e := Vector2(x * half.x, z * half.y) * k
	return e if id == "terrace_1" else Vector2(e.x, minf(e.y, b.size.y * 0.5))  # Not over the garden in front.


## The long grass along the outline, but for where more ground has been laid against it.
func _show_fringe(id: String) -> void:
	var laid := Land.map(sim).keys().filter(func(t: Vector2i) -> bool: return Content.land_level(t) == id)
	laid.sort()
	var now := str(laid)
	if _fringes.has(id):
		if _fringes[id][1] == now:
			return
		_fringes[id][0].queue_free()
	var part := _look.put_mesh(_draw_fringe(id, laid), self)
	Look.lighten_shadow(part)
	_fringes[id] = [part, now]


static func _draw_fringe(id: String, laid: Array) -> ArrayMesh:
	var b := _bounds(id)
	var c := b.get_center()
	var top: float = TOP[id]
	var m := MeshKit.new(hash(id) % 100 + 1)
	var deep := Color("6b9450")
	for i in 110:
		var a := i / 110.0 * TAU
		var e := _edge(a, id)
		var o := Vector3(e.x, 0, e.y).normalized()
		if id != "terrace_1" and e.y >= b.size.y * 0.5 - 0.01:
			e.y -= 0.16  # Its grass stays off whatever stands against it.
		for j in 3:
			var p := Vector3(c.x + e.x * 0.99, top - 0.04, c.y + e.y * 0.99) + Vector3(m.rng.randf_range(-0.15, 0.15), 0, m.rng.randf_range(-0.15, 0.15))
			var d := o * 0.22 + Vector3(0, m.rng.randf_range(-0.45, 0.22), 0)
			var tip := m.vary(Color("b3ca74"))
			if Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT)) not in laid:
				m.blade(p, d, 0.06, deep, tip, 0.2, 0.03)
	return m.mesh()


static func _draw_terrace(id: String) -> ArrayMesh:
	var b := _bounds(id)
	var c := b.get_center()
	var top: float = TOP[id]
	var m := MeshKit.new(hash(id) % 100)
	var grass := Color("8fb161")
	var deep := Color("6b9450")
	var edge := _edge.bind(id)
	m.glow = -1.75  # Matt, so the lawn doesn't mirror the sky.
	m.stuff = "grass"
	m.ground = top
	m.stuff_at = func(_u: float, v: float, _p: Vector3) -> String: return "soil" if v > 0.69 else "grass"
	m.surf(64, 18, func(u: float, v: float) -> Vector3:
		var e: Vector2 = edge.call(u * TAU)
		if v < 0.6:
			var r := v / 0.6
			return Vector3(c.x + e.x * r, top - 0.05 * pow(r, 8.0), c.y + e.y * r)
		var t := (v - 0.6) / 0.4
		var pull := 1.0 + 0.03 * sin(t * PI) - 0.30 * t * t
		return Vector3(c.x + e.x * pull, top - 0.05 - 2.6 * t - 0.2 * t * sin(u * TAU * 9.0), c.y + e.y * pull),
		func(_u: float, v: float, p: Vector3) -> Color:
			if v > 0.68:
				var t := smoothstep(0.68, 1.0, v)
				return Color("9a6f50").lerp(Color("6a4a3c"), t).lightened(0.06 * sin(p.y * 14.0))
			return m.vary(grass.lerp(deep, 0.5 + 0.5 * sin(p.x * 2.1 + sin(p.z * 1.4) * 2.0)), 0.015), true)
	m.glow = 0.0
	m.stuff = ""
	m.stuff_at = Callable()
	m.ground = NAN
	return m.mesh()


## Small tufts where tiles meet, so the grid can be felt without being drawn. None comes up through a rug or a floor.
func _show_tufts(id: String) -> void:
	var from: Vector2i = Content.rect_of(id).position
	var b := _bounds(id)
	var covered := {}
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			var tile := from + Vector2i(x, y)
			if [tile, tile - Vector2i.RIGHT, tile - Vector2i.DOWN, tile - Vector2i.ONE].all(func(t: Vector2i) -> bool: return _covered.has(t)):
				covered[Vector2i(x, y)] = true
	var now := str(covered.keys())
	if _tufts.has(id):
		if _tufts[id][1] == now:
			return
		_tufts[id][0].queue_free()
	var m := MeshKit.new(hash(id) % 100 + 7)
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			if m.rng.randf() < 0.6:
				var p := Vector3(b.position.x + x, TOP[id], b.position.y + y) + Vector3(m.rng.randf_range(-0.06, 0.06), 0, m.rng.randf_range(-0.06, 0.06))
				var tip := m.vary(Color("bfd484"))
				var flower := m.rng.randf() < 0.25
				var luck := m.rng.state
				if not covered.has(Vector2i(x, y)):
					m.tuft(p, 4, 0.17, Color("6b9450"), tip, 0.03)
					if flower:
						m.daisy(p + Vector3(0.05, 0.12, 0), 0.05, Color("fbf6e6"), Color("f6d36b"), 6)
				m.rng.state = luck  # So that the others stay as they are.
	_tufts[id] = [_look.put(m, self), now]


## Old shell crust over a terrace that has not opened yet.
func _show_crust(id: String) -> void:
	var b := _bounds(id)
	var c := b.get_center()
	var top: float = TOP[id]
	var m := MeshKit.new(hash(id) % 50)
	m.stuff = "crab_shell"
	m.surf(26, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := sin(v * PI * 0.5)
		var bump := 0.18 * sin(a * 5.0 + v * 6.0) + 0.12 * sin(a * 9.0 - v * 9.0)
		return Vector3(c.x + cos(a) * r * (b.size.x * 0.5 + 0.2), top - 2.4 + cos(v * PI * 0.5) * 2.7 + bump * r, minf(c.y + sin(a) * r * (b.size.y * 0.5 + 0.2), b.end.y - 0.02 - 0.05 * bump)),  # Not over the garden in front.
		func(u: float, v: float, p: Vector3) -> Color:
			var band := 0.5 + 0.5 * sin(v * 22.0 + sin(u * TAU * 3.0))
			return m.vary(Color("e3cba9").lerp(Color("bd7f68"), smoothstep(0.5, 0.9, band) * 0.7).lerp(Color("7f9f86"), 0.4 * smoothstep(0.2, 0.9, sin(p.x * 2.0) * sin(p.z * 3.0))), 0.02), true)
	for i in 26:
		var a := m.rng.randf() * TAU
		var r := sqrt(m.rng.randf()) * 0.85
		var p := Vector3(c.x + cos(a) * r * b.size.x * 0.5, top - 2.45 + sqrt(1.0 - r * r) * 2.7, minf(c.y + sin(a) * r * b.size.y * 0.5, b.end.y - 0.2))
		m.ball(p, m.rng.randf_range(0.09, 0.22), m.vary(Color("e6dfcc")), 7, 5, 0.1)
	_crusts[id] = _look.put(m, self)
	Look.lighten_shadow(_crusts[id])


## Grass comes up through the crust that is next to go: the fuller the garden, the more of it. So anyone can see that there
## is garden under there, and that it wants out.
func _show_sprouts() -> void:
	var id := Guide.next_terrace(sim)
	if not _crusts.has(id):
		return
	var need := float(sim.content.terraces[id].opens.things_placed)
	var count := roundi(6.0 + 22.0 * clampf(sim.things_placed() / need, 0.0, 1.0))
	if _sprouts.get("id") == id and _sprouts.count == count:
		return
	if is_instance_valid(_sprouts.get("node")):
		_sprouts.node.queue_free()
	var b := _bounds(id)
	var c := b.get_center()
	var m := MeshKit.new(hash(id) % 50 + 3)
	for i in count:
		var a := lerpf(0.12, 0.88, fposmod(i * 0.618, 1.0)) * PI  # On the side towards the garden.
		var v := lerpf(0.10, 0.62, fposmod(i * 0.414 + 0.2, 1.0))
		var r := sin(v * PI * 0.5)
		var bump := 0.18 * sin(a * 5.0 + v * 6.0) + 0.12 * sin(a * 9.0 - v * 9.0)
		var p := Vector3(c.x + cos(a) * r * (b.size.x * 0.5 + 0.2), TOP[id] - 2.4 + cos(v * PI * 0.5) * 2.7 + bump * r - 0.03, minf(c.y + sin(a) * r * (b.size.y * 0.5 + 0.2), b.end.y - 0.02 - 0.05 * bump))
		m.ball(p, Vector3(0.15, 0.035, 0.12), Color("6a4a3c"), 7, 4, 0.1)
		m.tuft(p, 5, m.rng.randf_range(0.16, 0.30), Color("6b9450"), m.vary(Color("bfd484")), 0.04)
		if i % 6 == 5:
			m.daisy(p + Vector3(0.03, 0.22, 0.02), 0.07, Color("fbf6e6"), Color("f6d36b"), 7)
	_sprouts = {"id": id, "count": count, "node": _look.put(m, _crusts[id], Vector3.ZERO, false)}


## The crust a ray meets, or "".
func crust_under(origin: Vector3, direction: Vector3) -> String:
	for id: String in _crusts:
		var skin: Array[MeshInstance3D] = [_crusts[id]]
		if Ashore.along(skin, origin, direction) < INF:
			return id
	return ""


## It gives a little, and settles again.
func rattle(id: String) -> void:
	var crust: MeshInstance3D = _crusts[id]
	var t := crust.create_tween()
	for i in 6:
		t.tween_property(crust, "position", Vector3(0.05 * (1 if i % 2 else -1), 0.03, 0) * (1.0 - i / 6.0), 0.06)
	t.tween_property(crust, "position", Vector3.ZERO, 0.08)


## The crust falls away and there is a terrace under it.
func open_terrace(id: String) -> void:
	_show_terrace(id)
	if _crusts.has(id):
		var crust: MeshInstance3D = _crusts[id]
		_crusts.erase(id)
		_show_sprouts()
		var tween := create_tween()
		for i in 8:
			tween.tween_property(crust, "position:x", 0.06 * (1 if i % 2 else -1), 0.07)
		tween.tween_property(crust, "position:y", -5.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(crust, "scale", Vector3(1.05, 0.9, 1.05), 1.6)
		tween.tween_callback(crust.queue_free)


## Frost along the edges, while an iceberg is near.
func show_frost(on: bool) -> void:
	if on == (_frost != null):
		return
	if not on:
		_frost.queue_free()
		_frost = null
		return
	var b := _bounds("terrace_1")
	_frost = _look.put_mesh(IceModels.frost(Vector3(b.get_center().x, TOP.terrace_1 - 0.02, b.get_center().y), b.size * 0.5 + Vector2.ONE * (MARGIN - 0.08)), self, Vector3.ZERO, false)


func _build_ladder() -> void:
	var m := MeshKit.new(12)
	for z: float in [-0.34, 0.34]:
		m.stick(LADDER + Vector3(z, -0.3, 0.42), LADDER + Vector3(z, 0.85, 0.46), 0.05, Color("8a6a52"))
		m.tube([LADDER + Vector3(z, 0.7, 0.46), LADDER + Vector3(z, 0.1, 0.80), LADDER + Vector3(z, -2.0, 0.85), LADDER + Vector3(z, -6.0, 0.9)], [0.03, 0.03, 0.03, 0.03], Color("e2cfa4"), 5, 10)
	for i in 12:
		m.box(LADDER + Vector3(0, -0.15 - i * 0.45, 0.84), Vector3(0.72, 0.06, 0.08), Color("a98a66"))
	m.tube([LADDER + Vector3(-0.34, 0.62, 0.45), LADDER + Vector3(0, 0.50, 0.47), LADDER + Vector3(0.34, 0.62, 0.45)], [0.02, 0.02, 0.02], Color("d9694a"), 5, 6)
	_look.put(m, self)


## Pegs and string round every square where the boards in the hand could go, or nothing.
func stake_out(tiles: Array) -> void:
	if is_instance_valid(_stakes):
		_stakes.queue_free()
	_stakes = null
	if tiles.is_empty():
		return
	var m := MeshKit.new(5)
	for tile: Vector2i in tiles:
		var middle := tile_middle(tile)
		var corners := [Vector3(-0.42, 0, -0.42), Vector3(0.42, 0, -0.42), Vector3(0.42, 0, 0.42), Vector3(-0.42, 0, 0.42)]
		for i in 4:
			var p: Vector3 = middle + corners[i]
			var q: Vector3 = middle + corners[(i + 1) % 4]
			m.stick(p - Vector3(0, 0.10, 0), p + Vector3(0, 0.16, 0), 0.028, Color("d8cbb0"), 6)
			m.tube([p + Vector3(0, 0.12, 0), (p + q) * 0.5 + Vector3(0, 0.09, 0), q + Vector3(0, 0.12, 0)], [0.014, 0.014, 0.014], Color("f4ede0"), 4, 4)
	_stakes = _look.put(m, self, Vector3.ZERO, false)


# --- Things ---------------------------------------------------------------------------------------------------


func refresh() -> void:
	var now: float = sim.state.last_seen_utc
	var alive := {}
	var soils := _soils()
	var moved := false
	House.look_again(sim)
	_hung = sim.state.home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) == Content.WALL)
	_inner = sim.state.home.items.filter(func(i: Dictionary) -> bool: return Inner.is_wall(i.id))
	var stirred := _stood != House._stood or not _batch.held.is_empty()  # Kept here as well: more than one home can be drawn at a time.
	_stood = House._stood
	FurnitureModels.SETS.ground.there = sim.standing()
	houses.refresh(sim, _look)
	var loose := {}  # In the hand, and no part of a fence or a path for now.
	for uid: int in _batch.held:
		if not rising.has(uid):
			loose[uid] = true
	_joins.read(sim, loose)
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var uid := int(thing.uid)
		alive[uid] = true
		if things.has(uid) and House.is_house(thing):  # HouseView has drawn it, and nothing here moves.
			continue
		var plant := thing.has("stage")
		var fits: float = soils.get(Sim.tile_of(thing), Vector2.ONE).y if plant else House.scale_under(sim, thing)  # Smaller in a small pot, or under a low roof.
		var state: String = thing.id + " " + (_how_it_grows(thing, now, fits) if plant else _what_is_on(thing) + (" %.2f" % fits if fits < 1.0 else ""))
		var still: bool = not stirred and not moved and _shown.get(uid) == state and _rests.get(uid) == things[uid].transform  # Nothing has moved, and nor has this.
		var in_hand: bool = _batch.held.has(uid) and not rising.has(uid) and things.has(uid)
		if _shown.get(uid) != state and not in_hand and not (loose.has(uid) and Joins.joins(thing.id)):  # What grows in the hand shows it once it is down.
			var fresh := things.has(uid)
			_make_thing(thing, plant, state)
			moved = true
			for part: Node3D in things[uid].get_children() if fits < 1.0 else []:
				part.scale *= fits
				part.position *= fits
			if fresh and thing.id == Friends.BLANKET:
				_sew_on(thing)
			elif fresh and sim.content.layer_of(thing.id) not in [Content.LAND, Content.SURFACE, Content.HOUSE]:  # The ground stays where it is under what stands on it.
				if thing.id == Meals.TABLE:
					pop(uid, 0.02, false)  # It changes with every bite, and would keep jumping and going pale.
				else:
					pop(uid)
		if still or _batch.held.has(uid) or falling.has(uid):
			continue
		var node: Node3D = things[uid]
		var before := node.transform
		var rest := rest_of(thing, soils)
		node.position = rest.origin
		node.rotation.y = rest.basis.get_euler().y
		_rests[uid] = node.transform
		if not node.transform.is_equal_approx(before):
			_batch.disturb(uid)
			moved = true
	FurnitureModels.SETS.ground.there = []
	if moved or things.size() != alive.size() or not falling.is_empty() or not _batch.held.is_empty():
		_ground_things()
		_covered.clear()
		for item: Dictionary in sim.state.home.items:
			if (sim.content.is_ground(item.id) or Groundwork.is_surface(item.id) or House.is_house(item)) and not _batch.held.has(int(item.uid)):
				for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
					_covered[cell] = true
		for id: String in _tufts:
			_show_tufts(id)
			_show_fringe(id)
		_show_sprouts()
	for uid: int in things.keys():
		if not alive.has(uid):
			_batch.disturb(uid)
			things[uid].queue_free()
			things.erase(uid)
			_batch.held.erase(uid)
			_shown.erase(uid)
			_rests.erase(uid)


## Joins everything that stands still at once, for a home that is about to be shown whole.
func join_now() -> void:
	for i in 4000:
		if not _batch.step(Batch.CALM + 0.1, things):
			return
		OS.delay_usec(200)  # The joining is done beside the game.


## How far a plant is and whether it wants picking or watering, as text that changes when any of them does.
func _how_it_grows(plant: Dictionary, now: float, fits: float) -> String:
	var out := str(plant.stage)
	if sim.content.plants.has(plant.id):
		out += " gift" if sim.has_gift(plant, now) else " dry" if sim.can_care(plant) else ""
	return out if fits >= 1.0 else out + " %.2f" % fits


const CARRIES := ["holds", "shows", "spots", "sewn", "skin", "look"]


## Whether it is lit, what it holds and what hangs from it, as text that changes when any of them does.
func _what_is_on(item: Dictionary) -> String:
	if Groundwork.is_surface(item.id) or item.id in [Land.BOARDS, Land.LAWN]:
		return FurnitureModels.drawn(item, sim, item.id) + FurnitureModels.state(item, sim)
	var out := drawn(item) + ("+" if sim.is_on(item) else "-") + FurnitureModels.state(item, sim)
	for part: String in CARRIES:  # Most things have none of these, and this is asked of everything in the garden.
		if item.get(part) != null:
			out += part + str(item[part])
	if item.id == Cups.DRESSER:
		out += str(Cups.on_shelf(sim))
	if item.id == "washing_line":
		var hung := Wardrobe.on_line(sim, int(item.uid))
		for peg: int in hung:
			out += " %d%s" % [peg, Wardrobe.look_of(hung[peg])]
	return out


## The name of what is drawn for a thing: itself, lit or not, or the shape in which it joins its neighbours.
func drawn(item: Dictionary) -> String:
	if Joins.joins(item.id):
		return _joins.shape_of(item)[0]
	return FurnitureModels.drawn(item, sim, ObjectModels.shown_as(item.id, sim.is_on(item)))


## Where a thing stands when nobody is moving it. Whoever asks for many hands over `soils` as well.
func rest_of(thing: Dictionary, soils := _soils()) -> Transform3D:
	var tile := Sim.tile_of(thing)
	var plant := thing.has("stage")
	var middle := thing_middle(thing.id, tile, int(thing.get("turn", 0)), plant)
	if not plant and wall_gap > 0.0 and sim.content.layer_of(thing.id) == Content.WALL:
		middle += Vector3(Rims.SIDES[int(thing.turn) % 4].x, 0, Rims.SIDES[int(thing.turn) % 4].y) * gap_at(tile, int(thing.turn))
	if plant:
		middle.y += soils.get(tile, Vector2.ZERO).x
	return Transform3D(Basis(Vector3.UP, int(thing.uid) * 1.3 if plant else -int(_joins.shape_of(thing)[1]) * PI * 0.5), middle)


## The earth in every pot and trough, by tile: how high it is, and how large a plant is in it.
func _soils() -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if sim.content.is_planter(item.id):
			for cell in sim.cells(item.id, Sim.tile_of(item), int(item.turn)):
				out[cell] = FurnitureModels.room(item)
	return out


func _ground_things() -> void:
	_contact.clear()
	var soils := _soils()
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var node: Node3D = things[int(thing.uid)]
		if node.visible and (rising.has(int(thing.uid)) or not _batch.held.has(int(thing.uid))):
			if sim.content.layer_of(thing.id) in [Content.LAND, Content.SURFACE, Content.HOUSE]:
				continue
			var shape := "" if thing.has("stage") else drawn(thing)
			if Joins.joins(thing.id) and "~" in shape:
				Joins.shade(_contact, rest_of(thing, soils), shape)
			else:
				_contact.add_thing(rest_of(thing, soils), thing.id, int(thing.get("stage", -1)))
	_contact.finish()


func _make_thing(thing: Dictionary, plant: bool, state: String) -> void:
	var uid := int(thing.uid)
	if things.has(uid):
		things[uid].queue_free()
	var node := Node3D.new()
	add_child(node)
	node.visible = not things.has(uid) or things[uid].visible  # What waits out of the picture still does.
	if plant and sim.content.plants.has(thing.id):
		_look.put_mesh(PlantModels.body(thing.id, int(thing.stage), sim.can_care(thing)), node)
		if sim.has_gift(thing, sim.state.last_seen_utc):
			_look.put_mesh(PlantModels.gift(thing.id), node)
	elif House.is_house(thing):
		pass  # Drawn whole by HouseView.
	elif SewingModels.has(thing.id):
		_look.put_mesh(SewingModels.get_mesh(thing.id, Friends.tidy_sewn(thing.get("sewn"))), node)
	else:
		_look.put_mesh(ObjectModels.get_mesh(drawn(thing), FurnitureModels.dye_of(thing)) if sim.content.objects.has(thing.id) else ObjectModels.get_mesh("unknown"), node, Vector3.ZERO, not Groundwork.is_surface(thing.id))  # What lies flat throws no shadow.
		if FurnitureModels.has(thing.id):
			FurnitureModels.furnish(node, thing, _look, sim)
		if thing.id == "washing_line":
			var hung := Wardrobe.on_line(sim, uid)
			for peg: int in hung:
				var worn := Wardrobe.look_of(hung[peg])
				_look.put_mesh(ClothesModels.hung(worn.id, worn.dye), node, ObjectModels.peg(peg))
		if Sites.is_site(thing.id):
			for piece: Dictionary in SiteModels.up(sim.content, thing):
				_look.put_mesh(piece.mesh, node)
		if thing.id == Cups.DRESSER and not Cups.on_shelf(sim).is_empty():
			_look.put_mesh(CupModels.shelf_cups(Cups.on_shelf(sim)), node)
		var places := ObjectModels.shelf(thing.id)
		var spots := Shelf.spots(thing)
		for i in mini(Shelf.shows(thing).size(), places.size()):  # Some things put up their own.
			_look.put_mesh(FoodModels.keepsake(thing.shows[i]), node, places[spots[i]]).scale = Vector3.ONE * Shelf.scale_of(thing, FoodModels.keepsake(thing.shows[i]).get_aabb().size)
		if thing.get("holds") != null:
			var held: Dictionary = thing.holds
			var part := _look.put_mesh(FoodModels.bowl(held.id) if held.kind == "dish" else (PlantModels.gift(held.id) if held.kind == "gift" else FoodModels.keepsake(held.id)), node, ObjectModels.PLATE)
			if held.kind == "keepsake":
				part.scale = Vector3.ONE * Shelf.scale_of(thing, FoodModels.keepsake(held.id).get_aabb().size)
			if held.kind == "gift":  # A plant is taller than a table wants.
				part.scale = Vector3.ONE * 0.6
				part.position.y -= PlantModels.gift(held.id).get_aabb().position.y * 0.6
	things[uid] = node
	_batch.disturb(uid)
	_shown[uid] = state


## Something in the hand is drawn as something else until it is let go. Returns what it is drawn as.
func show_as(uid: int, id: String) -> Node3D:
	var before: Transform3D = things[uid].transform
	var like := sim.by_uid(uid).duplicate()
	like.id = id
	_make_thing(like, false, "")
	things[uid].transform = before
	return things[uid]


## The newest patch comes down onto the blanket, which lies still under whoever sits there.
func _sew_on(blanket: Dictionary) -> void:
	var sewn := Friends.tidy_sewn(blanket.get("sewn"))
	if sewn == "":
		return
	var last := sewn.length() / 2 - 1
	var part := _look.put_mesh(SewingModels.patch(sewn, last), things[int(blanket.uid)])
	var to := SewingModels.place(last) + Vector3(0, 0.004, 0)
	part.position = to + Vector3(0, 0.24, 0)
	part.scale = Vector3(1.3, 1.0, 1.3)
	part.rotation.y = 0.35
	var tween := part.create_tween().set_parallel()
	tween.tween_property(part, "position", to, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(part, "scale", Vector3.ONE, 0.6)
	tween.tween_property(part, "rotation:y", 0.0, 0.6)
	tween.chain().tween_callback(part.queue_free)


## One of the moving parts of a thing (FurnitureModels.MOVES), or null while it is being built or is gone.
func part_of(uid: int, name: String) -> Node3D:
	return things[uid].get_node_or_null(name) if things.has(uid) and not rising.has(uid) else null


## A little spring, so a touched thing answers at once.
func pop(uid: int, strength := 0.16, bright := true) -> void:
	if not things.has(uid):
		return
	var node: Node3D = things[uid]
	var tween := move(uid)
	node.scale = Vector3(1.0 + strength, 1.0 - strength, 1.0 + strength)
	tween.tween_property(node, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not bright:
		return
	for part: Node in node.get_children():
		if part is MeshInstance3D:
			part.set_instance_shader_parameter("flash", 0.8)
			tween.parallel().tween_method(func(v: float) -> void: part.set_instance_shader_parameter("flash", v), 0.8, 0.0, 0.5)


## A new movement for a thing, in place of any it is still making.
func move(uid: int) -> Tween:
	_batch.disturb(uid)
	if falling.has(uid) and _tweens.has(uid):
		_tweens[uid].custom_step(1.0)  # It lands first, or what was to happen then never would.
	if _tweens.has(uid):
		_tweens[uid].kill()
		for part: Node in things[uid].get_children():
			if part is MeshInstance3D:
				part.set_instance_shader_parameter("flash", 0.0)
	_tweens[uid] = things[uid].create_tween()
	return _tweens[uid]


## A thing in the hand is left where the hand puts it until it is let go.
func hold(uid: int, on: bool) -> void:
	if on:
		_batch.held[uid] = true
	else:
		_batch.held.erase(uid)
	_batch.disturb(uid)
	var item := sim.by_uid(uid)
	if on and not rising.has(uid) and Joins.joins(item.get("id", "")):  # It comes away from its neighbours, and they close up.
		(things[uid].get_child(0) as MeshInstance3D).mesh = ObjectModels.get_mesh(item.id, FurnitureModels.dye_of(item))
		_shown[uid] = ""
		refresh()
	_ground_things()


## It has gone while it was held.
func release(uid: int) -> void:
	_batch.held.erase(uid)


## Takes a thing out of the picture for a while.
func show_thing(uid: int, on: bool) -> void:
	things[uid].visible = on
	_batch.disturb(uid)
	_ground_things()


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for item: Dictionary in sim.state.home.items:
		if not _lamp_points.has(item.id):
			_lamp_points[item.id] = ObjectModels.lamp_point(item.id)
		var p: Vector3 = _lamp_points[item.id]
		if p != Vector3.INF and sim.is_on(item) and things.has(int(item.uid)) and not rising.has(int(item.uid)):
			p *= House.scale_under(sim, item)
			var beam: Node3D = things[int(item.uid)].get_node_or_null("beam")
			if beam and beam.visible:  # What a lighthouse lights goes round with its beam.
				p = beam.transform * Vector3(0, -1.6, 2.3)
			var w: Vector3 = things[int(item.uid)].global_transform * p
			out.append(Vector4(w.x, w.y, w.z, ObjectModels.lamp_strength(item.id)))
	return out


# --- Company --------------------------------------------------------------------------------------------------


## Whether this place, in the home's own space, is on a seat with a roof.
func roof_over(at: Vector3, sim: Sim) -> bool:
	for uid: int in things:
		if Vector2(things[uid].position.x - at.x, things[uid].position.z - at.z).length() < 0.9:
			var item := sim.by_uid(uid)
			if not item.is_empty() and ObjectModels.roofed(item.id):
				return true
	return false


func show_animals() -> void:
	var line := crablets()
	for node: Node3D in animals.values():
		if node != line:
			node.queue_free()
	animals.clear()
	for id: String in sim.content.creatures:
		if id == Residents.CRABLETS:
			if Residents.are_here(sim):
				if line == null:
					line = Crablets.new(_look)
					line.home = self
					add_child(line)
					for part: GeometryInstance3D in line.find_children("*", "GeometryInstance3D", true, false):
						part.visibility_range_end = 42.0
				animals[id] = line
			elif line:
				line.queue_free()
			continue
		var step := sim.creature_step(id)
		# On its first look round it is only here for that one visit.
		if step == "" or (step == "passing" and sim.state.creatures[id].since_utc < sim.state.visit.started_utc):
			continue
		var count: int = {"passing": 1, "visiting": 2, "settled": 4}[step]
		var node := Node3D.new()
		add_child(node)
		match id:
			"tree_frog":
				node.add_child(Regulars.make(_look, "tree_frog"))
			"hawk_moths":
				for i in mini(count, 3):
					node.add_child(Regulars.make(_look, "hawk_moth", i))
			"water_dragon":
				node.add_child(Regulars.make(_look, "water_dragon"))
			"flying_fox":
				node.add_child(Regulars.make(_look, "flying_fox"))
			"gull":
				node.add_child(Regulars.make(_look, "gull"))
			"honeyeater":
				node.add_child(Regulars.pair(_look))
				if count == 1:
					node.get_child(0).get_child(1).visible = false
			"penguin":
				node.add_child(Regulars.make(_look, "little_penguin"))
		for part: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
			part.visibility_range_end = 42.0  # From far along a beach they would be specks.
			if part is Animal and not Kin.settled(sim, id).is_empty():
				part.nature = Kin.nature_of(Kin.settled(sim, id))
		animals[id] = node
	if bartle:
		bartle.queue_free()
		bartle = null
	if Shore.bartle_is_visiting(sim):
		bartle = FolkModels.make(_look, "bartle")
		add_child(bartle)
		bartle.position = Vector3(-2.2, 9.35, FRONT + 0.3)
		bartle.action = "sit"


var _sits_on := -1  ## The thing that whoever is being placed has its place on. On a floor that is hidden, it is out of sight with it.


func _find(tag: String, plant_id := "") -> Vector3:
	for item: Dictionary in sim.state.home.items:
		if tag != "" and tag in sim.content.objects.get(item.id, {}).get("tags", []) and things.has(int(item.uid)):
			_sits_on = int(item.uid)
			return things[_sits_on].position
	for plant: Dictionary in sim.state.home.plants:
		if plant.id == plant_id and things.has(int(plant.uid)):
			return things[int(plant.uid)].position
	return Vector3(0, TOP.terrace_1, 2)


## Whether any of these things is there, or one with this tag. Whoever has its place on one is elsewhere meanwhile.
func _has(tag: String) -> bool:
	return sim.state.home.items.any(func(i: Dictionary) -> bool: return tag in sim.content.objects.get(i.id, {}).get("tags", []) and things.has(int(i.uid)))


## How high the water is that _find() finds: a frog in a bird bath sits up there, too.
func _pool() -> float:
	for item: Dictionary in sim.state.home.items:
		if "water" in sim.content.objects.get(item.id, {}).get("tags", []) and things.has(int(item.uid)):
			var high: Variant = FurnitureModels.fact("WATER", item.id)
			return SharedModels.WATER.get(item.id, 0.17) if high == null else high
	return 0.17


func call_to_drink(bowl: Vector2i, seconds: float) -> void:
	_drink_at = bowl
	_drink_for = seconds


## The four crablets, or null while they aren't here.
func crablets() -> Crablets:
	return animals.get(Residents.CRABLETS) as Crablets if is_instance_valid(animals.get(Residents.CRABLETS)) else null


## The middle of where they stand, which stays the same until they go somewhere else.
var parade_tile: Vector2i:
	get: return crablets().middle if crablets() else Vector2i(-99, 0)


## The tiles that are theirs.
func crablet_tiles() -> Dictionary:
	var line := crablets()
	return line.tiles() if line and line.visible else {}


## What the crablets stand near: a bowl somebody has just splashed in, or else the pigface. They don't climb stairs.
func _parade() -> Vector2i:
	if _drink_for > 0.0 and not House.is_up(_drink_at) and sim.item_at(_drink_at).get("id") in ["water_bowl", "tin_bath"]:
		return _drink_at
	for plant: Dictionary in sim.state.home.plants:
		if plant.id == "pigface" and not House.is_up(Sim.tile_of(plant)):
			return Sim.tile_of(plant)
	return Vector2i(3, 3)


## The crablets come up the ladder, one behind the other.
func bring_crablets() -> void:
	if crablets():
		crablets().climb_in(_top_of_ladder(), _parade())


## The free tile nearest to where the ladder ends.
func _top_of_ladder() -> Vector2i:
	var best := Vector2i(5, 5)
	var near := INF
	for t: Vector2i in sim.tiles_of("terrace_1"):
		var gap := (tile_middle(t) - LADDER).length()
		if gap < near and sim.is_bare(t):
			near = gap
			best = t
	return best


## The dragon keeps to one stone, away from anybody's feet, with its tail where there is room for it. It waits for the
## only stone while somebody is on it.
func _bask(node: Node3D, watcher: Vector3) -> void:
	if not is_basking_on(_basking) or not things.has(_basking):
		var far := -1.0
		_basking = -1
		for item: Dictionary in sim.state.home.items:
			if item.id == "flat_stone" and things.has(int(item.uid)) and not _batch.held.has(int(item.uid)):
				var gap := rest_of(item).origin.distance_to(watcher)
				if gap > far and gap > 0.62:
					far = gap
					_basking = int(item.uid)
	node.visible = _basking >= 0
	if _basking < 0:
		return
	_sits_on = _basking
	var tile := Sim.tile_of(sim.by_uid(_basking))
	node.position = things[_basking].position + Vector3(0, 0.17, 0)
	for d: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var tail := tile + d
		if sim.terrace_of(tail) == sim.terrace_of(tile) and sim.is_bare(tail):
			node.rotation.y = atan2(-d.x, -d.y)
			return


func is_basking_on(uid: int) -> bool:
	return uid >= 0 and uid == _basking and animals.has("water_dragon")


## A perch post if there is one, otherwise the end of the washing line.
func _perch() -> Vector3:
	for id: String in ["perch_post", "washing_line"]:
		for item: Dictionary in sim.state.home.items:
			if item.id == id and things.has(int(item.uid)):
				_sits_on = int(item.uid)
				return things[int(item.uid)].transform * (Vector3(0, 1.225, 0) if id == "perch_post" else Vector3(-1.38, 1.77, 0))
	return _find("perch") + Vector3(0, 1.20, 0)


func _lantern() -> Dictionary:
	for item: Dictionary in sim.state.home.items:
		if item.id == "lantern" and things.has(int(item.uid)):
			return item
	return {}


## In the first nectar plant there is, both talking at once.
func _sing_in(node: Node3D, dt: float, watcher: Vector3, night: bool) -> void:
	node.visible = false
	for plant: Dictionary in sim.state.home.plants:
		if sim.is_grown(plant) and "nectar" in sim.content.plants.get(plant.id, {}).get("tags", []) and things.has(int(plant.uid)):
			node.visible = true
			_sits_on = int(plant.uid)
			node.position = things[int(plant.uid)].position + Vector3(0, ShorePlants.PERCH.get(Crosses.like(plant.id), 1.0), 0)
			break
	for i in 2:
		Regulars.live(node.get_child(0).get_child(i), dt, _seen_from(node, watcher), not night)


## By day it is asleep just inside its door. In the evening it stands outside and goes over everything that went wrong.
func _commute(node: Node3D, dt: float, watcher: Vector3, night: bool) -> void:
	var about := [sim.state.crab.place, sim.is_walking(), sim.ashore, night, dusk]
	_ask_in -= dt
	if _ask_in <= 0.0 or about != _asked_when:  # That goes through a good part of the stories, so not on every frame.
		_ask_in = 0.5
		_asked_when = about
		_penguin_out = Whereabouts.is_out(sim, "penguin", "dusk" if night and dusk else "night" if night else "day")
	node.visible = _has("burrow") and not _penguin_out
	for item: Dictionary in sim.state.home.items:
		if item.id != "burrow_box" or not things.has(int(item.uid)):
			continue
		_sits_on = int(item.uid)
		var turned := Basis(Vector3.UP, -int(item.turn) * PI * 0.5)
		var front := Sim.tile_of(item) + Vector2i(roundi((turned * Vector3.BACK).x), roundi((turned * Vector3.BACK).z))
		var room := sim.terrace_of(front) == sim.terrace_of(Sim.tile_of(item)) and sim.is_bare(front)
		var goal: Vector3 = things[int(item.uid)].position + turned * Vector3(0, 0, 0.86 if night and room else 0.40)
		goal = Shore.out_of_the_way(goal, watcher) if night else goal
		node.position = goal if node.position == Vector3.ZERO or _moved_house(node, goal) else node.position.move_toward(goal, 0.02)
		node.rotation.y = turned.get_euler().y
		Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), night)
		return


static func _seen_from(node: Node3D, watcher: Vector3) -> Vector3:
	return node.transform.affine_inverse() * watcher


## Whether it has been picked up and put somewhere else altogether, rather than having walked.
static func _moved_house(node: Node3D, goal: Vector3) -> bool:
	return node.position.distance_to(goal) > 1.6


## Where the flying fox holds on: the end of the bar at one end of the washing line.
func _roost() -> Transform3D:
	for item: Dictionary in sim.state.home.items:
		if item.id == "washing_line" and things.has(int(item.uid)):
			_sits_on = int(item.uid)
			var line: Node3D = things[int(item.uid)]
			return line.transform * Transform3D(Basis(), Vector3(1.38, 1.557, 0.21))
	for item: Dictionary in sim.state.home.items:
		if item.id == "arbour" and things.has(int(item.uid)):
			_sits_on = int(item.uid)
			return things[int(item.uid)].transform * Transform3D(Basis(), Vector3(0.72, 1.93, 0.28))
	return Transform3D(Basis(), Vector3(0, -99, 0))


func animal_middle(id: String) -> Vector3:
	var node: Node3D = animals[id]
	if id == "flying_fox":
		return node.global_transform * Vector3(0, -0.4, 0)
	if id == "honeyeater":
		return node.global_transform * Vector3(0, 0.12, 0)
	if id == "crablets":
		return (node as Crablets).one("bo").global_transform * Vector3(0, 0.25, 0)
	return node.global_transform * (Vector3(0, 0.3, 0) if node.get_child_count() == 1 else node.get_child(0).position)


func animate(time: float, dt: float, watcher: Vector3, night: bool, crab_is_moving: bool) -> void:
	_batch.step(dt, things)
	_drink_for -= dt
	for id: String in animals:
		var node: Node3D = animals[id]
		_sits_on = -1
		match id:
			"crablets":
				(node as Crablets).step(time, dt, watcher, _parade(), crab_is_moving)
			"tree_frog":
				node.visible = _has("water")
				node.position = _find("water") + Vector3(0, _pool(), 0)
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), night)
			"hawk_moths":
				node.visible = _has("lamp")
				node.position = _find("lamp")
				var lantern := _lantern()
				if not lantern.is_empty():
					_sits_on = int(lantern.uid)
					node.position = things[_sits_on].position
				for i in node.get_child_count():
					var moth: Node3D = node.get_child(i)
					if night:
						Shore.fly_moth(moth, time, i, 0.55 + 0.1 * i, Vector3(0.1, 1.15, 0))
						Regulars.flutter(moth, dt, true)
					else:
						# By day they could be bark.
						moth.position = Vector3(0.05, 0.45 + i * 0.22, 0.05)
						moth.rotation = Vector3(-PI * 0.5, 0, 0)
						Regulars.flutter(moth, dt, false)
			"water_dragon":
				_bask(node, watcher)
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), not night)
			"flying_fox":
				node.visible = true
				node.transform = _roost()
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), night)
			"gull":
				node.visible = _has("perch") and not Hoard.is_out(sim, night)
				node.position = _perch()
				Regulars.live(node.get_child(0), dt, _seen_from(node, watcher), not night)
			"honeyeater":
				_sing_in(node, dt, watcher, night)
			"penguin":
				_commute(node, dt, watcher, night)
		if things.has(_sits_on) and not things[_sits_on].visible:
			node.visible = false
	if bartle:
		FolkHabits.live(bartle, "bartle", time, dt, to_global(watcher))
		bartle.step(dt, false)
