class_name Headland
extends RefCounted
## The two dry places: Grass Shoulder, with somebody's old shell half sunk in its slope, and the Sounding Caves.
## Shore calls these at the moments it builds a place, puts out who is there, and moves things.

const RUST := Color("b9693f")
const SCRUB := Color("8f9250")
const SHELL_MIDDLE := Vector3(3.5, 0, -4.5)  ## Under the garden on top of it.
const SHELL_TOP := OldShell.TOP
const STONES := {"stone_1": [0, 1.35], "stone_2": [4, 1.05], "stone_3": [7, 0.80]}  ## The note each one rings, in semitones, and its size.
const HUM := "stone_2"  ## The one the cave answers to.
const ASIDE := 0.75  ## How far the side cave is turned towards the open side, where people look in from.
const OUT := Vector3(-0.62, 0, -0.12)  ## And how far out from the wall it stands, so that the wall doesn't hide it.
const MOUTH := [[3, 7], [4, 7], [5, 7], [4, 8], [5, 8]]  ## Shut by the boulder.
const ROLLED := [[0, 9], [1, 9], [2, 9], [0, 10], [1, 10], [2, 10]]  ## Where it ends up if it is pushed.
const STAIR := [[11, 6], [11, 7]]


static func _crag(m: MeshKit, p: Vector3, r: Vector3, green := true, dark := 0.0) -> void:
	var top := p.y + r.y
	m.glow = -1.75  # Dry rock and turf, not glazed.
	m.stuff = "rock"
	m.ball(p, r, func(_u: float, _v: float, q: Vector3) -> Color:
		var c := RUST.lerp(Color("d58f58"), 0.5 + 0.5 * sin(q.y * 5.2 + sin(q.x * 1.3) * 1.2 + q.z * 0.4)).lerp(Color("7d4634"), smoothstep(0.75, 0.95, sin(q.y * 9.0 + q.x)))
		if green:
			c = c.lerp(SCRUB, smoothstep(top - 0.75, top - 0.15, q.y + 0.2 * sin(q.x * 4.0 + q.z * 3.0)))
		return c.lerp(Color("3d2a30"), dark), 16, 11, 0.07)
	m.glow = 0.0
	m.stuff = ""


## How far along a line of sight (in the beach's own space) the side of the old shell is, or INF.
static func shell_along(origin: Vector3, ray: Vector3) -> float:
	return OldShell.along(SHELL_MIDDLE, origin, ray)


# --- Grass Shoulder ---------------------------------------------------------------------------------------------


static func grass_shoulder(s: Shore, m: MeshKit) -> void:
	for p: Array in [[1, 6], [0, 8], [6, 2], [15, 6], [14, 9], [4, 4], [13, 11], [2, 10], [5, 11], [15, 10]]:  # Trees and stones: see world/dress/grass_shoulder.gd.
		s._keep_off([p])
	s._keep_off([[2, 6], [1, 8], [7, 2], [5, 4], [15, 9], [0, 3], [1, 3], [1, 7], [2, 8], [5, 3], [6, 3], [6, 4], [7, 1], [7, 3], [7, 4], [15, 1], [15, 2], [15, 3], [15, 4], [15, 5]])
	s._keep_off([[0, 1], [1, 1], [0, 2], [1, 2], [2, 2], [0, 5], [1, 5], [2, 5], [0, 4], [1, 4], [15, 7], [14, 7], [15, 8], [4, 0], [5, 0], [6, 0], [7, 0]])
	# The skirt of the shell takes up the ground round the garden on top. Only the stair goes through it.
	for x in range(8, 15):
		for y in range(0, 7):
			if (x < 9 or x > 13 or y < 1 or y > 5) and [x, y] not in STAIR:
				s._keep_off([[x, y]])
	s._keep_off([[8, 7], [9, 7], [10, 7], [12, 7], [13, 7], [14, 7]])
	for i in 2:
		var t := Vector2i(11, 6 + i)
		var here := s.at(t)
		for k in 3:
			m.box(here + Vector3(0, -0.24 * k + 0.02, 0.29 * k + 0.02), Vector3(1.15, 0.14, 0.44), m.vary(Color("c9b79a"), 0.03), Vector3(0, 0.04 * (k - 1), 0))
	for p: Array in [["coast_rosemary", 4, 6, 1.1], ["coast_rosemary", 9, 11, 0.9], ["paper_daisy", 5, 9, 1.0], ["paper_daisy", 2, 11, 1.0], ["finger_lime", 14, 10, 1.1], ["grass_tree", 7, 5, 1.2]]:
		if Shore.bare and p[0] in ["paper_daisy"]:
			continue
		s._blocked[Vector2i(p[1], p[2])] = true
		m.xf = Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU).scaled(Vector3.ONE * p[3]), s.at(Vector2i(p[1], p[2])))
		PlantModels.grown(m, p[0])
		m.xf = Transform3D()


