class_name SandModels
extends RefCounted
## The patch of wet sand that can be drawn in, the stick, and what lies beside it to press into the sand.

const SIZE := Vector2(2.2, 2.64)  ## Of the drawing, in metres.
const THINGS := ["fan", "snail", "turret", "pebble", "feather"]
const LONG := 1.15  ## The stick.

static var _made := {}
static var _paint: Shader


static func make_all() -> void:
	stick()
	small_shell()
	for id: String in THINGS:
		thing(id)


static func _keep(key: String, seed_value: int, draw: Callable) -> ArrayMesh:
	if not _made.has(key):
		var m := MeshKit.new(seed_value)
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


## The shared paint with wet sand worked into it, so that it always matches the beach round it. These are the lines in
## paint.gdshader it holds on to; tests/sand_test.gd makes sure they are still there.
const HOOKS := {
	"void vertex() {\n": "#include \"res://look/shaders/wet_sand.gdshaderinc\"\nvoid vertex() {\n\tobject_pos = VERTEX;\n\talong_x = normalize(MODEL_MATRIX[0].xyz);\n\talong_z = normalize(MODEL_MATRIX[2].xyz);\n",
	"\tbase = paint_.rgb;\n": "\tbase = paint_.rgb;\n\tvec3 c_ = base;\n\tfloat coat_ = 0.0, wave_ = 0.0, white_ = 0.0;\n\tvec2 slope_ = vec2(0.0);\n\tsand(object_pos.xz, c_, coat_, wave_, white_, slope_);\n\tbase = c_;\n\tcoat_s = coat_;\n\tsea_s = wave_;\n\tfoam_s = white_;\n\tslope_s = slope_;\n",
	"\tvec3 n = normalize(world_normal);\n": "\tvec3 n = sand_normal();\n",
	"\tfloat shadow = ATTENUATION;\n": "\tcoat = coat_s;\n\tfloat shadow = ATTENUATION * sand_shade(sun);\n",
	"\tvec4 h = texture(stuffs, vec3(at, how.w));\n": "\tvec4 h = texture(stuffs, vec3(at, how.w));\n\th = mix(h, vec4(0.502, 0.502, 0.5, 0.0), max(sea_s, 0.45));\n",
	"\tDIFFUSE_LIGHT = ": "\tcol = sand_sea(col, v);\n\tDIFFUSE_LIGHT = ",
}


static func paint(look: Look) -> ShaderMaterial:
	if _paint == null:
		var code: String = look.paint.shader.code
		for line: String in HOOKS:
			code = code.replace(line, HOOKS[line])
		_paint = Shader.new()
		_paint.code = code
	var out := ShaderMaterial.new()
	out.shader = _paint
	out.set_shader_parameter("brush", look.brush)
	Stuffs.give(out)
	out.set_shader_parameter("size", SIZE)
	return out


## The sheet of sand. `high` gives its height at (across, towards the sea), in metres from the corner of the drawing.
static func sheet(high: Callable, color: Color, from: Vector2, to: Vector2) -> ArrayMesh:
	var m := MeshKit.new(5)
	m.keep_shape = true
	m.stuff = "sand"
	m.glow = -1.75
	m.surf(26, 44, func(u: float, v: float) -> Vector3:
		var p := Vector2(lerpf(from.x, to.x, u), lerpf(from.y, to.y, v))
		return Vector3(p.x, high.call(p), p.y), color, false, false)
	return m.mesh()


## A piece of driftwood worn smooth. Its tip is at the origin and it stands up along y.
static func stick() -> ArrayMesh:
	return _keep("stick", 3, func(m: MeshKit) -> void:
		var wood := func(u: float, v: float, _p: Vector3) -> Color:
			var c := Color("b98d5e").lerp(Color("8a5d3b"), 0.5 + 0.5 * sin(v * 21.0 + 2.0 * sin(u * TAU)))
			return c.lerp(Color("5a3c2a"), smoothstep(0.10, 0.02, v))
		m.tube([Vector3(0, 0, 0), Vector3(0.004, 0.06, 0), Vector3(0.022, 0.34, 0.012), Vector3(-0.012, 0.66, 0.0), Vector3(0.020, 0.94, -0.014), Vector3(0.012, LONG, 0.0)],
				[0.010, 0.019, 0.026, 0.029, 0.027, 0.024], wood, 10, 26)
		m.tube([Vector3(-0.004, 0.60, 0.0), Vector3(-0.055, 0.67, 0.02), Vector3(-0.088, 0.75, 0.028)], [0.022, 0.017, 0.011], Color("a97c50"), 8, 6)
		m.ball(Vector3(0.018, 0.40, 0.026), Vector3(0.012, 0.018, 0.010), Color("6b4630"), 7, 5))


static func small_shell() -> ArrayMesh:
	return _keep("small", 9, func(m: MeshKit) -> void: _fan(m, 0.052, Color("fff6e6"), Color("f3b7a0")))


## One of the things to press into the sand. Each lies flat, its middle at the origin.
static func thing(id: String) -> ArrayMesh:
	return _keep(id, 20 + THINGS.find(id), func(m: MeshKit) -> void: _thing(m, id))


static func _thing(m: MeshKit, id: String) -> void:
	match id:
		"fan":
			_fan(m, 0.125, Color("ffe9d2"), Color("e8785c"))
		"snail":
			_snail(m)
		"turret":
			_turret(m)
		"pebble":
			_pebble(m)
		"feather":
			_feather(m)


