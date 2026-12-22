class_name Home
extends Node3D
## The home on the crab's back: terraces, everything placed on them, and whoever has moved in.
## It draws what the rules say is there. Tile (0, 0) is the back left corner of the first terrace.

const TOP := {"terrace_1": 9.7, "terrace_2": 10.75, "terrace_3": 11.8}
const FRONT := 4.3  ## Where the front edge of the first terrace is, towards the crab's face.
const MARGIN := 0.42
const LADDER := Vector3(3.05, 9.7, 4.0)

var sim: Sim
var things := {}  ## uid to node
var animals := {}
var bartle: PersonModel
var _look: Look
var _shown := {}
var _crusts := {}
var _grounds := {}
var _grid := MeshInstance3D.new()
var _ghost: Node3D
var _batch: Batch
var _contact := Contact.new()


func build(look: Look, rules: Sim) -> void:
	_look = look
	sim = rules
	_batch = Batch.new(look)
	add_child(_batch)
	add_child(_contact)
	add_child(_grid)
	_grid.material_override = _grid_paint()
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grid.visible = false
	for id: String in sim.content.terraces:
		if id in sim.state.home.terraces:
			_show_terrace(id)
		else:
			_show_crust(id)
	_build_ladder()
	refresh()


static func at(tile: Vector2i, level: String) -> Vector3:
	return Vector3(tile.x - 2.8, TOP.get(level, 9.7), tile.y - 5.5 + FRONT)


func tile_middle(tile: Vector2i) -> Vector3:
	return at(tile, sim.terrace_of(tile))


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
	for id: String in sim.state.home.terraces:
		if not TOP.has(id) or absf(d.y) < 0.001:
			continue
		var t: float = (TOP[id] - o.y) / d.y
		var p := o + d * t
		var tile := Vector2i(floori(p.x + 3.3), floori(p.z + 6.0 - FRONT))
		if t > 0.0 and t < best and Content.TERRACE_RECTS[id].has_point(tile):
			best = t
			found = tile
	return found


# --- Ground ---------------------------------------------------------------------------------------------------


func _bounds(id: String) -> Rect2:
	var r: Rect2i = Content.TERRACE_RECTS[id]
	return Rect2(r.position.x - 3.3, r.position.y - 6.0 + FRONT, r.size.x, r.size.y)


func _show_terrace(id: String) -> void:
	var b := _bounds(id)
	var c := b.get_center()
	var half := b.size * 0.5 + Vector2.ONE * MARGIN
	var top: float = TOP[id]
	var m := MeshKit.new(hash(id) % 100)
	var grass := Color("8fb161")
	var deep := Color("6b9450")
	var edge := func(a: float) -> Vector2:
		var x := cos(a)
		var z := sin(a)
		var k := pow(pow(absf(x), 7.0) + pow(absf(z), 7.0), -1.0 / 7.0) * (1.0 + 0.012 * sin(a * 9.0) + 0.012 * sin(a * 17.0 + 1.0))
		return Vector2(x * half.x, z * half.y) * k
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
	for i in 110:
		var a := i / 110.0 * TAU
		var e: Vector2 = edge.call(a)
		var o := Vector3(e.x, 0, e.y).normalized()
		for j in 3:
			m.blade(Vector3(c.x + e.x * 0.99, top - 0.04, c.y + e.y * 0.99) + Vector3(m.rng.randf_range(-0.15, 0.15), 0, m.rng.randf_range(-0.15, 0.15)),
					o * 0.22 + Vector3(0, m.rng.randf_range(-0.45, 0.22), 0), 0.06, deep, m.vary(Color("b3ca74")), 0.2, 0.03)
	# Small tufts where tiles meet, so the grid can be felt without being drawn.
	for x in int(b.size.x) + 1:
		for y in int(b.size.y) + 1:
			if m.rng.randf() < 0.6:
				var p := Vector3(b.position.x + x, top, b.position.y + y) + Vector3(m.rng.randf_range(-0.06, 0.06), 0, m.rng.randf_range(-0.06, 0.06))
				m.tuft(p, 4, 0.17, deep, m.vary(Color("bfd484")), 0.03)
				if m.rng.randf() < 0.25:
					m.daisy(p + Vector3(0.05, 0.12, 0), 0.05, Color("fbf6e6"), Color("f6d36b"), 6)
	_grounds[id] = _look.put(m, self)