## The old shell itself. Hidden under grass until somebody looks, and grown over with flowers if it is left alone.
static func _shell(s: Shore, how: String) -> void:
	if s.extras.get("shell_as", "") == how:  # Asked for at every landing, and it seldom changes.
		return
	s.extras.shell_as = how
	var m := MeshKit.new(61)
	m.usual = "spiral_shell"
	var soft := MeshKit.new(63)
	OldShell.draw(m, soft, SHELL_MIDDLE, how)
	if how == "wild":
		_flowers(soft, SHELL_MIDDLE, 3.4, 40)
	if how == "clear":
		_tidy_garden(s, m, soft, SHELL_MIDDLE)
	else:
		ShoulderModels.brambles(soft, Vector3(SHELL_MIDDLE.x, 1.55, -0.35), 1.4, 1.7, 1.9)
	for part: Array in [["shell", m], ["shell_grass", soft]]:
		if s.extras.has(part[0]):
			s.extras[part[0]].queue_free()
			s.extras.erase(part[0])
		if not part[1].points.is_empty():
			s.extras[part[0]] = s._look.put(part[1], s)
	if s.extras.has("shell_grass"):
		s.extras.shell_grass.set_meta("no_shadow", true)
		s.extras.shell_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A cleared path, what is left of some beds, and the bench.
static func _tidy_garden(s: Shore, m: MeshKit, soft: MeshKit, c: Vector3) -> void:
	var y := Shore.tile_height("grass_shoulder", Vector2i(11, 2))
	for i in 4:
		s._flag(m, Vector3(3.5 + 0.08 * sin(i * 2.0), y, -2.6 - i * 0.85))
	for side: float in [-1.0, 1.0]:
		for i in 5:
			m.ball(Vector3(c.x + side * 0.85, y + 0.02, -2.5 - i * 0.55), Vector3(0.13, 0.10, 0.15), m.vary(Color("d9cbb0"), 0.04), 8, 5, 0.06)
	for i in 12:
		if Shore.bare:
			break
		var a := i * 2.4
		var p := Vector3(c.x + (1.35 + 0.09 * (i % 5)) * (1.0 if i % 2 else -1.0), y, -2.6 - 0.33 * i * 0.9)
		soft.tuft(p, 6, 0.4, Color("6f9a50"), Color("d6e49a"), 0.04, 0.6)
		soft.daisy(p + Vector3(0.1 * sin(a), 0.38, 0.1 * cos(a)), 0.12, [Color("f6e27a"), Color("f4f0e2"), Color("c9a2dc")][i % 3], Color("e9a23c"), 8)
	# The bench someone left: two shell-white ends and a plank worn in the middle.
	var b := s.at(s.spot("bench"))
	for x: float in [-0.62, 0.62]:
		m.box(b + Vector3(x, 0.19, -0.05), Vector3(0.14, 0.38, 0.42), Color("e6d6ba"))
	m.box(b + Vector3(0, 0.40, 0.0), Vector3(1.55, 0.08, 0.44), Color("a98a66"))
	m.box(b + Vector3(0, 0.74, -0.25), Vector3(1.50, 0.22, 0.06), Color("b59670"), Vector3(-0.14, 0, 0))
	for x: float in [-0.55, 0.55]:
		m.stick(b + Vector3(x, 0.38, -0.20), b + Vector3(x, 0.82, -0.28), 0.035, Color("8a6a52"))


