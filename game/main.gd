extends Node3D
## Placeholder that proves the build: a crab on an island that hops when tapped.
## The playable core replaces this scene.

var _crab: Node3D
var _hopping := false


func _ready() -> void:
	_add_view()
	_add_mesh(self, PlaneMesh.new(), Vector3(0, -0.35, 0), Vector3(30, 1, 30), Color("5fb3b8"))
	_add_mesh(self, CylinderMesh.new(), Vector3(0, -0.25, 0), Vector3(7, 0.25, 7), Color("ecd9a8"))
	_crab = Node3D.new()
	add_child(_crab)
	_add_mesh(_crab, SphereMesh.new(), Vector3(0, 0.9, 0), Vector3(2.4, 1.9, 2.4), Color("c98a5e"))
	_add_mesh(_crab, SphereMesh.new(), Vector3(0, 0.4, 1.2), Vector3(1.4, 0.8, 1.2), Color("d9603f"))
	for side: float in [-1.0, 1.0]:
		_add_mesh(_crab, SphereMesh.new(), Vector3(side * 1.1, 0.35, 1.6), Vector3(0.7, 0.5, 0.9), Color("d9603f"))
		_add_mesh(_crab, SphereMesh.new(), Vector3(side * 0.3, 0.95, 1.6), Vector3.ONE * 0.2, Color("2b2b2b"))
	_add_label()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:  # Taps arrive as mouse clicks too.
		hop()


func hop() -> void:
	if _hopping:
		return
	_hopping = true
	var tween := create_tween()
	tween.tween_property(_crab, "position:y", 1.0, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_crab, "position:y", 0.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void: _hopping = false)


func version_text() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version")
	# The iPhone build script writes build.txt. It is absent when running from the editor.
	var build := FileAccess.get_file_as_string("res://build.txt").strip_edges() \
			if FileAccess.file_exists("res://build.txt") else "dev"
	return "Shellbound %s (%s)\nTap to hop" % [version, build]


func _add_view() -> void:
	var camera := Camera3D.new()
	camera.fov = 40
	add_child(camera)
	camera.look_at_from_position(Vector3(7, 9, 13), Vector3(0, 0.5, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color("fff0d6")
	sun.light_energy = 0.65
	sun.shadow_enabled = true
	add_child(sun)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("8cc7cc")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("bcd9e8")
	environment.ambient_light_energy = 0.4
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_mesh(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.scale = size
	parent.add_child(node)


func _add_label() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = version_text()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color("24474d"))
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -180
	label.offset_bottom = -80
	layer.add_child(label)
