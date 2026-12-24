class_name PearlPlace
extends RefCounted
## Where somebody sits and sings in the Sounding Caves. What it looks like is in look/models/pearl_models.gd and what can
## be done there in play/pastimes/song.gd. It is there whether or not she has been met.

const TILE := Vector2i(5, 5)  ## The seat is on this one, so nobody walks there.
const STAND := Vector2i(4, 6)  ## Where the player stands to listen and to answer.
const SEAT := PearlModels.STONE + Vector3(0, 0.315, 0.04)  ## Where feet go.
const YAW := -0.42
const WATER := 0.30


static func dress(shore: Shore, _sim: Sim) -> void:
	shore._blocked[TILE] = true
	for i in 3:  # And nobody swims through what stands in the water.
		var foot: Vector3 = PearlModels.SHELLS[i][0]
		shore._blocked[Shore.tile_under(foot.x, foot.z)] = true
	var cave: Material = shore.extras.wall.material_override
	if shore.extras.has("pearl_things"):
		shore.extras.pearl_things.material_override = cave
		return
	var m := MeshKit.new(171)
	PearlModels.things(m)
	shore.extras.pearl_things = _put(shore, m.mesh(), cave)
	var s := MeshKit.new(172)
	PearlModels.shells(s)
	var glaze := ShaderMaterial.new()
	glaze.shader = load("res://look/shaders/pearl_shells.gdshader")
	glaze.set_shader_parameter("brush", shore._look.brush)
	glaze.set_shader_parameter("shells", PackedVector4Array(PearlModels.SHELLS.map(func(e: Array) -> Vector4: return Vector4(e[0].x, e[0].y, e[0].z, e[1]))))
	shore.extras.pearl_shells = _put(shore, s.mesh(), glaze)
	var card := PlaneMesh.new()
	card.size = Vector2(6.0, 6.0)
	card.center_offset = Vector3(0.0, WATER, -4.2)
	var light := ShaderMaterial.new()
	light.shader = load("res://look/shaders/pearl_rings.gdshader")
	shore.extras.pearl_rings = _put(shore, card, light)
	shore.extras.pearl_rings.visible = false


static func _put(shore: Shore, mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shore.add_child(node)
	return node