static func _flowers(m: MeshKit, c: Vector3, wide: float, count: int) -> void:
	if Shore.bare:
		return
	for i in count:
		var a := m.rng.randf() * TAU
		var r := sqrt(m.rng.randf()) * wide
		var p := c + Vector3(cos(a) * r, SHELL_TOP + 0.05, sin(a) * r)
		var high := m.rng.randf_range(0.35, 0.75)
		m.blade(p, Vector3(0.02, high, 0), 0.02, Color("7f9152"), Color("a9b872"), 0.0, 0.0)
		m.glow = -0.28  # They hold a little of the moon.
		m.daisy(p + Vector3(0.02, high, 0), m.rng.randf_range(0.12, 0.19), [Color("f7df6e"), Color("fbf3e2"), Color("cf9fe0"), Color("ef8f6a")][i % 4], Color("e9a23c"), 6)
		m.glow = 0.0


## Its flowers get everywhere, once it is left alone.
static func _spread(s: Shore) -> void:
	if s.extras.has("spread"):
		s.extras.spread.queue_free()
		s.extras.erase("spread")
	if s.extras.how != "wild" or Shore.bare:
		return
	var m := MeshKit.new(62)
	for i in 50:
		var t := Vector2i(m.rng.randi() % 16, 6 + m.rng.randi() % 7)
		if Shore.tile_height("grass_shoulder", t) < 0.3 or s._blocked.has(t):
			continue
		var p := s.at(t) + Vector3(m.rng.randf_range(-0.42, 0.42), 0, m.rng.randf_range(-0.42, 0.42))
		var high := m.rng.randf_range(0.18, 0.4)
		m.blade(p, Vector3(0.02, high, 0), 0.018, Color("7f9152"), Color("a9b872"), 0.0, 0.0)
		m.glow = -0.28  # They hold a little of the moon.
		m.daisy(p + Vector3(0.02, high, 0), m.rng.randf_range(0.10, 0.15), [Color("f7df6e"), Color("fbf3e2"), Color("cf9fe0"), Color("ef8f6a")][i % 4], Color("e9a23c"), 6)
		m.glow = 0.0
	s.extras.spread = s._look.put(m, s)
	s.extras.spread.set_meta("no_shadow", true)
	s.extras.spread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- The Sounding Caves -------------------------------------------------------------------------------------------


static func sounding_caves(s: Shore, m: MeshKit) -> void:
	CaveModels.pier(s._tall)
	s._keep_off([[14, 11], [6, 12], [10, 14], [14, 9]])  # Boulders, from world/dress.
	for x in 16:
		for y in 8:
			if Shore.tile_height("sounding_caves", Vector2i(x, y)) > 2.5:
				s._blocked[Vector2i(x, y)] = true
	s._keep_off([[0, 8], [1, 8], [2, 8], [3, 8], [6, 7], [6, 8], [1, 9], [4, 1], [5, 1], [6, 1], [7, 1], [8, 1], [9, 1], [10, 1], [11, 1], [13, 4], [13, 8], [0, 9], [14, 8], [15, 8], [15, 9], [2, 7], [13, 7], [2, 1], [3, 1], [2, 2], [13, 1], [12, 1], [13, 2]])
	_pool_water(s)
	for c: Array in CaveModels.CRYSTALS:
		s.tells("crystals", c[0], 0.6 * c[2])
	# Three stones on a flat place. Each has a pale worn patch where it has been knocked.
	for id: String in STONES:
		var t := s.spot(id)
		s._blocked[t] = true
		var here := s.at(t)
		var size: float = STONES[id][1]
		var k := MeshKit.new(70 + int(STONES[id][0]))
		CaveModels.ringing_stone(k, size)
		s.extras[id] = s._look.put(k, s, here)
		s._contact.add(Transform3D(Basis.IDENTITY, here), Vector2.ONE * 0.5 * size, 0.7)
	# A side cave behind a leaning slab.
	var side := s.at(s.spot("marks")) + OUT
	var back := MeshKit.new(75)
	back.box(Vector3(0.52, 1.66, 0), Vector3(0.10, 0.92, 1.7), Color("4a3236"), Vector3.ZERO, 0.0)
	_marks(back)
	_way_down(back)
	s.extras.niche = s._look.put(back, s, side)
	s.extras.niche.rotation.y = ASIDE
	for t: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(-1, -1)]:
		s._blocked[s.spot("marks") + t] = true
	for z: float in [-1.05, 1.05]:
		CaveModels.knob(s._tall, side + Vector3(0.55, 1.0, z).rotated(Vector3.UP, ASIDE), Vector3(0.36, 1.35, 0.42))
	CaveModels.knob(s._tall, side + Vector3(0.6, 2.35, 0).rotated(Vector3.UP, ASIDE), Vector3(0.95, 0.42, 0.95))
	# The burrow in the rocks where the penguin sleeps the day away.
	var hole := s.at(s.spot("penguin"))
	CaveModels.outcrop(s._tall, hole + Vector3(-1.0, 0.1, 0.0), Vector2(0.50, 0.62), 1.15, 0.0)
	s._stands(s._tall, Vector3(10000, 0, 0))  # None of these moves aside: the blocks they are drawn round stay too.
	m.ball(hole + Vector3(-0.50, 0.22, 0.05), Vector3(0.16, 0.27, 0.27), Color("33242a"), 10, 7)
	s._keep_off([[1, 11]])
	_roof(s)


