extends RefCounted
## The dunes behind Long Sand: a wide hollow between two lines of sand, out of the wind. Here is only what is there from
## the first day to the last. What grows, step by step, is in world/dunes.gd.

const Kit := preload("res://look/models/dune_models.gd")
## For animals: see grass_shoulder.gd. The place is quiet until something grows, so these are for later.
## A fourth number is the step from which it is there.
const SEATS := {"dunes": [["log", Vector3(-3.4, 1.32, -11.35), 0.3], ["rock", Vector3(5.5, 1.62, -11.45), -0.5],
	["flowers", Vector3(-6.5, 1.95, -16.5), 0.4, 2], ["flowers", Vector3(3.5, 2.30, -18.5), -0.3, 2], ["flowers", Vector3(6.5, 1.95, -10.5), -0.5, 3], ["reeds", Vector3(0.05, 1.25, -14.9), 0.6, 3]]}


static func dress(shore: Shore, n: Nature) -> void:
	var a := Vector2(-4.45, -11.75)
	var b := Vector2(-2.55, -11.35)
	_log(shore, n, a, b)
	n.stands(Vector3(-3.5, 0, -11.5))
	await Cover.breath()
	# The fence along the back, and what is left of the one across the way in.
	Kit.fence(n.tall, [Vector2(-7.4, -19.0), Vector2(-5.2, -20.1), Vector2(-3.0, -20.5), Vector2(-1.2, -20.3)], shore.floor_at, 0.80)
	n.stands(Vector3(-4.0, 0, -20.2))
	for end: Array in [[Vector2(-5.6, -8.35), Vector2(-3.0, -8.55)], [Vector2(2.1, -8.5), Vector2(5.6, -8.3)]]:
		Kit.fence(n.tall, end, shore.floor_at)
		n.stands(Vector3((end[0].x + end[1].x) * 0.5, 0, -8.45))
	for x: float in [-3.15, 1.95]:  # On either side of the gap.
		Kit.gatepost(n.tall, Vector3(x, shore.floor_at(x, -8.5), -8.5), signf(x) * 0.09)
		n.stands(Vector3(x, 0, -8.5))
	if shore.get_parent() is Shore and (shore.get_parent() as Shore).behind == shore:  # Nobody can go in yet, and it says so.
		Kit.fence(n.tall, [Vector2(-3.0, -8.55), Vector2(-0.4, -8.65), Vector2(2.1, -8.5)], shore.floor_at)
		n.stands(Vector3(-0.5, 0, -8.55))
	for r: Array in [["rock_mid_a", 5.5, -11.5, 0.95], ["rock_small_b", 6.3, -11.1, 1.2], ["rock_small_a", 4.75, -11.15, 1.0]]:
		n.put(r[0], Vector3(r[1], 0, r[2]), r[1], r[3], Nature.STANDS)
	# A ring of low stones round the clay pan.
	for i in 13:
		var t := i * TAU / 13.0 + 0.15 * sin(i * 2.0)
		var p := Dunes.PAN + Vector3(cos(t) * 1.22, 0, sin(t) * 0.78)
		p.y = shore.floor_at(p.x, p.z) - 0.02
		n.put(["rock_small_a", "rock_small_b", "rock_small_c"][i % 3], p, i * 1.7, 0.42 + 0.20 * absf(sin(i * 1.9)), Nature.SMALL)
	for id: String in Dunes.PLOTS:
		Kit.bed(n.small, shore.at(shore.spot(id)))
	if not Shore.bare:
		n.put("driftwood_b", Vector3(2.5, 0, -10.6), 0.6, 0.7, Nature.SMALL)
		n.put("shell_fan", Vector3(-1.7, 0, -9.7), 1.0, 0.9, Nature.SMALL)


static func _log(shore: Shore, n: Nature, a: Vector2, b: Vector2) -> void:
	var y := shore.floor_at((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)
	BeachModels.great_log(n.tall, Vector3(a.x, y + 0.26, a.y), Vector3(b.x, y + 0.18, b.y), 0.30)
	for k: float in [0.15, 0.5, 0.85]:
		var p := a.lerp(b, k)
		shore.shade(Transform3D(Basis.IDENTITY, Vector3(p.x, y, p.y)), Vector2(0.75, 0.45), 0.7)
