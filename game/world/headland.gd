class_name Headland
extends RefCounted
## The two dry places: Grass Shoulder, with somebody's old shell half sunk in its slope, and the Sounding Caves.
## Shore calls these at the moments it builds a place, puts out who is there, and moves things.

const RUST := Color("b9693f")
const SCRUB := Color("8f9250")
const SHELL_MIDDLE := Vector3(3.5, 0, -4.5)  ## Under the garden on top of it.
const SHELL_TOP := 3.70
const STONES := {"stone_1": [0, 1.35], "stone_2": [4, 1.05], "stone_3": [7, 0.80]}  ## The note each one rings, in semitones, and its size.
const HUM := "stone_2"  ## The one the cave answers to.
const MOUTH := [[3, 7], [4, 7], [5, 7], [4, 8], [5, 8]]  ## Shut by the boulder.
const ROLLED := [[0, 9], [1, 9], [2, 9], [0, 10], [1, 10], [2, 10]]  ## Where it ends up if it is pushed.
const STAIR := [[11, 6], [11, 7]]


## A little colour of its own for some of the ground.
static func ground(place: String, t: Vector2i, top: Color) -> Color:
	if place == "grass_shoulder" and t.x >= 9 and t.x <= 13 and t.y >= 1 and t.y <= 5:
		return Color("8a7a52").lerp(top, 0.35)  # Good black soil, once.
	if place == "sounding_caves" and t.y <= 7:
		return Color("8a5a48").lerp(top, 0.25 + 0.05 * t.y)
	return top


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


## How far along a line of sight (in the beach's own space) the side of the old shell is, or INF. The garden on top and
## the stair up to it are ground to walk on, so they don't count.
static func shell_along(origin: Vector3, ray: Vector3) -> float:
	for i in 400:
		var p := origin + ray * i * 0.2
		var gap := Vector2(p.x - SHELL_MIDDLE.x, p.z - SHELL_MIDDLE.z).length()
		if p.y < 0.0:
			return INF
		if p.y < SHELL_TOP and gap < lerpf(4.7, 3.7, pow(asin(p.y / SHELL_TOP) / (PI * 0.5), 1.9)):
			var before := p - ray * 0.2
			return INF if before.y >= SHELL_TOP else i * 0.2
	return INF


# --- Grass Shoulder ---------------------------------------------------------------------------------------------