## Under the marks, steps that go down into the rock, with a light at the bottom, or nearly. See play/pastimes/chamber.gd.
static func _way_down(m: MeshKit) -> void:
	for side: float in [-1.0, 1.0]:
		m.box(Vector3(0.52, 0.62, 0.68 * side), Vector3(0.14, 1.30, 0.36), Color("5a4044"), Vector3(0, 0, 0.03 * side), 0.03)
		m.quad(Vector3(0.45, 1.24, 0.52 * side), Vector3(1.55, 1.24, 0.52 * side), Vector3(1.55, -0.9, 0.52 * side), Vector3(0.45, -0.9, 0.52 * side), Color("1d2530"), Vector3(1.0, 0.2, 0.0))
	m.glow = 0.9
	m.quad(Vector3(1.55, 1.24, -0.52), Vector3(1.55, 1.24, 0.52), Vector3(1.55, -0.9, 0.52), Vector3(1.55, -0.9, -0.52), Color("2f8f98"), Vector3(0, 0.2, 0))
	for i in 5:
		m.glow = 0.12 * i
		m.box(Vector3(0.40 + 0.24 * i, 0.04 - 0.17 * i, 0), Vector3(0.26, 0.16, 1.04), Color("8a7274").lerp(Color("4fb0b4"), 0.22 * i), Vector3.ZERO, 0.02)
	m.glow = 0.0


## One mark for every landing somebody made. Six of them, the last not quite finished.
static func _marks(m: MeshKit) -> void:
	m.glow = 0.55
	var pale := Color("f3dcb8")
	for i in 6:
		var p := Vector3(0.455, 1.84 - 0.37 * (i / 3), -0.5 + 0.5 * (i % 3))
		match i:
			0: # A lot of sky.
				m.stick(p + Vector3(0, -0.10, -0.16), p + Vector3(0, -0.10, 0.16), 0.016, pale, 5)
			1:  # A river.
				m.tube([p + Vector3(0, 0.16, -0.05), p + Vector3(0, 0.05, 0.06), p + Vector3(0, -0.05, -0.06), p + Vector3(0, -0.16, 0.05)], [0.016, 0.016, 0.016, 0.016], pale, 5, 9)
			2:  # A pool with steps.
				for k in 3:
					m.stick(p + Vector3(0, 0.12 - 0.11 * k, -0.14 + 0.09 * k), p + Vector3(0, 0.12 - 0.11 * k, 0.0 + 0.09 * k), 0.016, pale, 5)
			3:  # Grass, and a round back.
				m.tube([p + Vector3(0, -0.12, -0.16), p + Vector3(0, 0.10, 0), p + Vector3(0, -0.12, 0.16)], [0.016, 0.016, 0.016], pale, 5, 9)
			4:  # Three stones.
				for k in 3:
					m.stick(p + Vector3(0, -0.12, -0.12 + 0.12 * k), p + Vector3(0, 0.12 - 0.07 * k, -0.12 + 0.12 * k), 0.022, pale, 5)
			5:  # A house with a line beside it. The line stops short.
				m.tube([p + Vector3(0, -0.12, -0.14), p + Vector3(0, 0.03, -0.14), p + Vector3(0, 0.14, -0.05), p + Vector3(0, 0.03, 0.04), p + Vector3(0, -0.12, 0.04)], [0.015, 0.015, 0.015, 0.015, 0.015], pale, 5, 12)
				m.stick(p + Vector3(0, 0.02, 0.06), p + Vector3(0, 0.0, 0.13), 0.012, pale, 5)
	m.glow = 0.0


