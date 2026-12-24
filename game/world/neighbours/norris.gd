extends RefCounted
## Norris, the little penguin at the Sounding Caves, and what his day is like. He is the penguin who has always been there, in
## the crack in the rock. He commutes: down to the water at dawn, where it turns out that he has forgotten something, about the
## caves by day, back out of the sea at dusk, and over to Ines at night to tell her about it. Whatever the hour, he is never
## away for long, so that nobody has to play at a certain time to meet him. With a burrow box he spends his nights at home.
## At dusk in Washing Cove he sees Wren to the door. He calls that commuting too.

const BURROW := Vector2i(2, 11)
const POST := Vector2i(4, 13)  ## Where he waits, beside the water.
const BY_INES := Vector2i(11, 10)
const YAW := {BURROW: 0.9, POST: 0.25, BY_INES: 2.36}
const OUT := [Vector3(-3.5, 0, 7.6), Vector3(-3.3, 0, 10.5), Vector3(-2.4, 0, 14.5), Vector3(-2.0, -0.5, 16.0)]  ## Straight out, clear of the ice at the left.
const SEA := Vector2i(4, 99)  ## Not a tile, only a stop in his day.
const AWAY := 22.0  ## Seconds that he is out.
## Where he goes at each time of day, and for how many seconds.
const ROUND := {
	"dawn": [[POST, 9.0], [SEA, AWAY], [POST, 14.0], [BURROW, 12.0]],
	"day": [[POST, 34.0], [BY_INES, 40.0], [BURROW, 45.0]],
	"dusk": [[SEA, 4.0], [POST, 7.0], [BURROW, 40.0], [POST, 16.0]],
	"night": [[BURROW, 18.0], [BY_INES, 50.0], [POST, 20.0]],
}
## What he does there. An act that his drawing doesn't have is only standing about.
const ACTS := {
	POST: [["", 4.0], ["check", 3.4], ["", 5.0], ["sigh", 2.6], ["", 3.0], ["complain", 3.4]],
	BY_INES: [["complain", 5.0], ["", 5.0], ["complain", 3.4], ["", 4.0], ["sigh", 2.6]],
	BURROW: [["", 7.0], ["complain", 3.4], ["", 6.0], ["habit", 4.6]],
}
const WREN := Vector2i(10, 12)
const BESIDE_WREN := Vector2i(9, 11)


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if not Named.all().has("norris"):
		return {}
	var at_home := sim.creature_step("penguin") == "settled" and light in ["dusk", "night"]
	if place == "sounding_caves" and not at_home:
		return {"norris": {"at": BURROW, "yaw": YAW[BURROW], "as": "penguin", "live": _go_about.bind(light)}}
	if walks_wren(sim, place, light):
		return {"norris": {"at": BESIDE_WREN, "yaw": 0.6, "acts": ACTS[POST]}}
	return {}


## Whether he is in Washing Cove, being on his way anyway.
static func walks_wren(sim: Sim, place: String, light: String) -> bool:
	return place == "washing_cove" and light == "dusk" and Named.is_met(sim, "norris") and "boat_child" in Folk.guests_at(sim, place)


static func _go_about(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, light: String) -> void:
	var m := one.minds
	var stops: Array = ROUND[light]
	if m.get("light", "") != light:
		var fresh := not m.has("light")
		m.light = light
		m.stop = 0
		m.left = 0.0
		if fresh and light == "dusk":  # Seen coming home.
			one.node.visible = false
			m.out = true
			m.left = 4.0
		elif fresh:
			_arrive(spots, one, stops[0], true)
			return
		else:
			_set_off(spots, one, stops[0])
			return
	if one.is_busy():
		return
	var near := person.distance_to(one.node.position) < NeighbourSpots.SEES and one.node.visible
	if near and one.manner == "news":  # He doesn't walk off with something to say.
		return
	m.left = float(m.left) - dt * (0.4 if near else 1.0)
	if m.get("out", false) and one.manner == "news":
		m.left = minf(m.left, 5.0)
	if m.left <= 0.0:
		m.stop = (int(m.stop) + 1) % stops.size()
		_set_off(spots, one, stops[m.stop])


static func _set_off(spots: NeighbourSpots, one: NeighbourSpots.One, stop: Array) -> void:
	one.act = ""
	one.acts = []
	one.came = false
	if stop[0] == SEA:
		if one.tile != POST:
			if spots.go(one.id, POST, _swim_out.bind(spots, one, stop)):
				return
		_swim_out(spots, one, stop)
	elif one.minds.get("out", false):
		one.minds.out = false
		one.node.visible = true
		one.node.position = OUT[-1]
		var back := OUT.duplicate()
		back.reverse()
		spots.along(one.id, back.slice(1), "swim", POST, func() -> void: spots.along(one.id, [spots._middle.call(POST)], "go", POST, _arrive.bind(spots, one, stop)), 2.2)
	elif not spots.go(one.id, stop[0], _arrive.bind(spots, one, stop)):
		one.minds.left = 8.0


static func _swim_out(spots: NeighbourSpots, one: NeighbourSpots.One, stop: Array) -> void:
	spots.along(one.id, [OUT[0]], "go", POST, func() -> void:
		spots.along(one.id, OUT.slice(1), "swim", POST, func() -> void:
			one.node.visible = false
			one.minds.out = true
			one.minds.left = stop[1], 2.2))


static func _arrive(spots: NeighbourSpots, one: NeighbourSpots.One, stop: Array, at_once := false) -> void:
	if at_once and stop[0] != BURROW:
		var minds := one.minds
		var live := one.live
		spots.put(one.id, stop[0], YAW[stop[0]], null if one.mine else one.node)
		one.minds = minds
		one.live = live
	one.minds.left = stop[1]
	one.yaw = YAW[stop[0]]
	one.left = stop[0]
	var acts: Array = ACTS[stop[0]]
	if one.minds.light == "day" and stop[0] == BURROW:
		one.act = "sleep"
	else:
		one.acts = acts