static func grass_shoulder(s: Shore, m: MeshKit) -> void:
	for p: Array in [[1, 6, 1.35], [0, 8, 1.1], [6, 2, 1.45], [15, 6, 1.2], [14, 9, 1.0], [4, 4, 1.2]]:
		s._block(s._tall, p[0], p[1], Scenery.banksia, p[2])
	s._keep_off([[2, 6], [1, 8], [7, 2], [5, 4], [15, 9], [0, 3], [1, 3], [1, 7], [2, 8], [5, 3], [6, 3], [6, 4], [7, 1], [7, 3], [7, 4], [15, 1], [15, 2], [15, 3], [15, 4], [15, 5]])
	for p: Array in [[-7.0, 2.2, -5.6, 1.7, 1.6, 1.5], [-6.4, 1.7, -2.4, 1.3, 1.1, 1.2], [7.6, 1.2, 0.4, 1.0, 0.9, 1.1], [-2.6, 1.6, -7.8, 1.6, 0.9, 1.0]]:
		var q := Vector3(p[0], p[1], p[2])
		_crag(s._tall, q, Vector3(p[3], p[4], p[5]))
		s._stands(s._tall, q)
	s._keep_off([[0, 1], [1, 1], [0, 2], [1, 2], [2, 2], [0, 5], [1, 5], [2, 5], [0, 4], [1, 4], [15, 7], [14, 7], [15, 8], [4, 0], [5, 0], [6, 0]])
	for p: Array in [[13, 11, 1.2], [2, 10, 0.9], [5, 11, 0.7], [15, 10, 1.1]]:
		s._block(m, p[0], p[1], func(k: MeshKit, at: Vector3, size: float) -> void: Scenery.rock(k, at, size, Color("c98a62")), p[2])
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
	# Long silver grass everywhere but the wide way that something once walked up.
	if not Shore.bare:
		for i in 150:
			var t := Vector2i(m.rng.randi() % 16, m.rng.randi() % 13)
			var way := absf(t.x - (11.0 - maxf(0.0, t.y - 8.0) * 0.9)) < 1.6 and t.y >= 6
			if Shore.tile_height("grass_shoulder", t) < 0.3 or way or (t.x >= 8 and t.x <= 14 and t.y <= 6) or s._blocked.has(t):
				continue
			var p := s.at(t) + Vector3(m.rng.randf_range(-0.4, 0.4), 0, m.rng.randf_range(-0.4, 0.4))
			m.tuft(p, 8, m.rng.randf_range(0.5, 0.95), Color("9aa078"), Color("efe9cf"), 0.035, 0.55)
	for p: Array in [[7.9, 8.4, 1.0], [8.2, 9.5, 1.0], [12.9, 8.3, 1.0], [12.6, 9.4, 0.9], [7.2, 10.7, 0.9], [11.6, 10.8, 0.8]]:
		if Shore.bare:
			break
		var at := Vector3(p[0] - 7.5, Shore.tile_height("grass_shoulder", Vector2i(int(p[0]), int(p[1]))), p[1] - 7.5)
		for k in 3:
			m.tuft(at + Vector3(0.22 * (k - 1), 0, 0.1 * k), 12, 1.05 * p[2], Color("8d9a66"), Color("f4eecf"), 0.045, 0.4)
	for p: Array in [["coast_rosemary", 4, 6, 1.1], ["coast_rosemary", 9, 11, 0.9], ["paper_daisy", 5, 9, 1.0], ["paper_daisy", 2, 11, 1.0], ["finger_lime", 14, 10, 1.1], ["grass_tree", 7, 5, 1.2]]:
		if Shore.bare and p[0] in ["paper_daisy"]:
			continue
		s._blocked[Vector2i(p[1], p[2])] = true
		m.xf = Transform3D(Basis(Vector3.UP, m.rng.randf() * TAU).scaled(Vector3.ONE * p[3]), s.at(Vector2i(p[1], p[2])))
		PlantModels.grown(m, p[0])
		m.xf = Transform3D()


