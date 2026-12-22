class_name Thumbs
extends RefCounted
## Paints a small picture of each thing for the menus, using the real models in daylight.

const PIXELS := 176


static func make(look: Look, content: Content, parent: Node) -> Dictionary:
	if DisplayServer.get_name() == "headless":
		return {}  # Nothing is ever drawn there.
	var jobs := {}
	for id: String in content.objects:
		var size := content.size_of(id, 0)
		jobs[id] = [[ObjectModels.get_mesh(id)], maxf(maxf(size.x, size.y) * 1.0, ObjectModels.height(id) * 1.1), ObjectModels.height(id)]
	for id: String in content.plants:
		jobs["seed:" + id] = [[PlantModels.body(id, 0)], 0.8, 0.3]
		jobs["gift:" + id] = [[PlantModels.gift(id)], maxf(0.7, PlantModels.height(id, 2) * 0.75), PlantModels.height(id, 2)]
	var views := {}
	for key: String in jobs:
		views[key] = _stage(look, parent, jobs[key][0], jobs[key][1], jobs[key][2])
	await parent.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var out := {}
	for key: String in views:
		var picture: Image = views[key].get_texture().get_image()
		if picture:
			out[key] = ImageTexture.create_from_image(picture)
		views[key].queue_free()
	return out


static func _stage(look: Look, parent: Node, meshes: Array, width: float, height: float) -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(PIXELS, PIXELS)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.msaa_3d = Viewport.MSAA_4X
	parent.add_child(view)
	var root := Node3D.new()
	view.add_child(root)
	for mesh: Mesh in meshes:
		look.put_mesh(mesh, root)
	var sun := DirectionalLight3D.new()
	root.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, 3), Vector3.ZERO)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = width * 1.12
	camera.near = 0.1
	root.add_child(camera)
	var middle := Vector3(0, height * 0.42, 0)
	camera.look_at_from_position(middle + Vector3(3.0, 3.4, 6.0), middle)
	var plain := Look.environment()
	plain.background_mode = Environment.BG_CLEAR_COLOR
	camera.environment = plain
	return view