## The roof lies on the walls. All of it goes when it would hide whoever is inside, and all of it stays when you look in
## from the sea. Its shadow stays either way, so the light inside doesn't change.
static func _roof(s: Shore) -> void:
	var m := MeshKit.new(77)
	CaveModels.brow(s, m)
	var green := MeshKit.new(78)
	CaveModels.green(s, green)
	var roof := s._look.put(m, s)
	roof.material_override = s._look.tall
	roof.set_meta("no_shadow", true)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shade := s._look.put_mesh(roof.mesh, s)
	shade.material_override = s._look.tall
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shade.set_meta("only_shadow", true)
	shade.set_instance_shader_parameter("stay", 1.0)
	s.extras.roof = roof
	s.extras.rock = roof.mesh.generate_triangle_mesh()
	s.extras.clear_for = 1.0
	if not green.points.is_empty():
		var leaves := s._look.put(green, roof, Vector3.ZERO, false)
		leaves.material_override = s._look.tall
		leaves.set_meta("no_shadow", true)
	# A tree the wind has bent, on top, and a smaller one. They come and go with the roof.
	var trees := Nature.new(s, 3)
	trees.put("banksia", Vector3(-4.6, 6.2, -5.2), 0.3, 1.25, Nature.SINKS)
	trees.put("banksia", Vector3(5.6, 5.7, -5.8), 0.9, 0.85, Nature.SINKS)
	for node: MeshInstance3D in trees.finish(s._look):
		if node:
			node.set_meta("no_shadow", true)
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			roof.add_child(node)
	s.extras.stay = 1.0


static func _pool_water(s: Shore) -> void:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var wet := func(p: Vector2) -> bool: return Shore.tile_height("sounding_caves", Vector2i(floori(p.x + 8.0), floori(p.y + 8.0))) < 0.0
	var grid := {}
	for j in range(2, 14):
		for i in range(8, 23):
			var p := Vector2(i * 0.5 - 8.0, j * 0.5 - 8.0)
			var near := 0.0
			for a in 8:
				for reach: float in [0.25, 0.7, 1.2]:
					if not wet.call(p + Vector2.from_angle(a * TAU / 8.0) * reach):
						near = maxf(near, 1.0 - reach / 1.6)
			grid[Vector2i(i, j)] = points.size()
			points.append(Vector3(p.x, 0.28, p.y))
			colors.append(Color(near, 0, 0))
	for g: Vector2i in grid:
		if grid.has(g + Vector2i.ONE) and wet.call(Vector2(g.x * 0.5 - 7.75, g.y * 0.5 - 7.75)):
			indices.append_array([grid[g], grid[g + Vector2i(1, 0)], grid[g + Vector2i(0, 1)], grid[g + Vector2i(1, 0)], grid[g + Vector2i.ONE], grid[g + Vector2i(0, 1)]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/cave_pool.gdshader")
	paint.set_shader_parameter("waves", s._look.waves)
	_plain(s, "ground_pool", mesh, paint)


static func _plain(s: Shore, name: String, mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = name
	node.mesh = mesh
	node.material_override = paint
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)
	return node


## The back wall is in daylight once the stone is out of the way. Until then it is dark, and the glow worms have it.
static func _inside(s: Shore, pushed: bool) -> void:
	for id: String in ["wall", "worms", "boulder"]:
		if s.extras.has(id):
			s.extras[id].queue_free()
			s.extras.erase(id)
	s.extras.wall = CaveModels.inside(s, pushed)
	var b := MeshKit.new(81)
	CaveModels.boulder(b)
	s._stands(b, Vector3.ZERO)
	s.extras.boulder = s._look.put(b, s, boulder_at(pushed))
	s.extras.boulder.material_override = s._look.tall  # Out of the way for whoever walks behind it.
	s.extras.boulder.rotation.z = 0.9 if pushed else 0.0
	for t: Array in MOUTH:
		if pushed:
			s._blocked.erase(Vector2i(t[0], t[1]))
		else:
			s._blocked[Vector2i(t[0], t[1])] = true
	for t: Array in ROLLED:
		if pushed:
			s._blocked[Vector2i(t[0], t[1])] = true
	if pushed:
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = CaveModels.glow_worm()
	many.instance_count = 100
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 100:
		var p := Vector3(rng.randf_range(-5.6, 5.6), 0, rng.randf_range(-6.4, -0.9))
		p.y = CaveModels.ceiling(p.x, p.z) - 0.02
		var long := rng.randf_range(0.35, 1.0)
		var wide := 1.0
		if i % 5 < 2:  # Some on the wall at the back, clear of its folds.
			p = Vector3(p.x, rng.randf_range(1.9, 3.4), -5.95)
			long = 0.45
			wide = 1.6
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide, long, wide)), p))
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), long))
	var node := MultiMeshInstance3D.new()
	node.name = "ground_worms"
	node.multimesh = many
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/worms.gdshader")
	node.material_override = paint
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(node)
	s.extras.worms = node