## The old shell itself. Hidden under grass until somebody looks, and grown over with flowers if it is left alone.
static func _shell(s: Shore, how: String) -> void:
	var m := MeshKit.new(61)
	m.usual = "spiral_shell"
	var c := SHELL_MIDDLE
	var paint := func(u: float, v: float, p: Vector3) -> Color:
		var band := 0.5 + 0.5 * sin(v * 17.0 + u * TAU * 1.0)
		var pattern := Color("e9d3b0").lerp(Color("b86a4c"), smoothstep(0.55, 0.75, band)).lerp(Color("7d5a56"), 0.35 * smoothstep(0.8, 1.0, sin(u * TAU * 24.0 + v * 9.0)))
		var moss := 0.5 + 0.5 * sin(p.x * 2.1 + p.z * 1.3) * cos(p.z * 1.9 - p.y)
		var green := Color("8d9a5c").lerp(Color("b5b374"), moss)
		if v > 0.83:  # The garden on top.
			return Color("8a7a52").lerp(Color("7f9a4a"), 0.45 + 0.35 * moss)
		if how == "hidden":
			return green.lerp(pattern.darkened(0.1), 0.12)
		return pattern.lerp(green, (0.85 if how == "wild" else 0.55) * smoothstep(0.55 if how == "wild" else 0.72, 0.9, moss + 0.25 * v))
	m.surf(56, 20, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := 0.0
		var y := 0.0
		if v < 0.8:
			var k := v / 0.8
			r = lerpf(4.75, 3.62, pow(k, 1.9)) + 0.13 * sin(v * 17.0 + a) + 0.05 * sin(a * 9.0)
			y = lerpf(-0.6, SHELL_TOP, sin(k * PI * 0.5))
		else:
			var k := (v - 0.8) / 0.2
			r = [3.62, 3.50, 1.8, 0.0][clampi(roundi(k * 4.0) - (0 if k < 0.3 else 1), 0, 3)]
			y = SHELL_TOP + (0.0 if k < 0.1 else 0.07)
		var p := Vector3(cos(a) * r, y, sin(a) * r)
		if absf(p.x) < 0.75 and p.z > 0.0:  # Cut away for the stair.
			p.z = minf(p.z, 2.42)
		return c + p, paint, true)
	m.glow = -1.75
	m.ball(c + Vector3(0, SHELL_TOP + 0.02, -0.2), Vector3(3.3, 0.09, 3.0), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("8a7a52").lerp(Color("7f9a4a"), 0.5 + 0.35 * sin(p.x * 2.1) * cos(p.z * 1.7)), 28, 6)
	m.glow = 0.0
	# Its mouth, sunk nearly to the top lip on the side away from the sea wind, with a doorpost still in it.
	var lip := []
	for i in 9:
		var a := lerpf(-0.15, PI + 0.15, i / 8.0)
		lip.append(c + Vector3(-4.55 + 0.35 * sin(a), 0.7 + sin(a) * 1.45, 0.9 + cos(a) * 1.25))
	var thick := []
	thick.resize(9)
	thick.fill(0.22)
	m.tube(lip, thick, Color("f0dcc0") if how != "hidden" else Color("9aa06a"), 9, 20)
	m.ball(c + Vector3(-4.12, 0.75, 0.9), Vector3(0.45, 1.35, 1.1), Color("3a2c30"), 12, 8)
	if how != "hidden":
		m.stick(c + Vector3(-4.62, 0.4, 0.35), c + Vector3(-4.62, 1.85, 0.45), 0.07, Color("8a6a52"))
		m.box(c + Vector3(-4.66, 1.88, 0.9), Vector3(0.16, 0.13, 1.25), Color("8a6a52"), Vector3(0.08, 0, 0))
	if how != "clear" and not Shore.bare:
		var tips: Array = [Color("efe9cf"), Color("efe9cf")] if how == "hidden" else [Color("d6e49a"), Color("f2ead0")]
		for i in 150 if how == "hidden" else 90:
			var a := m.rng.randf() * TAU
			var r := m.rng.randf_range(0.4, 3.5)
			var out := m.rng.randf() < 0.45
			var p := c + Vector3(cos(a) * r, SHELL_TOP + 0.05, sin(a) * r)
			if out:
				p = c + Vector3(cos(a) * 4.1, 2.35 + m.rng.randf_range(-0.2, 0.2), sin(a) * 4.1)
			if absf(p.x - c.x) < 0.9 and p.z > c.z + 2.2 and how == "clear":
				continue
			m.tuft(p, 7, m.rng.randf_range(0.5, 0.9), Color("8d9a66"), tips[i % 2], 0.04, 0.7)
	if how == "wild":
		_flowers(m, c, 3.4, 70)
	if how == "hidden" or how == "wild":  # Brambles across the stair.
		for i in 7:
			var x := c.x - 0.7 + 0.24 * i
			var y := 1.9 + 0.25 * (i % 3)
			m.tube([Vector3(x, 1.6, -0.1), Vector3(x + 0.35, y + 0.9, -0.7), Vector3(x - 0.2, y + 1.3, -1.6)], [0.045, 0.04, 0.02], Color("6f7a48"), 6, 9)
			for k in 4:
				m.ball(Vector3(x + 0.2 * sin(k * 2.0 + i), y + 0.35 + 0.28 * k, -0.35 - 0.3 * k), Vector3(0.23, 0.15, 0.21), m.vary(Color("7f9152"), 0.05), 8, 5, 0.1)
	if how == "clear":
		_tidy_garden(s, m, c)
	if s.extras.has("shell"):
		s.extras.shell.queue_free()
	s.extras.shell = s._look.put(m, s)


