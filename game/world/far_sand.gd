class_name FarSand
extends RefCounted
## The far end of Long Sand: a wide flat past the leaning palms, where an old boat lies. The sea comes over the flat at high
## water and leaves it bare at low. It can be walked on either way, ankle deep or dry, so nobody ever has to wait for it.

const PLACE := "far_sand"
const BESIDE := "long_sand"  ## The beach it is the end of.
const DRY := 0.04  ## Under the sand of the flat, which is at 0.10.
const FULL := 0.17  ## Over the flat, and under the first bank.
const BOAT := Vector3(15.3, 0.78, 1.75)
const BOAT_YAW := 0.20
const BOAT_TILES := [Vector2i(20, 9), Vector2i(21, 9), Vector2i(22, 9), Vector2i(23, 9), Vector2i(24, 9), Vector2i(25, 9), Vector2i(20, 8), Vector2i(21, 8), Vector2i(22, 8), Vector2i(23, 8), Vector2i(24, 8), Vector2i(25, 8), Vector2i(22, 10), Vector2i(23, 10), Vector2i(24, 10), Vector2i(21, 10), Vector2i(20, 10)]
const LIES := Vector3(15.35, 0.37, 0.92)  ## On the sand that has blown in, where what the tide leaves can be seen.
const HUMS := Vector2i(18, 12)  ## Out on the flat, where somebody stands when it is dry.
const CHAIR := Vector2i(28, 8)  ## And where somebody puts a chair, some days.
const LOOKOUT := Vector2i(26, 14)  ## Out on the last of the sand, with the whole beach and the crab to look back at.


static func boat_at() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, BOAT_YAW) * Basis(Vector3.RIGHT, -WreckModels.HEEL) * Basis(Vector3.BACK, -0.05), BOAT)


## Where the tide leaves things, on the low side of the boat: what stays there. What can be taken lies in the middle.
static func hold(look: Look, parent: Node3D) -> Node3D:
	var node := look.put(WreckModels.washed_in(), parent)
	node.position = Vector3(BOAT.x, 0.20, BOAT.z - 0.72)
	return node


## A sheet over the flat, that fades out towards the sea and the rest of the beach.
static func water(look: Look) -> MeshInstance3D:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for j in 9:
		for i in 19:
			var x := 7.0 + i
			var z := 3.0 + j * 0.75
			points.append(Vector3(x, 0, z))
			colors.append(Color(1, 1, 1, smoothstep(7.6, 11.0, x) * smoothstep(25.0, 23.4, x) * smoothstep(8.6, 6.6, z)))
	for j in 8:
		for i in 18:
			var a := j * 19 + i
			indices.append_array([a, a + 1, a + 19, a + 1, a + 20, a + 19])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/flats.gdshader")
	paint.set_shader_parameter("waves", look.waves)
	var node := MeshInstance3D.new()
	node.name = "ground_flats"
	node.mesh = mesh
	node.material_override = paint
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Whether the water covers a tile.
static func is_under(tile: Vector2i, high: float) -> bool:
	return Shore.tile_height("long_sand", tile) < _stands(high)


static func _stands(high: float) -> float:
	return lerpf(DRY, FULL, smoothstep(0.25, 0.75, high))


## How high the water stands over the flat, 0 to 1. `shore` is Long Sand, or the far end itself.
static func show_tide(shore: Shore, high: float) -> void:
	var sheet: MeshInstance3D = (shore.aside if shore.aside else shore).extras.get("flats")
	if sheet:
		sheet.position.y = _stands(high)
		sheet.visible = high > 0.3