static func boulder_at(pushed: bool) -> Vector3:
	return Vector3(-7.0, 1.25, 2.1) if pushed else Vector3(-3.0, 1.75, 0.15)


## Where the slab stands in front of the way down, or leans once it has rolled aside.
static func slab_at(s: Shore, open: bool) -> Vector3:
	return s.at(s.spot("marks")) + OUT + (Vector3(0.22, -0.05, 1.62) if open else Vector3(0.22, 0, 0)).rotated(Vector3.UP, ASIDE)


static func _slab(s: Shore, open: bool) -> void:
	if not s.extras.has("slab"):
		var m := MeshKit.new(76)
		m.box(Vector3(0, 1.0, 0), Vector3(0.24, 2.05, 1.75), Color("8d6e64"), Vector3(0, 0, 0.10), 0.05)
		s.extras.slab = s._look.put(m, s)
		s.extras.slab.rotation.y = ASIDE
		var card := PlaneMesh.new()  # The light from below, out over the ground, so that nobody walks past it.
		card.size = Vector2(2.6, 2.4)
		var light := MeshInstance3D.new()
		light.mesh = card
		light.material_override = ShaderMaterial.new()
		light.material_override.shader = load("res://look/shaders/way_light.gdshader")
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.set_meta("no_shadow", true)
		light.position = Vector3(-0.85, 0.05, 0)
		s.extras.niche.add_child(light)
		s.extras.way_light = light
	s.extras.way_light.visible = open
	if open:
		s._blocked[s.spot("marks") + Vector2i(1, 1)] = true
	s.extras.slab.position = slab_at(s, open)


# --- Who is there ---------------------------------------------------------------------------------------------------


static func life(s: Shore, sim: Sim) -> void:
	match s.place:
		"grass_shoulder":
			var found: bool = "s_old_shell" in sim.state.secrets
			var how: String = sim.state.choices.get("c_garden", "wild" if found else "hidden")
			if not found:
				how = "hidden"
			s.extras.how = how
			for t: Array in STAIR:
				if how == "clear":
					s._blocked.erase(Vector2i(t[0], t[1]))
				else:
					s._blocked[Vector2i(t[0], t[1])] = true
			if how == "clear":
				s._blocked[s.spot("bench")] = true
			_shell(s, how)
			_spread(s)
			s._add_animal("honeyeater", Regulars.pair(s._look))
			# On the bare branch by the way up. More of them come once the garden is left to itself.
			s.animals.honeyeater.position = s.at(Vector2i(4, 4)) + Vector3(0.55, 2.02, 0.12)
			s.animals.honeyeater.rotation.y = PI
			if how == "wild":
				for i in 2:
					var more := Regulars.pair(s._look)
					s.animals.honeyeater.add_child(more)
					more.name = "more_%d" % i
			if s.extras.has("gap"):
				s.extras.gap.queue_free()
				s.extras.erase("gap")
			if how == "wild":
				s.animals.honeyeater.get_node("more_0").global_position = s.to_global(SHELL_MIDDLE + Vector3(-0.8, SHELL_TOP + 0.1, 3.2))
				s.animals.honeyeater.get_node("more_1").global_position = s.to_global(SHELL_MIDDLE + Vector3(2.0, SHELL_TOP + 0.1, 2.6))
		"sounding_caves":
			var chosen: String = sim.state.choices.get("c_stone", "")
			_inside(s, chosen == "push")
			_slab(s, "s_marks" in sim.state.secrets)
			if not Folk.is_aboard(sim, "ines"):
				var ines := FolkModels.ines(s._look)
				s.add_child(ines)
				ines.position = s.at(s.spot("ines"))
				ines.rotation.y = PI + 0.45
				s.people.ines = ines
			if not s.extras.has("lantern"):
				s.extras.lantern = s._look.put_mesh(ObjectModels.get_mesh("lantern"), s, Vector3(3.85, 0.6, 1.75))
				s.extras.lantern.scale = Vector3.ONE * 0.6
			s._add_animal("penguin", Regulars.make(s._look, "little_penguin"))
			s.animals.penguin.rotation.y = 0.9