## A cleared path, what is left of some beds, and the bench.
static func _tidy_garden(s: Shore, m: MeshKit, c: Vector3) -> void:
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
		m.tuft(p, 6, 0.4, Color("6f9a50"), Color("d6e49a"), 0.04, 0.6)
		m.daisy(p + Vector3(0.1 * sin(a), 0.38, 0.1 * cos(a)), 0.12, [Color("f6e27a"), Color("f4f0e2"), Color("c9a2dc")][i % 3], Color("e9a23c"), 8)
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
		m.daisy(p + Vector3(0.02, high, 0), m.rng.randf_range(0.12, 0.19), [Color("f7df6e"), Color("fbf3e2"), Color("cf9fe0"), Color("ef8f6a")][i % 4], Color("e9a23c"), 8)


## Its flowers get everywhere, once it is left alone.
static func _spread(s: Shore) -> void:
	if s.extras.has("spread"):
		s.extras.spread.queue_free()
		s.extras.erase("spread")
	if s.extras.how != "wild" or Shore.bare:
		return
	var m := MeshKit.new(62)
	for i in 95:
		var t := Vector2i(m.rng.randi() % 16, 6 + m.rng.randi() % 7)
		if Shore.tile_height("grass_shoulder", t) < 0.3 or s._blocked.has(t):
			continue
		var p := s.at(t) + Vector3(m.rng.randf_range(-0.42, 0.42), 0, m.rng.randf_range(-0.42, 0.42))
		var high := m.rng.randf_range(0.18, 0.4)
		m.blade(p, Vector3(0.02, high, 0), 0.018, Color("7f9152"), Color("a9b872"), 0.0, 0.0)
		m.daisy(p + Vector3(0.02, high, 0), m.rng.randf_range(0.10, 0.15), [Color("f7df6e"), Color("fbf3e2"), Color("cf9fe0"), Color("ef8f6a")][i % 4], Color("e9a23c"), 7)
	s.extras.spread = s._look.put(m, s)


# --- The Sounding Caves -------------------------------------------------------------------------------------------


