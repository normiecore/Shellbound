class_name Strand
extends RefCounted
## What belongs to those who live along the water: the gull's row at River Mouth and the turtle's tracks on Long Sand.
## Shore calls this when it puts out who is there. Who they are is in data/neighbours.json, and they are moved in play/strand.gd.

const ROW := Vector3(-3.0, 0, 5.72)  ## The middle of the plank.
const ROW_TILES := [Vector2i(4, 13), Vector2i(5, 13)]
const POST := Vector3(-1.55, 0.75, 6.6)  ## The gull's own post, in the water at the end of it.
const NEST := Vector3(5.45, 0, 4.35)  ## Where the turtle lies.
const NEST_TILE := Vector2i(13, 12)
const WAY_UP := [Vector2(3.9, 7.6), Vector2(4.3, 6.6), Vector2(5.0, 5.7), Vector2(5.35, 4.9)]  ## From the sea to there.

## What can be looked at closely: whose it is, where, and the tile to walk to. The words are under `things` in data/neighbours.json,
## as {name, says}: a list, or for the row {thing: line}, so that only what lies there is spoken of.
const THINGS := {
	"row": {"who": Hoard.WHO, "at": ROW, "tile": Vector2i(4, 12)},
	"tracks": {"who": TurtleNights.WHO, "at": Vector3(5.2, 0, 5.3), "tile": Vector2i(12, 11)},
}


static func called(what: String) -> String:
	return Named.about(THINGS[what].who).things[what].name


static func words(sim: Sim, what: String) -> Array:
	var about: Dictionary = Named.about(THINGS[what].who).get("things", {}).get(what, {})
	var says: Variant = about.get("says", [])
	if says is Array:
		return says
	var lies := Hoard.row(sim)
	return says.keys().filter(func(thing: String) -> bool: return thing in lies).map(func(thing: String) -> String: return says[thing])


static func life(s: Shore, sim: Sim) -> void:
	for what: String in ["row", "tracks"]:
		if s.extras.has(what):
			s.extras[what].queue_free()
			s.extras.erase(what)
	if s.place == "river_mouth" and Named.all().has(Hoard.WHO):
		for t: Vector2i in ROW_TILES:
			s.block(t)
		var things := Hoard.row(sim)
		s.extras.row = s._look.put(HoardModels.row(things, Hoard.FIRST.size() + Hoard.MOST), s, Vector3(ROW.x, s.floor_at(ROW.x, ROW.z), ROW.z))
		s.extras.row.rotation.y = 0.06
	if s.place == "long_sand" and TurtleNights.has_tracks(sim, float(sim.state.last_seen_utc)):
		s.extras.tracks = s._look.put(HoardModels.tracks(PackedVector2Array(WAY_UP), s.floor_at), s, Vector3.ZERO, false)
