extends RefCounted
## Marram, Nettle and small Burr, the quokkas who used to live in the dunes and come back once there is shelter there. By day
## Marram stands where she can see everybody and counts them, and Nettle finds something to fall off. Towards night they come
## in under the big banksia. Burr has no words, so he is only drawn: he keeps near his mother. Their words: data/neighbours.json.

const PLACE := "dunes"
## Each has a place for every time of day, in the dunes' own rows: [tile, yaw, acts].
const DAYS := {
	"marram": {
		"dawn": [Vector2i(7, 6), 0.3, [["count", 9.0], ["habit", 7.0], ["", 6.0]]],
		"day": [Vector2i(7, 8), 0.2, [["count", 9.0], ["", 7.0], ["habit", 8.0], ["", 5.0]]],
		"dusk": [Vector2i(7, 6), 0.1, [["count", 13.0], ["", 6.0]]],
		"night": [Vector2i(9, 6), -0.3, [["sleep", 30.0], ["count", 4.4]]],
	},
	"nettle": {
		"dawn": [Vector2i(9, 7), -0.5, [["habit", 9.0], ["", 5.0]]],
		"day": [Vector2i(10, 12), -0.4, [["", 5.0], ["tumble", 5.2], ["", 7.0], ["habit", 6.0], ["tumble", 5.2]]],
		"dusk": [Vector2i(5, 8), 0.6, [["tumble", 5.2], ["", 8.0], ["habit", 6.0]]],
		"night": [Vector2i(7, 5), 0.4, [["sleep", 40.0]]],
	},
}
const SMALL := 0.62  ## Burr, beside a grown quokka.
const BESIDE := Vector3(0.62, 0, 0.18)  ## Where he likes to be, from his mother.
const FOLLOWS := 0.75  ## Metres she can go before he comes too.
const PACE := 0.9


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if place != PLACE or not are_back(sim):
		return {}
	var out := {}
	for id: String in DAYS:
		if Named.all().has(id):
			var now: Array = DAYS[id][light]
			out[id] = {"at": now[0] + Shore.ORIGIN[PLACE], "yaw": now[1], "acts": now[2]}
	if out.has("marram"):
		out.marram.live = _with_burr.bind(light == "night", out.marram.acts, out.marram.yaw)
	var beside := with_little_one(sim)
	if out.has(beside):
		out[beside].live = _with_both.bind(out[beside].get("live", Callable()), light == "night")
	return out


static func are_back(sim: Sim) -> bool:
	return Named.did(sim, "marram", "way") > 0 or Named.is_met(sim, "marram")


## Who the little one from home has come down to see, as what they are about to tell says it has, or "".
static func with_little_one(sim: Sim) -> String:
	var now := float(sim.state.last_seen_utc)
	if Named.ready(sim, "marram", now).get("id", "") == "room":
		return "marram"
	return "nettle" if Named.ready(sim, "nettle", now).get("id", "") in ["joke", "hand"] else ""


static func _with_both(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, usual: Callable, night: bool) -> void:
	if usual.is_valid():
		usual.call(spots, one, dt, person)
	var pocket: Animal = one.minds.get("pocket")
	if not is_instance_valid(pocket):
		pocket = Regulars.make(spots._look, "quokka", 0)
		pocket.scale *= 0.80
		pocket.young = 0.5
		pocket.name = "pocket"
		spots.add_child(pocket)
		pocket.position = _on_ground(spots, one.node.position + Basis(Vector3.UP, one.node.rotation.y) * Vector3(-0.70, 0, 0.25))
		pocket.rotation.y = one.node.rotation.y + 1.1
		one.minds.pocket = pocket
		one.node.tree_exiting.connect(pocket.queue_free)
	Regulars.live(pocket, dt, person, not night)


## He hops after her when she has gone on, and otherwise eats, looks about, or licks whoever is near.
static func _with_burr(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, night: bool, acts: Array, yaw: float) -> void:
	one.acts = acts
	one.yaw = yaw
	var burr: Animal = one.minds.get("burr")
	var turned := Basis(Vector3.UP, one.node.rotation.y)
	if not is_instance_valid(burr):
		burr = Regulars.make(spots._look, "quokka", 0)
		burr.scale *= SMALL
		burr.young = 1.0
		burr.name = "burr"
		spots.add_child(burr)
		burr.position = _on_ground(spots, one.node.position + turned * BESIDE)
		one.minds.burr = burr
		one.node.tree_exiting.connect(burr.queue_free)
	var to := _on_ground(spots, one.node.position + turned * BESIDE)
	var off := Vector2(to.x - burr.position.x, to.z - burr.position.z)
	one.minds.follows = off.length() > (0.08 if one.minds.get("follows", false) else FOLLOWS)
	if one.minds.follows:
		var by := off.limit_length(PACE * dt)
		burr.position = _on_ground(spots, burr.position + Vector3(by.x, 0, by.y))
		burr.rotation.y = lerp_angle(burr.rotation.y, atan2(off.x, off.y), 1.0 - exp(-dt * 8.0))
		burr.play("go")
		burr.near = Vector3.INF
		burr.step(dt, by.length() / burr.scale.x)
		return
	Regulars.live(burr, dt, person, not night)


static func _on_ground(spots: NeighbourSpots, at: Vector3) -> Vector3:
	var shore := spots.get_parent() as Shore
	return Vector3(at.x, shore.floor_at(at.x, at.z) if shore else at.y, at.z)
