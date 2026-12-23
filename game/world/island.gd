class_name Island
extends Node3D
## The island the crab walks around: hills, trees and coast seen from the water, and where each landing is.

const ORDER := ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]
const SHORE_AT := 136.0  ## Middle of each landing, from the middle of the island.
const WALK_AT := 171.0  ## How far out the crab walks.
const DOCK_AT := 163.0  ## And where it stops.
const SEA_FLOOR := -4.0
const HALF := 160.0  ## The stored heights reach this far each way, one every STEP metres.
const STEP := 0.5
const ACROSS := 641
const OUT_AT_SEA := 159.0

static var _spot_place := ""
static var _heights := PackedFloat32Array()


static func angle_of(place: String) -> float:
	return ORDER.find(place) * TAU / ORDER.size()


static func landing(place: String) -> Transform3D:
	var a := angle_of(Shore.OUTER.get(place, place))
	return Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * SHORE_AT)


## Where the crab is and which way it faces, part of the way (0 to 1) from one landing to the next.
## At rest it always faces the same way round the island, so the view from home is the one you know.
static func crab_pose(from: String, to: String, t: float) -> Array:
	var a := angle_of(from)
	if t <= 0.0 or to == "":
		return [Vector3(sin(a), 0, cos(a)) * DOCK_AT, a + PI * 0.5]
	var way := wrapf(angle_of(to) - a, -PI, PI)
	# Slow away, steady in the middle, slow to stop.
	var turning := 0.11 if way < 0.0 else 0.0
	var s := clampf((t - turning) / (1.0 - turning * 2.0), 0.0, 1.0)
	var eased := s + 0.06 * (smoothstep(0.0, 1.0, s) - s) * 4.0 * 0.9
	var out := smoothstep(0.0, 0.12, s) * (1.0 - smoothstep(0.88, 1.0, s))
	var now := a + way * eased
	var yaw := now + PI * 0.5
	if way < 0.0:
		yaw -= PI * (smoothstep(0.0, turning, t) - smoothstep(1.0 - turning, 1.0, t))
	return [Vector3(sin(now), 0, cos(now)) * lerpf(DOCK_AT, WALK_AT, out), yaw]


static func area_at(angle: float) -> String:
	var sector := fposmod(angle + TAU / 10.0, TAU) / (TAU / 5.0)
	return {"long_sand": "beach", "river_mouth": "forest", "washing_cove": "beach"}.get(ORDER[int(sector) % 5], "headland")


func build(look: Look) -> void:
	for i in _stored("pieces").size():
		var land := look.put_mesh(_stored("pieces")[i], self)
		land.name = "land_%d" % i
		land.material_override = look.land
		look.set_far(land)
	for node in Growth.build(_stored("things"), look):
		add_child(node)
	add_child(Growth.islet_tops(look))
	add_child(Growth.stream(look))
	look.set_depth_map(_depth_map())


func height(x: float, z: float) -> float:
	return ground(x, z)


## Height of the land at a point, measured from the middle of the island. Below 0 is under water.
static func ground(x: float, z: float) -> float:
	if x * x + z * z > OUT_AT_SEA * OUT_AT_SEA:
		return Growth.islet_height(x, z)
	if x * x + z * z > 111.0 * 111.0:
		var spot := _in_landing(x, z)
		if absf(spot.x) < 8.0 and spot.y < 8.0:
			if spot.y > -8.0:
				return -1.2 if Shore.tile_height(_spot_place, Vector2i(floori(spot.x + 8.0), floori(spot.y + 8.0))) < 0.0 else 0.04
			if spot.y > -8.0 - Shore.SIZE and _spot_place == "river_mouth":
				return maxf(Shore.tile_height(_spot_place, Vector2i(floori(spot.x + 8.0), floori(spot.y + 8.0))), Shore.POOL_AT)
	var u := (x + HALF) / STEP
	var v := (z + HALF) / STEP
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var at := j * ACROSS + i
	var h := heights()
	return lerpf(lerpf(h[at], h[at + 1], u), lerpf(h[at + ACROSS], h[at + ACROSS + 1], u), v)


## Heights of the land every half metre, row after row.
static func heights() -> PackedFloat32Array:
	if _heights.is_empty():
		var image: Image = _stored("heights").duplicate()
		image.convert(Image.FORMAT_RF)
		_heights = image.get_data().to_float32_array()
	return _heights


## What tools/make_island.py worked out: "heights", "pieces" of land, and "things" that grow on it.
static func _stored(what: String) -> Variant:
	return (load("res://look/land.res") as Resource).get_meta(what)


func _depth_map() -> ImageTexture:
	var n := 200
	var bytes := PackedByteArray()
	bytes.resize(n * n)
	for j in n:
		for i in n:
			var x := ((i + 0.5) / n * 2.0 - 1.0) * Look.SEA_HALF
			var z := ((j + 0.5) / n * 2.0 - 1.0) * Look.SEA_HALF
			var r := sqrt(x * x + z * z)
			if r > 160.0:
				continue
			var h := 1.0 if r < 120.0 else height(x, z)
			if r > SHORE_AT - 9.0 and r < SHORE_AT + 9.0:
				h = maxf(h, _landing_height(x, z))
			bytes[j * n + i] = int(clampf((h + 4.0) / 5.0, 0.0, 1.0) * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_R8, bytes))


## A point in the space of the nearest landing, whose name is left in `_spot_place`: along the shore, and out to sea.
static func _in_landing(x: float, z: float) -> Vector2:
	var i := posmod(roundi(atan2(x, z) / TAU * ORDER.size()), ORDER.size())
	var a := i * TAU / ORDER.size()
	_spot_place = ORDER[i]
	return Vector2(x * cos(a) - z * sin(a), x * sin(a) + z * cos(a) - SHORE_AT)


static func _landing_height(x: float, z: float) -> float:
	var p := _in_landing(x, z)
	if absf(p.x) < 8.0 and absf(p.y) < 8.0:
		return Shore.tile_height(_spot_place, Vector2i(floori(p.x + 8.0), floori(p.y + 8.0)))
	return SEA_FLOOR
