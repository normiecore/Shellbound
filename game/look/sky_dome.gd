class_name SkyDome
extends Node3D
## Everything overhead: the glazed bowl of the sky, the sun and the moon, the stars, and the clouds going slowly round.
## It keeps to the middle of the camera, so all of it is as good as infinitely far off. look.gd says what hour it is.

## Which of three skies is used: "a" cream all day, "b" duck-egg, "c" painted porcelain with a deep blue top.
const CHOSEN := "c"
enum { MIDDLE, TOP, GLOW, FACE, RIM, LIT, SHADE, HOLLOW, EDGE }
## A hand above the horizon, overhead, round the disc, the disc and its rim; clouds in light, in shade, in their hollows
## and at their edges. The horizon itself is g_horizon, because everything far away fades to it.
const SKIES := {
	"a": {
		"dawn": ["dcd3d0", "aebfd6", "3a2414", "fff0c8", "fffbec", "fff6e8", "c9b4c4", "a291b2", "fffaf0"],
		"day": ["ebdcbc", "c3c2b2", "1c1808", "fff0b8", "fffdf0", "fffdf6", "b6aec6", "968fb4", "ffffff"],
		"dusk": ["d79a98", "6a6ea6", "40200c", "ffe2a0", "fff4cc", "ffdcb4", "b07f98", "7d6490", "fff0c4"],
		"night": ["1f2c50", "0f1732", "0c1220", "e6ead8", "fbfaec", "6478a8", "34436e", "26335a", "a6b8e4"],
	},
	"b": {
		"dawn": ["cdd3cf", "8fb4c4", "3a2414", "fff0c8", "fffbec", "fff6e8", "c3b0c6", "9a8cb2", "fffaf0"],
		"day": ["b4d0c8", "72a9ac", "1c1808", "fff0b8", "fffdf0", "fffdf6", "b4b8d0", "9196bc", "ffffff"],
		"dusk": ["c69aa4", "55719c", "40200c", "ffe2a0", "fff4cc", "ffdcb4", "a87c9c", "745f92", "fff0c4"],
		"night": ["1c3050", "0c1c34", "0c1220", "e6ead8", "fbfaec", "6480a8", "32466c", "233558", "a6bee2"],
	},
	"c": {
		"dawn": ["c0c4d4", "6c8fc0", "3a2414", "fff0c8", "fffbec", "fff6e8", "c0acc8", "9488b4", "fffaf0"],
		"day": ["9fbfd0", "3c6ca6", "1c1808", "fff0b8", "fffdf0", "fffdf6", "b0b6d4", "8a92c0", "ffffff"],
		"dusk": ["b57f9c", "3f4788", "40200c", "ffe2a0", "fff4cc", "ffdcb4", "a0749c", "685690", "fff0c4"],
		"night": ["1a2850", "0a1230", "0c1220", "e6ead8", "fbfaec", "6278ac", "303f6e", "222e58", "a6b8e4"],
	},
}
## What the sky and the clouds turn to when it is overcast, by day and by night.
const GREY := [Color("a9b4be"), Color("76879a")]
const GREY_NIGHT := [Color("202a40"), Color("101728")]
const DISC := {"dawn": 0.058, "day": 0.044, "dusk": 0.076, "night": 0.050}  ## Half as wide as the sun or moon is, in radians.
const ROUND := deg_to_rad(1.0) / 60.0  ## The lowest clouds go one degree a minute, the higher ones faster.
const MONTH := 29.530588  ## Days from one new moon to the next.
const NEW_MOON := 947182440.0  ## One of them, in seconds since 1970.
const SOUTHERN := true  ## Seen from the southern half of the world, a growing moon is lit from the left.

var _bowl := ShaderMaterial.new()
var _glaze := ShaderMaterial.new()
var _drift := 0.0
var _painted := []  ## What the colours were last mixed for.
var _day := -1
var _lit_side := Vector2(1.0, -1.0)  ## Which side of the moon is lit, and where the light stops: -1 full, 1 new.


