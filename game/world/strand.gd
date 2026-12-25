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

## On the baker's step at Washing Cove, for as long as he sits there: where he is, and the middle of what he has put out.
const STEP_TILE := Vector2i(4, 7)
const STEP_ROW := Vector2(0.10, 0.62)  ## From the middle of that tile.
const TRACKS := Vector3(5.2, 0, 5.3)
## What can be looked at closely, by whose it is. The words are under `things` in data/neighbours.json.
const WHOSE := {"row": Hoard.WHO, "tracks": TurtleNights.WHO}


## Where one of them is, and the tile to walk to: [point, tile].
static func where(s: Shore, what: String) -> Array:
	var at: Vector3 = s.extras[what].position if what == "row" else Vector3(TRACKS.x, s.floor_at(TRACKS.x, TRACKS.z), TRACKS.z)
	return [at + Vector3(0, 0.2, 0), Vector2i(12, 11) if what == "tracks" else Vector2i(4, 12) if s.place == "river_mouth" else STEP_TILE + Vector2i(1, 1)]


## What there is to say about it: for the row, something about all of it and then about each thing that lies there.
static func words(sim: Sim, what: String) -> Array:
	var says: Dictionary = Named.about(WHOSE[what]).get("things", {})
	if what != "row":
		return [says[what]] if says.has(what) else []
	if Hoard.left(sim) == 0.0:
		return [says.empty]
	var out := [says.half if Hoard.left(sim) < 1.0 else says.row]
	for thing: String in Hoard.row(sim):
		var called := "pegs" if thing == "peg" else thing
		if says.has(called) and says[called] not in out:
			out.append(says[called])
	return out


static func life(s: Shore, sim: Sim) -> void:
	for what: String in WHOSE:
		if s.extras.has(what):
			s.extras[what].queue_free()
			s.extras.erase(what)
	StrandNight.put_out(s, sim)
	var most := Hoard.FIRST.size() + Hoard.MOST
	if s.place == "river_mouth" and Named.all().has(Hoard.WHO):
		for t: Vector2i in ROW_TILES:
			s.block(t)
		var things := HoardModels.bun() if Hoard.left(sim) == 0.0 else HoardModels.row(Hoard.row(sim), most)
		s.extras.row = s._look.put(things, s, Vector3(ROW.x, s.floor_at(ROW.x, ROW.z), ROW.z))
		s.extras.row.rotation.y = 0.06
	if s.place == "washing_cove" and Hoard.is_stopping(sim):
		var step := s.at(STEP_TILE) + Vector3(STEP_ROW.x, 0, STEP_ROW.y)
		s.extras.row = s._look.put(HoardModels.row(Hoard.row(sim), Hoard.row(sim).size()), s, step)
	if s.place == "long_sand" and TurtleNights.has_tracks(sim, float(sim.state.last_seen_utc)):
		s.extras.tracks = s._look.put(HoardModels.tracks(PackedVector2Array(WAY_UP), s.floor_at), s, Vector3.ZERO, false)