## Old shell crust over a terrace that has not opened yet.
func _show_crust(id: String) -> void:
	var b := _bounds(id)
	var c := b.get_center()
	var top: float = TOP[id]
	var m := MeshKit.new(hash(id) % 50)
	m.surf(26, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := sin(v * PI * 0.5)
		var bump := 0.18 * sin(a * 5.0 + v * 6.0) + 0.12 * sin(a * 9.0 - v * 9.0)
		return Vector3(c.x + cos(a) * r * (b.size.x * 0.5 + 0.2), top - 2.4 + cos(v * PI * 0.5) * 2.7 + bump * r, c.y + sin(a) * r * (b.size.y * 0.5 + 0.2)),
		func(u: float, v: float, p: Vector3) -> Color:
			var band := 0.5 + 0.5 * sin(v * 22.0 + sin(u * TAU * 3.0))
			return m.vary(Color("e3cba9").lerp(Color("bd7f68"), smoothstep(0.5, 0.9, band) * 0.7).lerp(Color("7f9f86"), 0.4 * smoothstep(0.2, 0.9, sin(p.x * 2.0) * sin(p.z * 3.0))), 0.02), true)
	for i in 26:
		var a := m.rng.randf() * TAU
		var r := sqrt(m.rng.randf()) * 0.85
		var p := Vector3(c.x + cos(a) * r * b.size.x * 0.5, top - 2.45 + sqrt(1.0 - r * r) * 2.7, c.y + sin(a) * r * b.size.y * 0.5)
		m.ball(p, m.rng.randf_range(0.09, 0.22), m.vary(Color("e6dfcc")), 7, 5, 0.1)
	_crusts[id] = _look.put(m, self)


