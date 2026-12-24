class_name Island
extends Node3D
## The island the crab walks around: hills, trees and coast seen from the water, and where each landing is.

const LAND := "res://look/land.res"
const ORDER := ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]
const SHORE_AT := 136.0  ## Middle of each landing, from the middle of the island.
const WALK_AT := 171.0  ## How far out the crab walks.
const DOCK_AT := 163.0  ## And where it stops.
const SEA_FLOOR := -4.0
const HALF := 160.0  ## The stored heights reach this far each way, one every STEP metres.
const STEP := 0.5
const ACROSS := 641
const OUT_AT_SEA := 159.0

var _sights: Sights
var _pieces := {}  ## Each piece of land, and what grows on it, to its number (see Growth.piece_at).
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
	var kept := load(LAND)  # Held until all of it is used, or every _stored() would read the whole file again.
	var pieces: Array = _stored("pieces")
	for i in pieces.size():
		var land := look.put_mesh(pieces[i], self)
		land.name = "land_%d" % i
		_pieces[land] = i
		land.material_override = look.land
		look.set_far(land)
		await Cover.breath()
	for node in Growth.build(_stored("things"), look):
		add_child(node)
		_pieces[node] = str(node.name).get_slice("_", 1).to_int()
	await Cover.breath()
	add_child(Growth.islet_tops(look))
	await Cover.breath()
	add_child(Growth.stream(look))
	_sights = Sights.new()
	add_child(_sights)
	_sights.build(look)
	heights()  # Asked for on every frame, and from the same file.
	kept = null
	look.set_depth_map(load("res://look/tex/coast.png") as Texture2D)


## From a landing the hills hide the far side of the island, so it isn't drawn while somebody is ashore. "" shows it all.
func seen_from(place: String) -> void:
	var here := ORDER.find(Shore.OUTER.get(place, place))
	_sights.visible = here < 0
	for node: Node3D in _pieces:
		var piece: int = _pieces[node]
		var near := piece % 5
		if piece >= 15 or here < 0:
			node.visible = true
		elif piece >= 10:
			node.visible = near == here
		elif piece >= 5:
			node.visible = near == here or (near + 1) % 5 == here
		else:
			node.visible = near == here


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
			if spot.y > -8.0 - Shore.SIZE and Shore.INLAND.has(_spot_place):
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
	return (load(LAND) as Resource).get_meta(what)


## A point in the space of the nearest landing, whose name is left in `_spot_place`: along the shore, and out to sea.
static func _in_landing(x: float, z: float) -> Vector2:
	var i := posmod(roundi(atan2(x, z) / TAU * ORDER.size()), ORDER.size())
	var a := i * TAU / ORDER.size()
	_spot_place = ORDER[i]
	return Vector2(x * cos(a) - z * sin(a), x * sin(a) + z * cos(a) - SHORE_AT)