static func sounding_caves(s: Shore, m: MeshKit) -> void:
	# Rock on top of the walls, so they read as a cliff that goes on up.
	for p: Array in [[-7.4, 3.3, -5.8, 1.9, 1.7, 1.9], [-7.3, 3.2, -2.6, 1.7, 1.5, 1.9], [-7.2, 2.5, 0.2, 1.4, 1.1, 1.2], [7.4, 3.3, -5.8, 1.9, 1.8, 1.9], [7.3, 3.3, -2.8, 1.7, 1.6, 1.9], [7.2, 2.5, 0.2, 1.4, 1.1, 1.2],
			[-4.6, 3.7, -8.2, 2.2, 1.9, 1.3], [-1.4, 3.9, -8.5, 2.2, 2.1, 1.3], [1.8, 3.9, -8.5, 2.2, 2.0, 1.3], [4.9, 3.7, -8.2, 2.2, 1.9, 1.3], [-7.8, 4.2, -8.6, 2.0, 2.0, 1.8], [7.8, 4.2, -8.6, 2.0, 2.0, 1.8]]:
		var q := Vector3(p[0], p[1], p[2])
		_crag(s._tall, q, Vector3(p[3], p[4], p[5]))
		s._stands(s._tall, q)
	# The pier in the middle of the mouth.
	_crag(s._tall, Vector3(-0.60, 2.5, -0.55), Vector3(0.62, 2.2, 0.46), false)
	s._stands(s._tall, Vector3(-0.6, 0, -0.62))
	for p: Array in [[14, 11, 1.1], [0, 12, 1.0], [6, 12, 0.7], [10, 14, 0.8], [14, 9, 0.9]]:
		s._block(m, p[0], p[1], func(k: MeshKit, at: Vector3, size: float) -> void: Scenery.rock(k, at, size, Color("b9785a")), p[2])
	for x in 16:
		for y in 8:
			if Shore.tile_height("sounding_caves", Vector2i(x, y)) > 2.5:
				s._blocked[Vector2i(x, y)] = true
	s._keep_off([[0, 8], [1, 8], [2, 8], [3, 8], [6, 7], [6, 8], [1, 9], [4, 1], [5, 1], [6, 1], [7, 1], [8, 1], [9, 1], [10, 1], [11, 1], [13, 4], [13, 8], [0, 9], [14, 8], [15, 8], [15, 9], [2, 7], [13, 7], [2, 1], [3, 1], [2, 2], [13, 1], [12, 1], [13, 2]])
	_pool_water(s)
	# Three stones on a flat place. Each has a pale worn patch where it has been knocked.
	for id: String in STONES:
		var t := s.spot(id)
		s._blocked[t] = true
		var here := s.at(t)
		var size: float = STONES[id][1]
		var k := MeshKit.new(70 + int(STONES[id][0]))
		k.ball(Vector3(0, 0.52 * size, 0), Vector3(0.30 * size, 0.72 * size, 0.24 * size), func(_u: float, _v: float, p: Vector3) -> Color:
			return Color("8f9aa3").lerp(Color("c5ced0"), 0.5 + 0.5 * sin(p.y * 11.0)).lerp(Color("f2ead8"), smoothstep(0.20, 0.10, p.distance_to(Vector3(0, 0.75 * size, 0.24 * size)))), 14, 11, 0.04)
		s.extras[id] = s._look.put(k, s, here)
		s._contact.add(Transform3D(Basis.IDENTITY, here), Vector2.ONE * 0.5 * size, 0.7)
	# A side cave behind a leaning slab.
	var side := s.at(s.spot("marks"))
	var back := MeshKit.new(75)
	back.box(Vector3(0.52, 1.05, 0), Vector3(0.10, 2.1, 1.7), Color("4a3236"), Vector3.ZERO, 0.0)
	_marks(back)
	s.extras.niche = s._look.put(back, s, side)
	s._blocked[s.spot("marks")] = true
	for z: float in [-1.05, 1.05]:
		_crag(m, side + Vector3(0.55, 1.0, z), Vector3(0.36, 1.35, 0.42), false, 0.2)
	_crag(m, side + Vector3(0.6, 2.35, 0), Vector3(0.40, 0.42, 1.35), false, 0.2)
	# The burrow in the rocks where the penguin sleeps the day away.
	var hole := s.at(s.spot("penguin"))
	_crag(m, hole + Vector3(-0.95, 0.35, 0.0), Vector3(0.55, 0.62, 0.7), true)
	m.ball(hole + Vector3(-0.50, 0.22, 0.05), Vector3(0.16, 0.27, 0.27), Color("33242a"), 10, 7)
	s._keep_off([[1, 11]])
	if not Shore.bare:
		for i in 26:
			var t := Vector2i(m.rng.randi() % 16, 8 + m.rng.randi() % 5)
			if Shore.tile_height("sounding_caves", t) > 0.3 and not s._blocked.has(t):
				m.tuft(s.at(t) + Vector3(m.rng.randf_range(-0.4, 0.4), 0, m.rng.randf_range(-0.4, 0.4)), 6, 0.45, Color("9aa078"), Color("efe9cf"), 0.035, 0.6)
	_roof(s)


## One mark for every landing somebody made. Six of them, the last not quite finished.
static func _marks(m: MeshKit) -> void:
	m.glow = 0.55
	var pale := Color("f3dcb8")
	for i in 6:
		var p := Vector3(0.455, 1.55 - 0.62 * (i / 3), -0.5 + 0.5 * (i % 3))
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


