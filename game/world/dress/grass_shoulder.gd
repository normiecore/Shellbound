extends RefCounted
## Grass Shoulder: a headland the sea wind never leaves alone. Everything leans the same way. A line of old posts climbs
## from the beach to a cairn on the highest corner, long straw grass closes in behind, and thrift sits in the cracks.

const CAIRN := Vector3(-7.0, 0, -6.1)
const PERCH := Vector3(-2.95, 0, -3.50)  ## Where the honeyeaters sit: see Headland.life.
const SEATS := {"grass_shoulder": [["bough", Vector3(-2.2, 3.66, -3.38), 0.6], ["post", Vector3(-8.3, 2.8, 1.4), 0.6], ["post", Vector3(-8.2, 3.2, -0.9), 0.6],
		["rock", Vector3(7.5, 2.1, 2.6), 0.4], ["rock", Vector3(-9.0, 0.8, 1.9), 0.9], ["flowers", Vector3(1.2, 1.2, 2.7), 0.0], ["flowers", Vector3(-5.2, 1.5, 1.9), 0.0], ["hollow", Vector3(2.35, 1.32, 0.35), -0.6]]}  ## For animals: what it is, where their feet go, and which way they face.


static func dress(shore: Shore, nature: Nature) -> void:
	ShoulderModels.learn()
	var rng := nature.rng
	ShoulderModels.cairn(nature.tall, Vector3(CAIRN.x, 2.65, CAIRN.z))
	nature.stands(CAIRN)
	shore.tells("cairn", Vector3(CAIRN.x, 2.65, CAIRN.z), 1.6)
	_posts(shore, nature)
	ShoulderModels.bare_branch(nature.tall, Vector3(PERCH.x, shore.floor_at(PERCH.x, PERCH.z), PERCH.z), 1.98)
	nature.stands(PERCH)
	for t: Array in [[-6.6, 0.5, 0, 1.0], [-1.4, -5.6, 1, 1.0], [-0.6, -6.6, 0, 0.85], [7.6, -1.6, 1, 0.95], [-13.5, -6.5, 1, 1.35]]:
		nature.put("wind_tree_%d" % t[2], Vector3(t[0], 0, t[1]), rng.randf_range(-0.25, 0.25), t[3], Nature.SINKS)
	for s: Array in [[-9.0, 1.9, 0, 1.4], [-10.3, 0.9, 1, 0.9], [-5.6, 2.5, 0, 0.9], [-6.2, 2.95, 1, 0.55], [5.5, 3.5, 2, 0.75], [7.5, 2.6, 0, 1.2], [-2.6, 3.5, 1, 0.6],
			[-14.6, -3.6, 2, 1.6], [-15.4, -2.5, 0, 0.8], [-9.4, -8.6, 0, 1.7]]:
		nature.put("lichen_stone_%d" % s[2], Vector3(s[0], 0, s[1]), rng.randf() * TAU, s[3])
	# Tall grass where nobody walks: thick against the steps and round the trees, thinner away over the land.
	nature.scatter(["long_grass_0", "long_grass_1", "long_grass_2"], 70, Rect2(-19, -14, 33, 17), func(p: Vector3) -> bool:
		if p.y < 0.12 or _on_shell(p) or shore.inside(p.x, p.z) and not shore.is_blocked(p):
			return false
		var clump := sin(p.x * 0.75 + 1.0) * cos(p.z * 0.85) + 0.5 * sin(p.x * 0.31 - p.z * 0.4)
		return clump > 0.15 or p.x > -11.0 and p.x < -8.2, Vector2(0.85, 1.35), Nature.SMALL, true)
	# Lying grass in drifts over the steps, and flowers beside them. The way up to the cairn and the way to the old
	# shell stay trodden.
	for i in 150:
		var p := Vector3(rng.randf_range(-7.8, 7.8), 0, rng.randf_range(-7.6, 4.4))
		var t := Shore.tile_under(p.x, p.z)
		var off := Vector2(p.x - floorf(p.x) - 0.5, p.z - floorf(p.z) - 0.5)
		if Shore.tile_height("grass_shoulder", t) < 0.2 or maxf(absf(off.x), absf(off.y)) < 0.26 or _on_shell(p) or _trodden(p) or sin(p.x * 1.1 + 0.6) * cos(p.z * 0.9 + 0.4) < -0.25:
			continue
		nature.put("turf_%d" % (i % 3), p, rng.randf_range(-0.3, 0.3), rng.randf_range(0.9, 1.4), Nature.SMALL)
	for f: Array in [[-5.2, 1.9, 1.0], [-3.4, 0.7, 0.9], [1.2, 2.7, 1.2], [6.3, 1.5, 1.0], [-4.6, -4.4, 0.9]]:
		for i in 6:
			var a: float = i * 2.4 + f[0]
			var p := Vector3(f[0] + cos(a) * 0.36 * sqrt(i), 0, f[1] + sin(a) * 0.36 * sqrt(i))
			nature.put(["thrift_0", "thrift_1", "thrift_0", "wind_daisies", "thrift_1", "wind_daisies"][i], p, rng.randf() * TAU, rng.randf_range(0.85, 1.25) * f[2], Nature.SMALL)


## The two ways people take: up to the cairn, and round to the old shell.
static func _trodden(p: Vector3) -> bool:
	for way: Array in [[Vector2(-1.5, 5.0), Vector2(-1.6, 1.0)], [Vector2(-1.6, 1.0), Vector2(-4.4, -2.0)], [Vector2(-4.4, -2.0), Vector2(-4.6, -5.6)], [Vector2(-1.5, 3.0), Vector2(3.5, 0.6)]]:
		if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), way[0], way[1]).distance_to(Vector2(p.x, p.z)) < 0.75:
			return true
	return false


static func _on_shell(p: Vector3) -> bool:
	return Vector2(p.x - Headland.SHELL_MIDDLE.x, p.z - Headland.SHELL_MIDDLE.z).length() < 4.9


## A fence that has lost its reason, from the beach up to the cairn.
static func _posts(shore: Shore, nature: Nature) -> void:
	var m := nature.kit
	var line := [Vector2(-9.0, 3.95), Vector2(-8.75, 1.5), Vector2(-8.5, -0.8), Vector2(-8.7, -3.0), Vector2(-8.4, -4.6)]
	var last := Vector3.ZERO
	for i in line.size():
		var at := Vector3(line[i].x, shore.floor_at(line[i].x, line[i].y), line[i].y)
		var top := ShoulderModels.post(m, at, [1.3, 2.5, 3.0, 3.4, 3.8][i], ShoulderModels.WIND * (0.18 + 0.10 * sin(i * 2.0)))
		shore.tells("rope_post", at, [1.3, 2.5, 3.0, 3.4, 3.8][i])
		if last != Vector3.ZERO and i != 3:
			ShoulderModels.rope(m, last - Vector3(0, 0.15, 0), top - Vector3(0, 0.15, 0), 0.35)
		last = top
