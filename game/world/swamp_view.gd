class_name SwampView
extends RefCounted
## The pool in the circle of the dunes once the creek runs, and the swamp it becomes. The rules are in core/swamp.gd. It is
## laid out with the rest of the landing, before anybody sees it, and what stands there without it is left out by world/dunes.gd.

const HALF := Vector2(2.75, 1.45)  ## Metres each way from the middle of the clay pan.
const FLOOR := 0.13  ## How high the water stands over the ground there.
const TILES := [[7, 8], [8, 8], [9, 8], [10, 8], [6, 9], [7, 9], [8, 9], [9, 9], [10, 9], [11, 9], [7, 10], [8, 10], [9, 10], [10, 10]]  ## Under water, in the dunes' own rows.
const REEDS := [0.1, 0.5, 2.5, 2.8, 3.1, 3.6, 4.2, 5.6, 5.9]  ## Which way from the middle they stand, on the edge.
const PADS := [[-0.9, 0.35, 0.30], [-0.4, 0.75, 0.22], [0.8, 0.45, 0.32], [1.4, 0.0, 0.24], [0.2, -0.55, 0.26], [-1.4, -0.2, 0.22]]
const LILIES := [[-0.75, 0.42], [0.95, 0.40], [0.25, -0.50]]
const DEEP := Color("1d5a55")  ## Darker and greener than the small pool, over mud.
const EDGE := Color("7fae7e")
const PINK := Color("f29ac4")
const REED := 0.62
const TIP := 1.36  ## How high a reed is that somebody sits on, before it is made smaller.
const FINE := 0.014


static func _middle(s: Shore) -> Vector3:
	return Vector3(Dunes.PAN.x, s.floor_at(Dunes.PAN.x, Dunes.PAN.z), Dunes.PAN.z)


static func look(s: Shore) -> int:
	return s.extras.get("swamp", 0)


## Lays out what belongs to `to`, a look of core/swamp.gd, and shuts or opens the ground under it.
static func show(s: Shore, to: int) -> void:
	if look(s) == to:
		return
	s.extras.swamp = to
	if is_instance_valid(s.extras.get("swamp_node")):
		s.extras.swamp_node.queue_free()
	s.extras.erase("swamp_node")
	var pan := Dunes.SOLID.filter(func(t: Array) -> bool: return t[2] == "pan").map(func(t: Array) -> Vector2i: return Vector2i(t[0], t[1]))
	for t: Array in TILES:
		var tile := Vector2i(t[0], t[1]) + s._origin
		var is_pan := Vector2i(t[0], t[1]) in pan
		if to == 2 or is_pan:
			s._blocked[tile] = true
			s.kinds[tile] = "swamp" if to == 2 else "pan"
		else:
			s._blocked.erase(tile)
			s.kinds.erase(tile)
	if s.get_parent() is Shore:
		(s.get_parent() as Shore)._find_cut_off()
	if to > 0:
		s.extras.swamp_node = _draw(s, to)


static func _draw(s: Shore, to: int) -> MeshInstance3D:
	var n := Nature.new(s, 41)
	n.feet = false
	n.close = FINE
	var mid := _middle(s)
	n.stands(mid)
	if to == 1:  # The small pool, with something afloat and reeds where the creek comes in.
		for p: Array in [[-0.45, 0.22, 0.20], [0.35, -0.18, 0.24], [0.62, 0.20, 0.17]]:
			PoolModels.pad(n.tall, mid + Vector3(p[0], 0.085, p[1]), p[2])
		PoolModels.lily(n.tall, mid + Vector3(0.38, 0.11, -0.16), 0.16, PINK)
		for p: Array in [[-1.15, -0.62], [-0.55, -0.85]]:
			n.put("reeds", mid + Vector3(p[0], 0, p[1]), p[0] * 5.0, REED, Nature.SINKS, Color.WHITE, FINE)
	else:
		_bed(n.tall, mid)
		DuneModels.water(n.tall, mid + Vector3(0, FLOOR - 0.075, 0), HALF, 0.98, DEEP, EDGE, 0.12)
		for a: float in REEDS:
			n.put("reeds", mid + _edge(a), a, REED + 0.12 * sin(a * 7.0), Nature.SINKS, Color.WHITE, FINE)
		for p: Array in PADS:
			PoolModels.pad(n.tall, mid + Vector3(p[0], FLOOR + 0.01, p[1]), p[2])
		for p: Array in LILIES:
			PoolModels.lily(n.tall, mid + Vector3(p[0], FLOOR + 0.04, p[1]), 0.19, PINK)
	return Dunes.stand_still(s, n)


static func _edge(a: float) -> Vector3:
	return Vector3(cos(a) * HALF.x * 0.98, 0.02, sin(a) * HALF.y * 0.98)


## Dark mud round the water.
static func _bed(m: MeshKit, mid: Vector3) -> void:
	m.surf(32, 4, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var r := (1.0 + 0.08 * sin(a * 2.0 + 0.6) + 0.05 * sin(a * 5.0)) * lerpf(1.24, 0.9, v)
		return mid + Vector3(cos(a) * r * HALF.x, [-0.02, 0.07, 0.125, 0.11, 0.04][roundi(v * 4.0)], sin(a) * r * HALF.y),
		func(_u: float, v: float, _q: Vector3) -> Color: return Color("6f8a3e").lerp(Color("5f5436"), smoothstep(0.1, 0.55, v)), true)


# --- For the animals ----------------------------------------------------------------------------------------------------


## Where a dragonfly can sit, and a frog, as world/haunts.gd wants it.
static func seats(s: Shore) -> Array:
	if look(s) != 2:
		return []
	var out := []
	for a: float in [0.5, 3.6, 5.6]:
		out.append(Haunts.seat("reeds", _middle(s) + _edge(a) + Vector3(0, TIP * (REED + 0.12 * sin(a * 7.0)), 0), a))
	for i: int in [0, 2, 5]:
		out.append(Haunts.seat("pad", _middle(s) + Vector3(PADS[i][0], FLOOR + 0.025, PADS[i][1]), i * 1.3))
	return out


## The tiles under water and how high it stands: [{tile: how far in}, height]. Nothing without a swamp.
static func water(s: Shore) -> Array:
	var wet := {}
	if look(s) == 2:
		for t: Array in TILES:
			wet[Vector2i(t[0], t[1]) + s._origin] = 1
	return [wet, _middle(s).y + FLOOR]