## Grey-blue and worn round, with one white line through it.
static func _pebble(m: MeshKit) -> void:
	m.ball(Vector3(0, 0.035, 0), Vector3(0.105, 0.052, 0.078), func(_u: float, _v: float, p: Vector3) -> Color:
		var band := absf(p.x * 0.8 + p.z * 0.55 - 0.018 + 0.010 * sin(p.z * 40.0))
		return Color("f4efe2") if band < 0.013 else Color("5f7c8c").lerp(Color("7b98a4"), clampf(p.y * 12.0, 0.0, 1.0)), 26, 14)


## A scallop, hollow side down: ribs, a scalloped lip and the two small ears.
static func _fan(m: MeshKit, r: float, pale: Color, deep: Color) -> void:
	m.surf(44, 9, func(u: float, v: float) -> Vector3:
		var a := lerpf(-1.36, 1.36, u)
		var rib := cos(u * PI * 18.0)
		var reach := pow(v, 0.9)
		var out := r * 1.72 * reach * (1.0 - 0.10 * absf(u - 0.5) * 2.0) + r * 0.05 * rib * reach
		var up := r * 0.62 * sin(minf(v * 1.04, 1.0) * PI * 0.80) * cos((u - 0.5) * 2.3) + r * 0.055 * rib * sqrt(v)
		return Vector3(sin(a) * out * 0.86, maxf(up, 0.0) * (1.0 if v < 0.999 else 0.2) + 0.004, cos(a) * out - r * 0.80),
		func(u: float, v: float, _p: Vector3) -> Color:
			var c := pale.lerp(deep, clampf(0.62 - 0.5 * v + 0.30 * sin(v * 15.0), 0.0, 1.0))
			return c.darkened(0.16 * smoothstep(0.2, -1.0, cos(u * PI * 18.0))), false, false)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * r * 0.24, r * 0.10, -r * 0.78), Vector3(r * 0.26, r * 0.12, r * 0.13), deep.lerp(pale, 0.35), 9, 6)


## A moon snail from above: one coil winding in to a dark eye.
static func _snail(m: MeshKit) -> void:
	m.surf(16, 54, func(u: float, v: float) -> Vector3:
		var a := v * TAU * 2.35
		var fat := 0.066 * pow(1.0 - v, 1.05) + 0.007
		var mid := 0.062 * pow(1.0 - v, 1.05)
		var out := Vector3(cos(a), 0, sin(a))
		var round_ := u * TAU
		return out * (mid + cos(round_) * fat) + Vector3(0, 0.045 + 0.055 * v + sin(round_) * fat * 0.78, 0),
		func(u: float, v: float, _p: Vector3) -> Color:
			var c := Color("f6dfbd").lerp(Color("a65f3c"), smoothstep(0.25, 0.75, 0.5 + 0.5 * sin(v * 84.0)) * 0.72 * (1.0 - v))
			return c.lerp(Color("7c4630"), smoothstep(0.80, 1.0, v)).lerp(Color("fff3df"), 0.35 * maxf(0.0, sin(u * TAU))), true)
	m.ball(Vector3(0.088, 0.040, -0.016), Vector3(0.036, 0.034, 0.050), Color("7a4433"), 12, 8)


## A tall pointed shell on its side.
static func _turret(m: MeshKit) -> void:
	m.surf(16, 60, func(u: float, v: float) -> Vector3:
		var whorl := fposmod(v * 6.6 + u, 1.0)
		var r := (0.060 * pow(1.0 - v, 0.92) + 0.002) * (0.84 + 0.22 * sin(whorl * PI)) * smoothstep(0.0, 0.05, v)
		var a := u * TAU
		return Vector3(-0.145 + v * 0.30, 0.050 * (1.0 - v) + 0.006 + sin(a) * r, cos(a) * r + 0.012 * sin(v * 3.0)),
		func(u: float, v: float, _p: Vector3) -> Color:
			var whorl := fposmod(v * 6.6 + u, 1.0)
			return Color("fbeed6").lerp(Color("5f8f92"), smoothstep(0.62, 0.92, whorl) * 0.85).lerp(Color("c98a5c"), 0.5 * smoothstep(0.75, 1.0, v)), true)
	m.ball(Vector3(-0.128, 0.044, 0.018), Vector3(0.024, 0.030, 0.030), Color("8a5a45"), 10, 7)


## A gull's feather: white, grey towards the tip, with a nick or two.
static func _feather(m: MeshKit) -> void:
	var spine := func(t: float) -> Vector3: return Vector3(lerpf(-0.21, 0.22, t), 0.020 + 0.030 * sin(t * PI), 0.045 * sin(t * PI * 0.9))
	for side: float in [-1.0, 1.0]:
		m.surf(3, 30, func(u: float, v: float) -> Vector3:
			var t := lerpf(0.20, 1.0, v)
			var wide := (0.052 if side > 0.0 else 0.034) * pow(sin(clampf(v * 0.93 + 0.05, 0.0, 1.0) * PI), 0.55)
			for nick: Array in [[0.42, 1.0], [0.70, -1.0]]:
				if side == nick[1]:
					wide *= 1.0 - 0.75 * smoothstep(0.05, 0.0, absf(v - nick[0]))
			return spine.call(minf(t + u * 0.055, 1.0)) + Vector3(0, 0.010 * sin(u * PI) - 0.012 * u, side * wide * u),
			func(u: float, v: float, _p: Vector3) -> Color:
				return Color("fbf7ec").lerp(Color("5f7486"), smoothstep(0.45, 0.85, v + 0.12 * u)).darkened(0.06 * (0.5 + 0.5 * sin(v * 95.0))), false, false)
	m.tube([spine.call(0.0), spine.call(0.33), spine.call(0.66), spine.call(0.99)].map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0.004, 0)),
			[0.0075, 0.0065, 0.0050, 0.0025], Color("e9d9b4"), 7, 16)