## The roof lies on the walls. It goes aside when the camera looks down through it, and stays when you look in from the sea.
static func _roof(s: Shore) -> void:
	var m := MeshKit.new(77)
	var slabs := [[-5.0, 4.5, -5.4, 2.5, 1.15, 2.1], [-1.8, 4.9, -5.6, 2.4, 1.1, 2.0], [1.6, 4.9, -5.5, 2.4, 1.15, 2.1], [4.9, 4.5, -5.4, 2.5, 1.15, 2.1],
		[-5.2, 4.3, -2.2, 2.4, 1.1, 1.9], [-2.0, 4.85, -2.3, 2.4, 1.05, 1.9], [1.5, 4.95, -2.2, 2.4, 1.05, 1.9], [4.9, 4.4, -2.2, 2.5, 1.1, 1.9],
		[-3.4, 4.35, 0.2, 2.6, 0.95, 1.0], [0.2, 4.75, 0.15, 2.3, 1.0, 1.0], [3.6, 4.5, 0.2, 2.6, 0.95, 1.0]]
	for p: Array in slabs:
		var q := Vector3(p[0], p[1], p[2])
		_crag(m, q, Vector3(p[3], p[4], p[5]))
		s._stands(m, q)
	for p: Array in [[-3.6, -4.8, 0.7], [0.4, -6.2, 1.0], [3.4, -5.8, 0.6], [-4.8, -2.6, 0.5], [2.6, -3.0, 0.45], [-1.0, -4.0, 0.55]]:  # Points hanging down.
		m.tube([Vector3(p[0], 4.2, p[1]), Vector3(p[0], 3.95 - p[2] * 0.4, p[1]), Vector3(p[0], 3.9 - p[2], p[1])], [0.22, 0.13, 0.02], Color("8a5a48"), 8, 6)
		s._stands(m, Vector3(p[0], 0, p[1]))
	var roof := s._look.put(m, s)
	roof.material_override = s._look.tall
	s.extras.roof = roof
	s.extras.stay = 0.0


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
	paint.set_shader_parameter("brush", s._look.brush)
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
	var m := MeshKit.new(80)
	var c := Color("c98a5c") if pushed else Color("5c3f42")
	for i in 6:
		var x := -5.2 + i * 2.1
		m.ball(Vector3(x, 1.7 + 0.2 * sin(i * 2.0), -7.15), Vector3(1.35, 1.9, 0.55), func(_u: float, _v: float, p: Vector3) -> Color:
			return c.lerp(c.lightened(0.22) if pushed else Color("456a78"), 0.5 + 0.5 * sin(p.y * 5.0 + sin(p.x) * 1.4)), 14, 11, 0.06)
	s.extras.wall = s._look.put(m, s)
	var b := MeshKit.new(81)
	b.ball(Vector3.ZERO, Vector3(1.95, 1.62, 0.92), func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("c58a62").lerp(Color("e0b184"), 0.5 + 0.5 * sin(p.y * 6.0 + p.x * 1.5)), 22, 15, 0.05)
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
	var dot := SphereMesh.new()
	dot.radius = 0.036
	dot.height = 0.11
	dot.radial_segments = 6
	dot.rings = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = dot
	many.instance_count = 130
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 130:
		var p := Vector3(rng.randf_range(-6.0, 6.0), 0, rng.randf_range(-7.0, -0.8))
		p.y = 3.72 - 0.05 * absf(p.x) + 0.15 * sin(p.x * 2.0)
		if i % 3 == 0:  # Some on the wall at the back.
			p = Vector3(p.x, rng.randf_range(1.6, 3.3), -6.55)
		many.set_instance_transform(i, Transform3D(Basis(), p))
		many.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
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