func build(brush: Texture2D) -> void:
	_bowl.shader = load("res://look/shaders/sky.gdshader")
	_bowl.render_priority = 100  # Last of the solid things, so it is only painted where nothing covers it.
	var dome := SphereMesh.new()
	dome.radius = 900
	dome.height = 1800
	dome.radial_segments = 32
	dome.rings = 16
	_glaze.shader = load("res://look/shaders/cloud.gdshader")
	_glaze.render_priority = 99
	_bowl.set_shader_parameter("brush", brush)
	_glaze.set_shader_parameter("relief", load("res://look/tex/clouds.png"))
	for pair: Array in [[dome, _bowl], [load("res://look/clouds.res"), _glaze]]:
		var node := MeshInstance3D.new()
		node.mesh = pair[0]
		node.material_override = pair[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	# Another arrangement every day, the same one all day long.
	_drift = deg_to_rad(OS.get_environment("DRIFT").to_float()) if OS.has_environment("DRIFT") else TAU * fposmod(floorf(Time.get_unix_time_from_system() / 86400.0) * 0.618034, 1.0)


func _process(dt: float) -> void:
	_drift += dt * ROUND
	_glaze.set_shader_parameter("drift", _drift)


## `from` and `to` are the hours it lies between, `k` how far along. `disc` points to the sun, or by dark to the moon.
func paint(from: String, to: String, k: float, disc: Vector3, dark: bool, chill: float) -> void:
	var size := lerpf(DISC[from], DISC[to], k) if not dark else float(DISC.night)
	_bowl.set_shader_parameter("disc", Vector4(disc.x, disc.y, disc.z, size))
	var low := 0.0 if dark else lerpf(float(from in ["dawn", "dusk"]), float(to in ["dawn", "dusk"]), k)
	_glaze.set_shader_parameter("disc", Vector4(disc.x, disc.y, disc.z, low))
	var now := [from, to, k, dark, chill]
	if now == _painted:
		return
	_painted = now
	_look_up_moon()
	_bowl.set_shader_parameter("moon", Vector3(float(dark), _lit_side.x, _lit_side.y))
	var which := OS.get_environment("SKY") if OS.get_environment("SKY") in SKIES else CHOSEN
	var night := lerpf(float(from == "night"), float(to == "night"), k)
	var c: Array[Color] = []
	for i in EDGE + 1:
		var one := Color(SKIES[which][from][i]).lerp(Color(SKIES[which][to][i]), k)
		if i in [FACE, RIM, GLOW]:  # The moon never has the colour of the sun, nor the sun the moon's.
			one = Color(SKIES[which]["night" if dark else ("dusk" if "dusk" in [from, to] else "dawn") if "night" in [from, to] else from][i]) if "night" in [from, to] else one
		elif chill > 0.0:
			one = one.lerp(Color(one.r * 0.82, one.g * 0.96, minf(one.b * 1.10 + 0.03, 1.0)), chill)
		c.append(one)
	for pair: Array in [["middle", MIDDLE], ["top", TOP], ["glow", GLOW], ["face", FACE], ["rim", RIM]]:
		_bowl.set_shader_parameter(pair[0], _plain(c[pair[1]]))
	for i: int in [MIDDLE, TOP]:
		_bowl.set_shader_parameter(["grey", "grey_top"][i], _plain((GREY[i] as Color).lerp(GREY_NIGHT[i], night)))
	_glaze.set_shader_parameter("grey", _plain((GREY[TOP] as Color).lerp(GREY_NIGHT[TOP], night)))
	for pair: Array in [["lit", LIT], ["shade", SHADE], ["hollow", HOLLOW], ["edge", EDGE]]:
		_glaze.set_shader_parameter(pair[0], _plain(c[pair[1]]))


## Clears the sky overhead, 0 to 1, for whoever lies looking up.
func open_up(amount: float) -> void:
	_glaze.set_shader_parameter("opened", amount)


static func _plain(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## The moon as it is on this date. Never quite new, or there would be nothing to see.
func _look_up_moon() -> void:
	var now := Time.get_unix_time_from_system()
	var day := int(now / 86400.0)
	if day == _day:
		return
	_day = day
	var age := 0.5 if now < 1.0e9 else fposmod((now - NEW_MOON) / 86400.0 / MONTH, 1.0)
	if OS.has_environment("MOON"):  # For pictures: 0 new, 0.25 first quarter, 0.5 full.
		age = OS.get_environment("MOON").to_float()
	var growing := age < 0.5
	_lit_side = Vector2(-1.0 if growing == SOUTHERN else 1.0, clampf(cos(age * TAU), -1.0, 0.86))
