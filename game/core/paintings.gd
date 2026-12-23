class_name Paintings
extends RefCounted
## Every picture painted here. A picture is ACROSS by DOWN dabs of colour, saved in state.paintings as {id: {w, h, dabs, utc}},
## where `dabs` is three hex digits for each. Its id comes from what is in it, so the same picture is only kept once.

const ACROSS := 24
const DOWN := 18


static func ensure(sim: Sim) -> void:
	if not sim.state.get("paintings") is Dictionary:
		sim.state.paintings = {}


## Keeps what an image shows, as dabs. Returns its id.
static func add(sim: Sim, image: Image, now: float) -> String:
	ensure(sim)
	var small: Image = image.duplicate()
	small.convert(Image.FORMAT_RGB8)
	small.resize(ACROSS, DOWN, Image.INTERPOLATE_LANCZOS)
	var dabs := ""
	for y in DOWN:
		for x in ACROSS:
			var c := small.get_pixel(x, y)
			c = Color.from_hsv(c.h, minf(1.0, c.s * 1.25), minf(1.0, c.v * 1.06))
			dabs += "%x%x%x" % [roundi(c.r * 15.0), roundi(c.g * 15.0), roundi(c.b * 15.0)]
	var id := "p%x" % dabs.hash()
	sim.state.paintings[id] = {"w": ACROSS, "h": DOWN, "dabs": dabs, "utc": now}
	sim.dirty = true
	return id


## {w, h, dabs, utc}, or nothing for one that isn't here.
static func find(sim: Sim, id: String) -> Dictionary:
	var one: Variant = sim.state.get("paintings", {}).get(id) if sim else null
	return one if one is Dictionary and one.get("dabs") is String and one.dabs.length() == int(one.get("w", 0)) * int(one.get("h", 0)) * 3 else {}


static func mesh(sim: Sim, id: String, width: float, height: float) -> ArrayMesh:
	return PaintingModels.mesh(sim, id, width, height)
