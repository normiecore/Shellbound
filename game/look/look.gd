class_name Look
extends Node3D
## The painted look: palettes, light, sky, sea and the brush filter. Game code only calls the functions here, so the
## style can change without touching the rules. Other look files: the shaders beside this one and the models/ folder.

enum { TOP, HORIZON, LIGHT, SHADE, SEA, DEEP, CLOUD }

## Seven colours at each time of day: high sky, horizon, light, shade, shallow sea, deep sea, cloud.
const PALETTES := {
	"dawn": ["7ea6bd", "f8d5b4", "ffe6c6", "8f86ab", "93c9c0", "3d7a8a", "fdeadb"],
	"day": ["4c98c8", "d8ecee", "fff6de", "8098be", "78cbc8", "2478ac", "fffaf0"],
	"dusk": ["5b6da6", "f9ad78", "ffc690", "75639a", "a9a7a6", "3a5686", "fbc2a0"],
	"night": ["18264f", "456292", "a6bbe6", "44558a", "437a98", "17335f", "4c6094"],
}
## The light blends between these hours of the player's own day.
const HOURS := [[0.0, "night"], [4.6, "night"], [6.0, "dawn"], [8.5, "day"], [16.0, "day"], [18.3, "dusk"], [19.4, "dusk"],
	[20.6, "night"], [24.0, "night"]]
const HOUR_OF := {"dawn": 6.4, "day": 12.0, "dusk": 18.8, "night": 22.5}
const SEA_HALF := 190.0

var paint := ShaderMaterial.new()
var tall := ShaderMaterial.new()  ## The same paint, for things ashore that must not hide the player.
var water := ShaderMaterial.new()
var post := ShaderMaterial.new()
var brush: Texture2D
var night := 0.0
var _dusk := 0.0
var _sun := DirectionalLight3D.new()
var _sky := MeshInstance3D.new()
var _sea := MeshInstance3D.new()
var _page := ColorRect.new()
var _whale_paint: ShaderMaterial


func _ready() -> void:
	brush = load("res://look/tex/brush.png")
	for pair: Array in [[paint, "paint"], [water, "water"], [post, "post"]]:
		pair[0].shader = load("res://look/shaders/%s.gdshader" % pair[1])
		pair[0].set_shader_parameter("brush", brush)
	var clear := Shader.new()
	clear.code = paint.shader.code.replace("// CLEAR HERE", "#define CLEAR")
	tall.shader = clear
	tall.set_shader_parameter("brush", brush)
	water.render_priority = 1
	_whale_paint = paint.duplicate()
	_whale_paint.set_shader_parameter("bend", 0.55)
	_whale_paint.set_shader_parameter("brush_scale", 0.05)

	var sky_paint := ShaderMaterial.new()
	sky_paint.shader = load("res://look/shaders/sky.gdshader")
	sky_paint.set_shader_parameter("brush", brush)
	sky_paint.render_priority = -10
	var dome := SphereMesh.new()
	dome.radius = 900
	dome.height = 1800
	dome.radial_segments = 48
	dome.rings = 24
	_sky.mesh = dome
	_sky.material_override = sky_paint
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	_sea.mesh = plane
	_sea.material_override = water
	for node: MeshInstance3D in [_sky, _sea]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.shadow_bias = 0.05
	_sun.shadow_normal_bias = 1.2
	add_child(_sun)

	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_page.material = post
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_page)


static func environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	return e


## Puts a finished mesh into the scene with the shared paint.
func put(kit: MeshKit, parent: Node3D, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	return put_mesh(kit.mesh(), parent, at, shadow)


func put_mesh(mesh: Mesh, parent: Node3D, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.position = at
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func keep_clear(eye: Vector3, person: Vector3, on: bool) -> void:
	tall.set_shader_parameter("eye", eye)
	tall.set_shader_parameter("person", Vector4(person.x, person.y, person.z, float(on)))


func whale_paint() -> ShaderMaterial:
	return _whale_paint


func set_depth_map(texture: Texture2D) -> void:
	water.set_shader_parameter("depth_map", texture)
	water.set_shader_parameter("world_half", SEA_HALF)


func set_whale_shadow(at: Vector2, heading: float, strength: float) -> void:
	RenderingServer.global_shader_parameter_set("g_whale", Vector4(at.x, at.y, heading, strength))


func set_page(amount: float) -> void:
	post.set_shader_parameter("fade", amount)


## Up to eight lamps, nearest first: positions in the world with brightness in w.
func set_lamps(lamps: Array[Vector4]) -> void:
	var list := PackedVector4Array(lamps.slice(0, 8))
	if night < 0.01 and _dusk < 0.01:
		list.clear()  # By day they add nothing, so the shaders can skip them.
	list.resize(8)
	for material: ShaderMaterial in [paint, tall, water]:
		material.set_shader_parameter("lamps", list)


## Repaints everything for an hour of the day, as seen by this camera.
func light_scene(hour: float, camera: Camera3D, focus_distance: float) -> void:
	var i := 0
	while hour > HOURS[i + 1][0]:
		i += 1
	var k := smoothstep(0.0, 1.0, (hour - HOURS[i][0]) / (HOURS[i + 1][0] - HOURS[i][0]))
	var from: Array = PALETTES[HOURS[i][1]]
	var to: Array = PALETTES[HOURS[i + 1][1]]
	var names := ["g_top", "g_horizon", "g_light", "g_shade", "g_sea", "g_deep", "g_cloud"]
	for n in names.size():
		var c := Color(from[n]).lerp(Color(to[n]), k)
		RenderingServer.global_shader_parameter_set(names[n], Vector3(c.r, c.g, c.b))
	night = lerpf(float(HOURS[i][1] == "night"), float(HOURS[i + 1][1] == "night"), k)
	_dusk = lerpf(float(HOURS[i][1] == "dusk"), float(HOURS[i + 1][1] == "dusk"), k)
	RenderingServer.global_shader_parameter_set("g_night", maxf(night, 0.55 * _dusk))

	# The sun is placed for the picture, not for astronomy: always in the sky the player is looking at, with the
	# light on things coming from beside the camera so shapes stay readable.
	var facing := camera.global_transform.basis.z
	var yaw := atan2(facing.x, facing.z)
	var day := clampf((hour - 5.0) / 15.0, 0.0, 1.0)
	var dark := night > 0.5
	var sun_yaw := yaw + PI + (-0.10 if dark else lerpf(-0.9, 0.5, day))
	var sun_height := 0.30 if dark else 0.14 + 0.75 * sin(day * PI)
	RenderingServer.global_shader_parameter_set("g_sun", _direction(sun_yaw, sun_height))
	var key := _direction(yaw + (-0.9 if dark else lerpf(1.2, -1.1, day)), maxf(sun_height, 0.6) + 0.1)
	_sun.look_at_from_position(Vector3.ZERO, -key, Vector3.UP)
	_sun.directional_shadow_max_distance = focus_distance + 26.0
	RenderingServer.global_shader_parameter_set("g_fog", Vector2(focus_distance + 22.0, 0.0075))

	_sky.position = camera.global_position
	_sea.position = Vector3(camera.global_position.x, 0, camera.global_position.z)
	var pixels := get_viewport().get_visible_rect().size.y * get_viewport().get_final_transform().get_scale().y
	post.set_shader_parameter("dab", maxf(pixels / 844.0 * 0.62, 0.75))


static func _direction(yaw: float, height: float) -> Vector3:
	return Vector3(sin(yaw) * cos(height), sin(height), cos(yaw) * cos(height))


static func hour_of(light: String) -> float:
	return HOUR_OF[light]