static func _slab(s: Shore, open: bool) -> void:
	if not s.extras.has("slab"):
		var m := MeshKit.new(76)
		m.box(Vector3(0, 1.0, 0), Vector3(0.24, 2.05, 1.75), Color("a8694a"), Vector3(0, 0, 0.10), 0.05)
		s.extras.slab = s._look.put(m, s)
	if open:
		s._blocked[s.spot("marks") + Vector2i(0, 2)] = true
	s.extras.slab.position = s.at(s.spot("marks")) + (Vector3(0.22, -0.05, 1.62) if open else Vector3(0.22, 0, 0))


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
			s._add_animal("honeyeater", BirdModels.honeyeaters(s._look))
			# On the banksia by the way up. More of them come once the garden is left to itself.
			s.animals.honeyeater.position = s.at(Vector2i(4, 4)) + Vector3(0.55, 2.02, 0.12)
			s.animals.honeyeater.rotation.y = PI
			s.animals.honeyeater.scale = Vector3.ONE * 1.5
			if how == "wild":
				for i in 2:
					var more := BirdModels.honeyeaters(s._look)
					s.animals.honeyeater.add_child(more)
					more.scale = Vector3.ONE / 1.0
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
			var ines := FolkModels.ines(s._look)
			s.add_child(ines)
			ines.position = s.at(s.spot("ines"))
			ines.rotation.y = PI + 0.45
			s.people.ines = ines
			if not s.extras.has("lantern"):
				s.extras.lantern = s._look.put_mesh(ObjectModels.get_mesh("lantern"), s, Vector3(3.85, 0.6, 1.75))
				s.extras.lantern.scale = Vector3.ONE * 0.6
			s._add_animal("penguin", BirdModels.penguin(s._look))
			s.animals.penguin.rotation.y = 0.9
			s.animals.penguin.scale = Vector3.ONE * 1.35


## `seaward` is how far the camera is to the sea side of the player, in metres.
static func hold_roof(s: Shore, eye: Vector3, person: Vector3, dt: float) -> void:
	if not s.extras.has("roof"):
		return
	var from := s.to_local(eye)
	var under := from.z > 1.5 and s.to_local(person).z < 1.0
	s.extras.stay = move_toward(s.extras.stay, float(under), dt * 1.6)
	s.extras.roof.set_instance_shader_parameter("stay", s.extras.stay)
	if s.extras.has("worms"):
		s.extras.worms.visible = s.extras.stay > 0.9


static func animate(s: Shore, time: float, _dt: float, watcher: Vector3) -> void:
	if s.animals.has("honeyeater"):
		var day: bool = s._look.night < 0.5
		var i := 0
		for bird: Node3D in s.animals.honeyeater.find_children("bird_*", "Node3D", true, false):
			var call := maxf(0.0, sin(time * 0.8 + float(i / 2))) * maxf(0.0, sin(time * 9.0 + i * PI)) if day else 0.0
			BirdModels.idle(bird, time * 1.7 + i * 2.1, day, 0.185)
			bird.get_node("head").rotation.x = -0.5 * call if day else 0.6
			bird.get_node("wing_l").rotation.z = -0.5 * call
			bird.get_node("wing_r").rotation.z = 0.5 * call
			bird.position.y = 0.05 * call
			i += 1
	if s.place == "sounding_caves" and s.animals.has("penguin"):
		var bird: Node3D = s.animals.penguin
		var up: bool = s._look.night > 0.3
		BirdModels.idle(bird, time, up)
		BirdModels.complain(bird, time, smoothstep(0.86, 1.0, sin(time * 0.55)) if up else 0.0)
		if not up:
			bird.get_node("head").rotation.x = 0.55
	if s.place == "sounding_caves" and s.people.has("ines"):
		var ines: PersonModel = s.people.ines
		var way := watcher - ines.position
		var near := Vector2(way.x, way.z).length() < 2.6
		ines.action = "draw"
		if near and sin(time * 0.6) > -0.2:  # Up from the notebook, and down to it again.
			ines.look_at_point(s.to_global(watcher) + Vector3(0, 1.1, 0), 0.5)
		ines.rotation.y = lerp_angle(ines.rotation.y, atan2(way.x, way.z) if near else PI + 0.45, 0.06)