## Takes the roof away while any of it is between the camera and the player.
static func hold_roof(s: Shore, eye: Vector3, person: Vector3, dt: float) -> void:
	if not s.extras.has("roof"):
		return
	# Coming back it has to clear them by more, and for a moment, so that it never flickers.
	var wide := 0.45 if s.extras.stay > 0.5 else 0.8
	s.extras.clear_for = 0.0 if roof_hides(s, eye, person, wide) else s.extras.clear_for + dt
	s.extras.stay = move_toward(s.extras.stay, float(s.extras.clear_for > 0.3 or (s.extras.clear_for > 0.0 and s.extras.stay == 1.0)), dt * 3.0)
	for part: GeometryInstance3D in [s.extras.roof] + s.extras.roof.get_children():
		part.set_instance_shader_parameter("stay", 2.0 - s.extras.stay)
		part.visible = s.extras.stay > 0.0
	if s.extras.has("worms"):
		s.extras.worms.visible = s.extras.stay > 0.9


## Whether the roof is in front of the player's hat, face, sides or feet. `wide` is how much room they need.
static func roof_hides(s: Shore, eye: Vector3, person: Vector3, wide: float) -> bool:
	var from := s.to_local(eye)
	var at := s.to_local(person)
	var side := (at - from).cross(Vector3.UP).normalized() * wide
	for to: Vector3 in [Vector3(0, 1.25 + wide, 0), Vector3(0, 0.1, 0), Vector3(0, 1.4, 0) + side, Vector3(0, 1.4, 0) - side]:
		if s.extras.rock.intersect_segment(from, at + to):
			return true
	return false


## A wall of the cave goes while the camera is behind it.
static func hold_walls(s: Shore, eye: Vector3) -> void:
	if not s.extras.has("wall"):
		return
	var from := s.to_local(eye)
	var wall: Node3D = s.extras.wall
	wall.get_node("back").visible = from.z > -6.6
	wall.get_node("left").visible = from.x > -5.9
	wall.get_node("right").visible = from.x < 5.9


## How high something of the headland's stands at a point, for the camera to look over: the old shell, or the
## stone over the side cave. The cave's roof and walls are not counted, because they go away.
static func high(s: Shore, x: float, z: float) -> float:
	if s.place == "grass_shoulder":
		return OldShell.high(SHELL_MIDDLE, x, z)
	if s.place == "sounding_caves":
		var side := s.at(s.spot("marks")) + Vector3(0.6, 2.85, 0)
		if absf(x - side.x) < 0.55 and absf(z - side.z) < 1.5:
			return side.y
	return 0.0


static func animate(s: Shore, time: float, dt: float, watcher: Vector3) -> void:
	if s.animals.has("honeyeater"):
		var day: bool = s._look.night < 0.5
		for bird: Animal in s.animals.honeyeater.find_children("*", "Animal", true, false):
			Regulars.live(bird, dt, bird.get_parent().global_transform.affine_inverse() * s.to_global(watcher), day)
	if s.place == "sounding_caves" and s.animals.has("penguin") and not Named.all().has("norris"):  # Then he goes about by himself: see world/neighbours/norris.gd.
		Regulars.live(s.animals.penguin, dt, watcher, s._look.night > 0.3)
