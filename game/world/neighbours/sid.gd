extends RefCounted
## Sid, the old gull. He is the gull who was always there: at Washing Cove, and on the post at home once there was one. His own
## place is at River Mouth, on what is left of the landing stage, above a row of things that weren't his. By day he goes down
## now and then and walks along it. When he is after a peg (core/hoard.gd) he sits on the washing line until somebody comes
## near or he has waited long enough, and then he is off with it.

const ON_POST := 26.0  ## Seconds.
const BY_ROW := 13.0
const BEHIND := 0.62  ## Metres between him and his things, on the side of the land.
const JETTY := Vector3(0.95, 1.11, 5.5)
const LINE_END := Vector3(-1.38, 1.77, 0)
const TOO_NEAR := 2.7  ## Metres from which he has had enough of being looked at.
const WAITS := 40.0  ## Seconds on the line, if nobody comes.
const GRAB := 2.0  ## He looks the other way first.
const HOLDS := 1.3  ## And stands there with it for a moment, as if it had always been his.
const DAY := [["perch", 17.0], ["", 5.0], ["strut", 6.0], ["perch", 14.0], ["laugh", 3.5], ["", 6.0], ["sulk", 7.0]]
const WINGS := 5.5  ## How much faster he flies than he walks.


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if not Named.all().has(Hoard.WHO):
		return {}
	if Hoard.is_stopping(sim):  # He sits with the baker until somebody has heard him out.
		return {Hoard.WHO: {"at": Strand.STEP_TILE, "yaw": 0.5}} if place == "washing_cove" else {}
	var after_peg := Hoard.is_due(sim) and light != "night"
	match place:
		"home":
			if after_peg:
				return {Hoard.WHO: {"at": LINE_END, "live": _on_the_line.bind(sim)}}
		"river_mouth":
			var at_home := sim.creature_step("gull") == "settled"  # Then he comes down after the player.
			if not after_peg and (sim.ashore or not at_home):
				return {Hoard.WHO: {"at": Strand.POST, "yaw": -2.2, "act": "sleep" if light == "night" else "", "acts": [] if light == "night" else DAY, "live": _up_and_down.bind(light == "night", at_home)}}
		"washing_cove":
			if not after_peg:
				return {Hoard.WHO: {"at": JETTY, "yaw": 0.6, "as": "gull", "act": "sleep" if light == "night" else ""}}
	return {}


## From the post to the row, along it, and up again. Nobody with something to say walks about meanwhile.
static func _up_and_down(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, night: bool, flies_in: bool) -> void:
	var m := one.minds
	if one.is_busy():
		return
	one.act = "sleep" if night and one.node.position.distance_to(Strand.POST) < 0.05 else ""
	if not m.has("left"):
		m.left = ON_POST
		if flies_in:
			one.node.position = Strand.POST + Vector3(5.0, 7.0, 16.0)
			spots.along(one.id, _arc(one.node.position, Strand.POST, 0.0), "fly", NeighbourSpots.NOWHERE, Callable(), WINGS * 1.6)
			return
	if night and not m.get("down", false):
		return
	if person.distance_to(one.node.position) < NeighbourSpots.SEES and one.manner == "news":
		return
	m.left = float(m.left) - dt
	if one.keeps > 0.0 and Vector2(person.x - Strand.ROW.x, person.z - Strand.ROW.z).length() < one.keeps:  # Not beside somebody he doesn't think much of.
		if not m.get("down", false):
			return
		m.left = 0.0
	if m.left > 0.0:
		return
	var shore: Shore = spots.get_parent()
	var ends := []
	for s: float in [0.85, -0.85]:
		ends.append(Vector3(Strand.ROW.x + s, shore.floor_at(Strand.ROW.x + s, Strand.ROW.z - BEHIND), Strand.ROW.z - BEHIND))
	if m.get("down", false):
		m.down = false
		m.left = ON_POST
		one.yaw = -2.2
		spots.along(one.id, _arc(one.node.position, Strand.POST, 0.7), "fly", NeighbourSpots.NOWHERE, Callable(), WINGS)
	else:
		m.down = true
		m.left = BY_ROW
		one.yaw = 0.0  # Looking over what he has.
		spots.along(one.id, _arc(one.node.position, ends[0], 0.5), "fly", NeighbourSpots.NOWHERE, func() -> void:
			var way := []
			for i in 6:
				var p: Vector3 = (ends[0] as Vector3).lerp(ends[1], i / 5.0)
				way.append(Vector3(p.x, shore.floor_at(p.x, p.z), p.z))
			spots.along(one.id, way, "strut", NeighbourSpots.NOWHERE, Callable(), 0.6), WINGS)


static func _arc(from: Vector3, to: Vector3, high: float) -> Array:
	return range(1, 7).map(func(i: int) -> Vector3: return from.lerp(to, i / 6.0) + Vector3(0, sin(i / 6.0 * PI) * high, 0))


## Which end of the line, in the garden's own space, or INF if there is no line any more.
static func line_end(home: Home, sim: Sim) -> Transform3D:
	var line := Hoard.line(sim)
	if line.is_empty() or not home.things.has(int(line.uid)):
		return Transform3D(Basis(), Vector3.INF)
	return (home.things[int(line.uid)] as Node3D).transform * Transform3D(Basis(), LINE_END)


static func _on_the_line(spots: NeighbourSpots, one: NeighbourSpots.One, dt: float, person: Vector3, sim: Sim) -> void:
	var m := one.minds
	if m.get("gone", false):
		return
	var at := line_end(spots.get_parent(), sim)
	if at.origin == Vector3.INF:  # Put away while he was thinking about it.
		m.gone = true
		_away(spots, one)
		return
	if not m.has("grab"):
		one.node.position = at.origin
		one.yaw = at.basis.get_euler().y + 0.6
		m.waits = float(m.get("waits", 0.0)) + dt
		if m.waits > 3.0 and (person.distance_to(at.origin) < TOO_NEAR or m.waits > WAITS):
			m.grab = 0.0
			one.yaw = at.basis.get_euler().y + PI * 0.5  # Along the rope, to the nearest peg.
			one.act = "snatch"
		return
	m.grab = float(m.grab) + dt
	if m.grab > GRAB and not m.has("took"):
		m.took = Hoard.take(sim)
		if m.took:
			sim.happened.emit("peg", Hoard.WHO)
	if m.grab > GRAB + HOLDS:
		m.gone = true
		_away(spots, one, "fly_peg" if m.took else "fly")


static func _away(spots: NeighbourSpots, one: NeighbourSpots.One, how := "fly") -> void:
	one.act = ""
	var from := one.node.position
	var out := Vector3(from.x, 0, from.z + 4.0).normalized()
	spots.along(one.id, [from + out * 1.2 + Vector3(0, 0.5, 0), from + out * 7.0 + Vector3(0, 2.6, 0), from + out * 26.0 + Vector3(0, 7.0, 0)], how, NeighbourSpots.NOWHERE, func() -> void:
		one.node.visible = false
		Whereabouts.ask_again = true, WINGS * 1.6)
