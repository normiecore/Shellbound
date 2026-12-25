extends RefCounted
## The Sounding Caves: a layered brow over two dark mouths, with green light inside. Round it, more of the same rock
## breaks out of the slope, and the sea has left wet boulders and driftwood at its foot.

const SEATS := {"sounding_caves": [["ledge", Vector3(0.6, 2.07, -6.45), 0.0], ["ledge", Vector3(5.4, 1.77, -6.4), -0.5], ["ledge", Vector3(-3.9, 1.67, -6.35), 0.4],
		["ledge", Vector3(-7.3, 2.90, 0.45), 0.3], ["ledge", Vector3(7.35, 2.25, 1.5), -0.4], ["pool", Vector3(0.2, 0.28, -3.9), 0.0],
		["hollow", Vector3(4.53, 2.74, -4.84), -0.8], ["hollow", Vector3(4.81, 2.665, -4.55), -0.8], ["hollow", Vector3(5.08, 2.73, -4.26), -0.8]]}  ## For animals: see grass_shoulder.gd. The first three are the flat tops of stumps inside.
		## The hollows are under the stone over the side cave, because the roof isn't drawn while somebody is inside.


static func dress(shore: Shore, nature: Nature) -> void:
	# The headland goes on to both sides, lower and lower.
	for p: Array in [[-10.9, -5.6, 2.6, 3.4, 3.9, 0.15], [-10.4, -0.6, 1.8, 1.9, 2.2, -0.3], [-13.8, -2.6, 1.7, 2.2, 2.0, 0.5], [-12.4, 1.6, 1.2, 0.9, 0.9, 0.2],
			[10.9, -5.4, 2.6, 3.4, 4.1, -0.1], [10.3, -0.4, 1.7, 2.0, 2.4, 0.3], [13.9, -3.4, 1.8, 2.3, 2.1, -0.4], [12.2, 2.0, 1.3, 0.9, 1.0, 0.1]]:
		var at := Vector3(p[0], maxf(0.0, shore.floor_at(p[0], p[1])), p[1])
		CaveModels.outcrop(nature.tall, at, Vector2(p[2], p[3]), p[4], p[5])
		nature.stands(at)
	# Broken ends of the walls, either side of the mouths.
	for p: Array in [[-7.3, 2.35, 0.45, 0.62, 0.42, 0.75], [7.2, 2.35, 0.45, 0.62, 0.42, 0.85], [7.35, 1.85, 1.5, 0.55, 0.42, 0.6]]:
		var at := Vector3(p[0], p[1], p[2])
		CaveModels.outcrop(nature.tall, at, Vector2(p[3], p[4]), p[5], 0.1)
		nature.stands(at)
	# None at [0, 12]: once the great stone has been pushed, that is the only way onto an iceberg.
	for p: Array in [[14, 11, "rock_mid_a", 0.75, 0.3], [6, 12, "rock_small_a", 1.25, 2.0], [10, 14, "rock_mid_c", 0.62, 0.9], [14, 9, "rock_mid_b", 0.72, 2.6]]:
		nature.put(p[2], shore.at(Vector2i(p[0], p[1])) - Vector3(0, 0.06, 0), p[4], p[3], Nature.STANDS, Color(0.84, 0.78, 0.80))
	# At the edge of the sea: one big stone with others leaning on it.
	# None left of the sand: an iceberg can run aground there.
	nature.put("rock_mid_a", Vector3(-7.6, -0.2, 5.5), 1.9, 0.7, Nature.STANDS, Color(0.80, 0.75, 0.80))
	nature.put("rock_mid_c", Vector3(8.8, -0.2, 4.4), 0.4, 1.0, Nature.STANDS, Color(0.82, 0.76, 0.80))
	nature.put("boulder_c", Vector3(9.9, -0.35, 6.2), 2.2, 0.7, Nature.STANDS, Color(0.76, 0.72, 0.78))
	# Out beyond them, what is left of a longer headland.
	nature.put("stack_a", Vector3(14.5, -0.6, 4.5), 0.6, 1.0, Nature.STANDS, Color(0.84, 0.76, 0.76))
	nature.put("driftwood_a", Vector3(-7.4, 0.12, 4.1), 1.2, 0.8)
	nature.tall.keep_shape = true
	nature.small.keep_shape = true
	# Pebbles kept in a ring round each stone that rings.
	for id: String in Headland.STONES:
		var here := shore.at(shore.spot(id))
		var size: float = Headland.STONES[id][1]
		for i in 13:
			var a := i * TAU / 13.0
			var r := 0.36 * size + 0.05 + 0.02 * sin(i * 3.0)
			nature.small.ball(here + Vector3(cos(a) * r, 0.03, sin(a) * r * 0.88), Vector3(0.062, 0.045, 0.055) * (0.85 + 0.25 * sin(i * 2.3)), nature.small.vary(Color("ddd3c0") if i % 3 else Color("8f9ba4"), 0.04), 6, 3)
	if Shore.bare:
		return
	nature.scatter(["shell_fan", "shell_spiral", "shell_cone", "seaweed_b", "shell_fan"], 16, Rect2(-7, 4, 14, 3),
			func(p: Vector3) -> bool: return absf(p.z - 5.4 - 0.5 * sin(p.x * 0.9)) < 0.35 and _aside(p), Vector2(0.7, 1.1))
	# Dry grass where the wind leaves a little soil: against walls and stones, never out in the open.
	for g: Array in [[-7.6, 1.6], [-6.7, 1.9], [6.6, 1.7], [7.5, 1.5], [7.1, 2.3], [-9.0, 1.4], [-11.6, 0.6], [-12.6, 2.6], [-14.9, -0.2], [-9.4, 2.4], [9.1, 1.6], [11.2, 1.2], [13.2, 0.6], [15.2, -1.6], [8.8, 2.6], [-13.0, -4.4], [12.6, -5.2]]:
		for i in 4:
			var at := Vector3(g[0] + nature.rng.randf_range(-0.5, 0.5), 0, g[1] + nature.rng.randf_range(-0.4, 0.4))
			at.y = shore.floor_at(at.x, at.z)
			if at.y < 0.0:
				continue
			for k in 7:
				var way := Vector3(nature.rng.randf_range(-0.5, 0.2), 1.0, nature.rng.randf_range(-0.6, 0.2)) * nature.rng.randf_range(0.4, 0.75)
				CaveModels.grass(nature.small, at + Vector3(nature.rng.randf_range(-0.12, 0.12), 0, nature.rng.randf_range(-0.12, 0.12)), way, 0.25)


## Off the middle of its tile, where feet go.
static func _aside(p: Vector3) -> bool:
	return maxf(absf(fposmod(p.x, 1.0) - 0.5), absf(fposmod(p.z, 1.0) - 0.5)) > 0.28