## The crust falls away and there is a terrace under it.
func open_terrace(id: String) -> void:
	_show_terrace(id)
	if _crusts.has(id):
		var crust: MeshInstance3D = _crusts[id]
		_crusts.erase(id)
		var tween := create_tween()
		for i in 8:
			tween.tween_property(crust, "position:x", 0.06 * (1 if i % 2 else -1), 0.07)
		tween.tween_property(crust, "position:y", -5.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(crust, "scale", Vector3(1.05, 0.9, 1.05), 1.6)
		tween.tween_callback(crust.queue_free)


func _build_ladder() -> void:
	var m := MeshKit.new(12)
	for z: float in [-0.34, 0.34]:
		m.stick(LADDER + Vector3(z, -0.3, 0.42), LADDER + Vector3(z, 0.85, 0.46), 0.05, Color("8a6a52"))
		m.tube([LADDER + Vector3(z, 0.7, 0.46), LADDER + Vector3(z, 0.1, 0.80), LADDER + Vector3(z, -2.0, 0.85), LADDER + Vector3(z, -6.0, 0.9)], [0.03, 0.03, 0.03, 0.03], Color("e2cfa4"), 5, 10)
	for i in 12:
		m.box(LADDER + Vector3(0, -0.15 - i * 0.45, 0.84), Vector3(0.72, 0.06, 0.08), Color("a98a66"))
	m.tube([LADDER + Vector3(-0.34, 0.62, 0.45), LADDER + Vector3(0, 0.50, 0.47), LADDER + Vector3(0.34, 0.62, 0.45)], [0.02, 0.02, 0.02], Color("d9694a"), 5, 6)
	_look.put(m, self)


# --- Things ---------------------------------------------------------------------------------------------------


func refresh() -> void:
	var now: float = sim.state.last_seen_utc
	var alive := {}
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var uid := int(thing.uid)
		alive[uid] = true
		var plant := thing.has("stage")
		var state := "%s %s %s" % [thing.id, thing.get("stage", ""), sim.has_gift(thing, now) if plant and sim.content.plants.has(thing.id) else ""]
		if _shown.get(uid) != state:
			var fresh := things.has(uid)
			_make_thing(thing, plant, state)
			if fresh:
				pop(uid)
		var tile := Sim.tile_of(thing)
		var node: Node3D = things[uid]
		var before := node.transform
		node.position = thing_middle(thing.id, tile, int(thing.get("turn", 0)), plant)
		if plant:
			if sim.item_at(tile).get("id") == "pot":
				node.position.y += 0.36
			node.rotation.y = uid * 1.3
		else:
			node.rotation.y = -int(thing.turn) * PI * 0.5
		if not node.transform.is_equal_approx(before):
			_batch.disturb(uid)
	_ground_things()
	for uid: int in things.keys():
		if not alive.has(uid):
			_batch.disturb(uid)
			things[uid].queue_free()
			things.erase(uid)
			_shown.erase(uid)


func _ground_things() -> void:
	_contact.clear()
	for thing: Dictionary in sim.state.home.items + sim.state.home.plants:
		var node: Node3D = things[int(thing.uid)]
		if node.visible:
			_contact.add_thing(Transform3D(Basis(Vector3.UP, node.rotation.y), node.position), thing.id, int(thing.get("stage", -1)))
	_contact.finish()


func _make_thing(thing: Dictionary, plant: bool, state: String) -> void:
	var uid := int(thing.uid)
	if things.has(uid):
		things[uid].queue_free()
	var node := Node3D.new()
	add_child(node)
	if plant and sim.content.plants.has(thing.id):
		_look.put_mesh(PlantModels.body(thing.id, int(thing.stage)), node)
		if sim.has_gift(thing, sim.state.last_seen_utc):
			_look.put_mesh(PlantModels.gift(thing.id), node)
	else:
		_look.put_mesh(ObjectModels.get_mesh(thing.id if sim.content.objects.has(thing.id) else "unknown"), node)
	things[uid] = node
	_batch.disturb(uid)
	_shown[uid] = state


## A little spring, so a touched thing answers at once.
func pop(uid: int, strength := 0.16) -> void:
	if not things.has(uid):
		return
	_batch.disturb(uid)
	var node: Node3D = things[uid]
	var tween := node.create_tween()
	node.scale = Vector3(1.0 + strength, 1.0 - strength, 1.0 + strength)
	tween.tween_property(node, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	for part: Node in node.get_children():
		if part is MeshInstance3D:
			part.set_instance_shader_parameter("flash", 0.8)
			tween.parallel().tween_method(func(v: float) -> void: part.set_instance_shader_parameter("flash", v), 0.8, 0.0, 0.5)


## Lifting a thing up to move it hides it where it was.
func show_thing(uid: int, on: bool) -> void:
	things[uid].visible = on
	_batch.disturb(uid)
	_ground_things()


func lamps() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for item: Dictionary in sim.state.home.items:
		var p := ObjectModels.lamp_point(item.id)
		if p != Vector3.INF and things.has(int(item.uid)):
			var w: Vector3 = things[int(item.uid)].global_transform * p
			out.append(Vector4(w.x, w.y, w.z, 1.0 if item.id == "lantern" else 0.55))
	return out


# --- Placing --------------------------------------------------------------------------------------------------


static func _grid_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	return paint


## Shows which tiles are free, and a see-through copy of the thing where it would go.
func show_ghost(id: String, tile: Vector2i, turn: int, plant: bool, fits: bool, covers: Array[Vector2i], free: Callable) -> void:
	var m := MeshKit.new()
	for level: String in sim.state.home.terraces:
		var r: Rect2i = Content.TERRACE_RECTS[level]
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var t := Vector2i(x, y)
				var c := Color(1, 0.97, 0.85, 0.30) if free.call(t) else Color(0.25, 0.2, 0.2, 0.16)
				if t in covers:
					c = Color(1, 0.98, 0.8, 0.85) if fits else Color(0.9, 0.3, 0.25, 0.7)
				var p := at(t, level) + Vector3(0, 0.05, 0)
				m.quad(p + Vector3(-0.46, 0, -0.46), p + Vector3(0.46, 0, -0.46), p + Vector3(0.46, 0, 0.46), p + Vector3(-0.46, 0, 0.46), c, p - Vector3(0, 1, 0))
	_grid.mesh = m.mesh()
	_grid.visible = true
	if _ghost == null or _ghost.name != id:
		if _ghost:
			_ghost.free()
		_ghost = Node3D.new()
		_ghost.name = id
		add_child(_ghost)
		_look.put_mesh(PlantModels.body(id, 0) if plant else ObjectModels.get_mesh(id), _ghost)
	_ghost.position = thing_middle(id, tile, turn, plant) + Vector3(0, 0.12, 0)
	_ghost.rotation.y = 0.0 if plant else -turn * PI * 0.5
	(_ghost.get_child(0) as MeshInstance3D).set_instance_shader_parameter("ghost", 1.0 if fits else -1.0)


func hide_ghost() -> void:
	_grid.visible = false
	if _ghost:
		_ghost.free()
		_ghost = null


# --- Company --------------------------------------------------------------------------------------------------


func show_animals() -> void:
	for node: Node3D in animals.values():
		node.queue_free()
	animals.clear()
	for id: String in sim.content.creatures:
		var step := sim.creature_step(id)
		# On its first look round it is only here for that one visit.
		if step == "" or (step == "passing" and sim.state.creatures[id].since_utc < sim.state.visit.started_utc):
			continue
		var count: int = {"passing": 1, "visiting": 2, "settled": 4}[step]
		var node := Node3D.new()
		add_child(node)
		match id:
			"crablets":
				for i in count:
					node.add_child(CreatureModels.crablet(_look))
			"tree_frog":
				node.add_child(CreatureModels.frog(_look))
			"hawk_moths":
				for i in mini(count, 3):
					node.add_child(CreatureModels.moth(_look))
		animals[id] = node
	if bartle:
		bartle.queue_free()
		bartle = null
	if Shore.bartle_is_visiting(sim):
		bartle = PersonModel.new()
		add_child(bartle)
		bartle.build(_look, Color("4f7391"), Color("6b5a4c"), "cap", Color("cfcac0"))
		bartle.position = Vector3(-2.2, 9.35, FRONT + 0.3)
		bartle.action = "sit"


func _find(tag: String, plant_id := "") -> Vector3:
	for item: Dictionary in sim.state.home.items:
		if tag != "" and tag in sim.content.objects.get(item.id, {}).get("tags", []) and things.has(int(item.uid)):
			return things[int(item.uid)].position
	for plant: Dictionary in sim.state.home.plants:
		if plant.id == plant_id and things.has(int(plant.uid)):
			return things[int(plant.uid)].position
	return Vector3(0, TOP.terrace_1, 2)


func animal_middle(id: String) -> Vector3:
	var node: Node3D = animals[id]
	return node.global_transform * (Vector3(0, 0.3, 0) if node.get_child_count() == 1 or id == "crablets" else node.get_child(0).position)


func animate(time: float, dt: float, watcher: Vector3, night: bool, crab_is_moving: bool) -> void:
	_batch.step(dt, things)
	for id: String in animals:
		var node: Node3D = animals[id]
		match id:
			"crablets":
				# They line up facing the way the crab faces, and march on the spot when it walks.
				node.position = _find("", "pigface") + Vector3(0, 0, 0.72)
				node.position.z = minf(node.position.z, FRONT - 0.15)
				for i in node.get_child_count():
					var c := node.get_child(i)
					var beat := maxf(0.0, sin(time * (5.0 if crab_is_moving else 1.4) - i * 0.4))
					c.position = Vector3((i - (node.get_child_count() - 1) * 0.5) * 0.40, 0.05 * beat, 0)
					c.get_node("claw_l").rotation.x = -1.2 * beat
					c.get_node("claw_r").rotation.x = -1.2 * maxf(0.0, sin(time * 1.4 - i * 0.4 + 2.0))
			"tree_frog":
				node.position = _find("water") + Vector3(0, 0.17, 0)
				var looking := watcher.distance_to(node.position) < 1.8
				node.get_child(0).get_node("throat").scale = Vector3.ONE * (0.6 if looking or not night else 1.0 + 0.9 * maxf(0.0, sin(time * 3.0)))
			"hawk_moths":
				node.position = _find("lamp")
				for i in node.get_child_count():
					var moth: Node3D = node.get_child(i)
					if night:
						Shore.fly_moth(moth, time, i, 0.55 + 0.1 * i, Vector3(0.1, 1.15, 0))
					else:
						# By day they could be bark.
						moth.position = Vector3(0.05, 0.45 + i * 0.22, 0.05)
						moth.rotation = Vector3(-PI * 0.5, 0, 0)
						moth.get_node("wing_l").rotation.z = 0.5
						moth.get_node("wing_r").rotation.z = -0.5
	if bartle:
		bartle.step(dt, false)
