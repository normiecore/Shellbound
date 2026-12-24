extends RefCounted
## Marram, a quokka and somebody's mother: a little larger than most, going pale round the mouth, with a blue scarf tied on
## firmly. She counts everybody, and looks up to do it.

const Quokka := preload("res://look/models/animals/quokka.gd")
const FROM := ["quokka"]
const KINDS := [{"id": "marram", "name": "Marram", "back": "74675c", "belly": "d6c9b6", "face": "95867a", "ear": "594c43"}]
const ABOUT := {"size": 0.62, "coat": "fur", "speed": 1.2, "stride": 0.62, "gait": "hop", "hidden": ["leaf"],
	"face": {"yaw": 0.42, "smile": 0.05}, "acts": ["count"]}
const SCARF := Color("3f6f96")


static func build(a: Animal, kind: int) -> void:
	Quokka.shape(a, KINDS[kind])
	a.on("body")
	var m := a.kit
	var ring := []
	for i in 17:
		var t := TAU * i / 16.0
		ring.append(Vector3(0.106 * sin(t), 0.296 - 0.026 * cos(t), 0.112 + 0.104 * cos(t)))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.0185), SCARF, 6, 32)
	# The knot, a little to one side, and its two ends.
	m.ball(Vector3(0.030, 0.262, 0.226), Vector3(0.023, 0.019, 0.017), SCARF.lightened(0.10), 7, 5)
	for end: Array in [[Vector3(0.052, 0.205, 0.236), 0.0], [Vector3(0.004, 0.198, 0.240), 0.06]]:
		m.tube([Vector3(0.030, 0.258, 0.230), Vector3(0.030, 0.258, 0.230).lerp(end[0], 0.5) + Vector3(0, 0, 0.006), end[0]], [0.010, 0.016, 0.021], SCARF.darkened(end[1]), 6, 4)


static func act(a: Animal, what: String, t: float) -> void:
	if what != "count":
		Quokka.act(a, what, t)
		return
	# One, two. She points with her chin at each of them, and begins again to be sure.
	a.breathe()
	var beat := fposmod(t / 1.1, 4.0)
	var side: float = [-0.55, 0.05, 0.55, 0.05][int(beat)]
	var nod := sin(clampf(fposmod(beat, 1.0) * 2.2, 0.0, 1.0) * PI)
	a.tilt("body", Vector3(-0.30, 0, 0))
	a.tilt("head", Vector3(0.18 + 0.16 * nod, side, 0))
