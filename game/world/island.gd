class_name Island
extends Node3D
## The island the crab walks around: hills, trees and coast seen from the water, and where each landing is.

const ORDER := ["long_sand", "river_mouth", "grass_shoulder", "sounding_caves", "washing_cove"]
const SHORE_AT := 136.0  ## Middle of each landing, from the middle of the island.
const WALK_AT := 171.0  ## How far out the crab walks.
const DOCK_AT := 163.0  ## And where it stops.
const SEA_FLOOR := -4.0
const SHADE_HALF := 150.0

static var _noise := _make_noise()
var _look: Look
var _trees: Array[Transform3D] = []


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
	_look = look
	for sector in 10:
		_build_sector(sector)
		await Cover.breath()
	_look.set_depth_map(await _depth_map())
	_look.set_tree_shade(await _tree_shade(), SHADE_HALF)


static func _make_noise() -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.02
	return noise


func height(x: float, z: float) -> float:
	return ground(x, z)


## Height of the land at a point, measured from the middle of the island. Below 0 is under water.
static func ground(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var a := atan2(x, z)
	var gap := TAU / 5.0
	var nearest := roundf(a / gap) * gap
	var side := absf(wrapf(a - nearest, -PI, PI)) * r
	var landing_here := 1.0 - smoothstep(11.0, 24.0, side)
	var bump := _noise.get_noise_2d(x, z)
	var coast := lerpf(141.0 + bump * 16.0, 143.0, landing_here)
	if r > coast + 12.0:
		return SEA_FLOOR
	if side < 8.6 and r > SHORE_AT - 8.6 and r < SHORE_AT + 8.6:
		return -1.2 if _landing_height(x, z) < 0.0 else 0.04
	var h := lerpf(lerpf(0.5, 0.16, landing_here), SEA_FLOOR, smoothstep(coast - 5.0, coast + 12.0, r))
	var foot := lerpf(coast - 9.0, 104.0, landing_here)
	var tall: float = {"beach": 24.0, "forest": 34.0, "headland": 28.0}[area_at(a)]
	h += smoothstep(foot, foot - 62.0, r) * tall * (0.85 + 0.8 * _noise.get_noise_2d(x * 1.6 + 50.0, z * 1.6))
	h += smoothstep(foot, foot - 10.0, r) * (0.8 + 1.2 * _noise.get_noise_2d(x * 4.0, z * 4.0))
	return h


func _build_sector(sector: int) -> void:
	var from := sector * TAU / 10.0
	var area := area_at(from + TAU / 20.0)
	var rng := MeshKit.new(sector + 3)
	var sand: Color = {"beach": Color("dcb978"), "forest": Color("b39c6c"), "headland": Color("cf9f68")}[area]
	var green: Color = {"beach": Color("7fa548"), "forest": Color("437f42"), "headland": Color("a39a56")}[area]
	var rock: Color = {"beach": Color("a08a6c"), "forest": Color("6f766a"), "headland": Color("b8744a")}[area]
	var m := MeshKit.new(sector + 20)
	m.surf(15, 22, func(u: float, v: float) -> Vector3:
		var a := from + u * TAU / 10.0
		var r := lerpf(158.0, 40.0, pow(v, 1.25))
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = height(p.x, p.z)
		return p,
		func(_u: float, _v: float, p: Vector3) -> Color:
			var n := _noise.get_noise_2d(p.x * 4.0, p.z * 4.0)
			var steep := absf(height(p.x + 1.5, p.z) - p.y) + absf(height(p.x, p.z + 1.5) - p.y)
			var c := sand.lerp(rng.vary(green.lerp(green.darkened(0.25), clampf(n + 0.5, 0, 1)), 0.03), smoothstep(0.7, 1.8, p.y + n))
			return c.lerp(rock, smoothstep(1.3, 2.4, steep) * smoothstep(0.9, 1.1, p.y)), false, false)
	# The sheet has an up side, so make sure that is the painted one.
	for i in m.normals.size():
		if m.normals[i].y < 0.0:
			m.normals[i] = -m.normals[i]
	for i in range(0, m.indices.size(), 3):
		var p := m.points[m.indices[i]]
		if (m.points[m.indices[i + 2]] - p).cross(m.points[m.indices[i + 1]] - p).y < 0.0:
			var swap := m.indices[i + 1]
			m.indices[i + 1] = m.indices[i + 2]
			m.indices[i + 2] = swap
	var ground := _look.put(m, self)
	ground.material_override = _look.land
	_look.set_far(ground)

	var places: Array[Transform3D] = []
	for i in {"beach": 34, "forest": 80, "headland": 34}[area]:
		var a := from + rng.rng.randf() * TAU / 10.0
		var r := rng.rng.randf_range(70.0, 136.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = height(p.x, p.z) - 0.15
		var side := absf(wrapf(a - roundf(a / (TAU / 5.0)) * TAU / 5.0, -PI, PI)) * r
		if p.y < 0.4 or (side < 15.0 and r > 96.0):
			continue
		places.append(Transform3D(Basis(Vector3.UP, rng.rng.randf() * TAU).scaled(Vector3.ONE * rng.rng.randf_range(1.1, 2.0)), p))
	_trees.append_array(places)
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	trees.mesh = Scenery.tree(area)
	trees.instance_count = places.size()
	for i in places.size():
		trees.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = trees
	node.material_override = _look.paint
	_look.set_far(node)
	add_child(node)


func _tree_shade() -> ImageTexture:
	var n := 1024
	var bytes := PackedByteArray()
	bytes.resize(n * n * 2)
	var per := n / (SHADE_HALF * 2.0)
	for tree in _trees:
		await Cover.breath()
		var size := tree.basis.x.length()
		var mid := Vector2(tree.origin.x + SHADE_HALF, tree.origin.z + SHADE_HALF) * per
		var reach := 2.6 * size * per
		for y in range(maxi(0, int(mid.y - reach)), mini(n, int(mid.y + reach) + 1)):
			for x in range(maxi(0, int(mid.x - reach)), mini(n, int(mid.x + reach) + 1)):
				var d := Vector2(x, y).distance_to(mid) / per / size
				var k := (y * n + x) * 2
				bytes[k] = maxi(bytes[k], int(255.0 * smoothstep(2.6, 1.2, d)))
				bytes[k + 1] = maxi(bytes[k + 1], int(255.0 * smoothstep(0.9, 0.2, d)))
	var image := Image.create_from_data(n, n, false, Image.FORMAT_RG8, bytes)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _depth_map() -> ImageTexture:
	var n := 200
	var bytes := PackedByteArray()
	bytes.resize(n * n)
	for j in n:
		await Cover.breath()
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


static func _landing_height(x: float, z: float) -> float:
	for place: String in Shore.LAYOUTS:
		var p := landing(place).affine_inverse() * Vector3(x, 0, z)
		if absf(p.x) < 8.0 and absf(p.z) < 8.0:
			return Shore.tile_height(place, Vector2i(floori(p.x + 8.0), floori(p.z + 8.0)))
	return SEA_FLOOR
