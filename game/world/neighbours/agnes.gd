extends RefCounted
## Agnes, the old turtle. On some nights (core/turtle_nights.gd), from dusk on, she comes up on Long Sand, at the seaward end, lies there for
## as long as it is dark and thinks. She is slow, and never surprised. By morning only her tracks are left.
## She goes by the clock too, as her stories do, or somebody who has set the light to day by hand would never find her.

const ACTS := [["", 11.0], ["raise", 5.0], ["", 9.0], ["nest", 9.0], ["", 7.0], ["nod", 3.0], ["", 8.0], ["sleep", 16.0]]


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if place != "long_sand" or light not in ["dusk", "night"] and not (sim.by_dusk or sim.by_night) or not TurtleNights.is_here(sim, float(sim.state.last_seen_utc)):
		return {}
	return {TurtleNights.WHO: {"at": Strand.NEST_TILE, "yaw": 2.5, "live": _come_up}}


## She is on her way up when somebody first looks, and stays where she stops.
static func _come_up(spots: NeighbourSpots, one: NeighbourSpots.One, _dt: float, _person: Vector3) -> void:
	if one.minds.has("up"):
		return
	one.minds.up = true
	var shore: Shore = spots.get_parent()
	var way := []
	for i in range(1, Strand.WAY_UP.size()):
		for k in 6:  # In short steps, because she never hops.
			var p: Vector2 = Strand.WAY_UP[i - 1].lerp(Strand.WAY_UP[i], (k + 1) / 6.0)
			way.append(Vector3(p.x, maxf(0.0, shore.floor_at(p.x, p.y)), p.y))
	var from := way.size() / 2
	one.node.position = way[from]

	spots.along(one.id, way.slice(from + 1), "haul", Strand.NEST_TILE, func() -> void: one.acts = ACTS, 0.8)
