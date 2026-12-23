class_name HeadModels
extends RefCounted
## Heads: the face, and the hair people can choose. Everything is drawn once in the usual colours, where it sits on a person
## at rest, and repainted for another skin or shade of hair, so each keeps its rounded shape and stored light.
## What somebody looks like is a small dictionary: {skin, hair, shade, eyes, extras: []}. Anything missing or unknown is as usual.

const SKIN := Color("ecbd98")
const HAIR := Color("5a3b33")
const MIDDLE := Vector3(0, 1.24, 0)
const EYE := Vector3(0.115, 1.25, 0.272)

const SKINS := ["ecbd98", "f7d9c0", "f2cda4", "dca67a", "c68a5e", "a56c46", "80523a", "5c3a2b"]
const SHADES := {"chestnut": "5a3b33", "black": "2f2831", "brown": "77492f", "auburn": "a04b2c", "sand": "d6a862", "silver": "cbc6be",
	"sea": "3f8a86", "coral": "dc7562", "plum": "7a4a80"}
const EYES := {"dark": "2b2430", "brown": "6b4028", "green": "3f7a52", "blue": "3a6fa8", "grey": "6d7886"}
const STYLES := ["bob"]
const EXTRAS := ["freckles", "glasses"]
const USUAL := {"skin": 0, "hair": "bob", "shade": "chestnut", "eyes": "dark", "extras": []}

static var _made := {}


## The colour of somebody's skin, for their arms and hands too.
static func skin(looks: Dictionary) -> Color:
	var i: Variant = looks.get("skin", 0)
	return Color(SKINS[clampi(int(i), 0, SKINS.size() - 1)] if i is int or i is float else SKINS[0])


static func hair_color(looks: Dictionary) -> Color:
	return Color(SHADES.get(looks.get("shade", "chestnut"), SHADES.chestnut))


## A head as a list of [mesh, joint], for PersonModel. Under a hat the hair on top is left out.
static func parts(looks: Dictionary, rosy := false) -> Array:
	var of := skin(looks)
	var hair := hair_color(looks)
	var style: String = looks.hair if looks.get("hair", "") in STYLES else "bob"
	var out := [
		[tinted("face", _face, SKIN, of), "head"],
		[tinted("hair:" + style, _hair.bind(style), HAIR, hair), "head"],
		[tinted("eyes", _eyes, Color(EYES.dark), Color(EYES.get(looks.get("eyes", "dark"), EYES.dark))), "eyes"],
		[drawn("shut", _shut), "shut"],
		[tinted("brows", _brows, HAIR, hair.darkened(0.12)), "brows"],
		[drawn("smile", _smile), "smile"],
		[drawn("mouth", _mouth), "mouth"],
	]
	for part: String in ["top", "tail"]:
		var m := tinted("%s:%s" % [part, style], _hair_more.bind(style, part), HAIR, hair)
		if m.get_surface_count() > 0:
			out.append([m, part])
	var extras: Variant = looks.get("extras", [])
	for id: String in EXTRAS:
		if extras is Array and id in extras:
			out.append([drawn("extra:" + id, _extra.bind(id)), "head"])
	if rosy:
		out.append([ClothesModels.cheeks(), "head"])
	return out


static func drawn(key: String, draw: Callable) -> Mesh:
	if not _made.has(key):
		var m := MeshKit.new(9)
		m.glow = -2.62  # Keeps faces out of deep shade.
		draw.call(m)
		_made[key] = m.mesh()
	return _made[key]


static func tinted(key: String, draw: Callable, from: Color, to: Color) -> Mesh:
	var plain := drawn(key, draw)
	if from.is_equal_approx(to) or plain.get_surface_count() == 0:
		return plain
	var full := key + "/" + to.to_html(false)
	if not _made.has(full):
		_made[full] = ClothesModels._repaint(plain, from, to)
	return _made[full]


## Everything a build needs an improved copy of. For tests/collect.gd.
static func make_all() -> void:
	parts(USUAL)
	for style: String in STYLES:
		parts({"hair": style, "extras": EXTRAS})


# --- The face -----------------------------------------------------------------------------------------------------


static func _face(m: MeshKit) -> void:
	# A little wider at the cheeks than at the brow, with a small chin.
	m.surf(20, 14, func(u: float, v: float) -> Vector3:
		var d := Vector3(sin(v * PI) * cos(u * TAU), cos(v * PI), sin(v * PI) * sin(u * TAU))
		var wide := 1.0 + 0.035 * exp(-pow((d.y + 0.25) / 0.35, 2.0)) - 0.05 * smoothstep(-0.55, -1.0, d.y)
		return MIDDLE + Vector3(d.x * 0.315 * wide, d.y * 0.30, d.z * 0.29 * wide), SKIN, true)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.312, 1.205, -0.005), Vector3(0.040, 0.060, 0.042), SKIN, 9, 7)
		m.ball(Vector3(s * 0.19, 1.165, 0.232), Vector3(0.050, 0.030, 0.02), Color("ea8c74"), 9, 6)
	m.ball(Vector3(0, 1.200, 0.294), Vector3(0.022, 0.016, 0.016), SKIN.darkened(0.06), 8, 5)


static func _eyes(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * EYE.x, EYE.y, EYE.z), Vector3(0.038, 0.054, 0.022), Color("2b2430"), 11, 8)
		m.ball(Vector3(s * EYE.x - 0.012, EYE.y + 0.022, EYE.z + 0.020), 0.0125, Color(1.3, 1.3, 1.25), 6, 4)
		m.ball(Vector3(s * EYE.x + 0.013, EYE.y - 0.022, EYE.z + 0.019), 0.0065, Color(1.1, 1.1, 1.1), 5, 3)


## Closed eyes, as two small arches. Turned over they are asleep.
static func _shut(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * EYE.x - 0.042, EYE.y - 0.012, EYE.z + 0.004), Vector3(s * EYE.x, EYE.y + 0.018, EYE.z + 0.014), Vector3(s * EYE.x + 0.042, EYE.y - 0.012, EYE.z + 0.002)],
				[0.008, 0.012, 0.008], Color("2b2430"), 6, 6)


static func _brows(m: MeshKit) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([Vector3(s * 0.075, 1.338, 0.274), Vector3(s * 0.115, 1.348, 0.264), Vector3(s * 0.155, 1.336, 0.246)], [0.008, 0.012, 0.007], HAIR, 5, 5)


static func _smile(m: MeshKit) -> void:
	m.tube([Vector3(-0.045, 1.155, 0.285), Vector3(0, 1.137, 0.293), Vector3(0.045, 1.155, 0.285)], [0.009, 0.012, 0.009], Color("8f3f38"), 6, 6)


## An open mouth, for laughing, eating and talking.
static func _mouth(m: MeshKit) -> void:
	m.ball(Vector3(0, 1.142, 0.279), Vector3(0.042, 0.036, 0.018), Color("7a2f30"), 11, 7)
	m.ball(Vector3(0, 1.124, 0.287), Vector3(0.026, 0.015, 0.012), Color("e27d6e"), 8, 5)


static func _extra(m: MeshKit, id: String) -> void:
	match id:
		"freckles":
			for s: float in [-1.0, 1.0]:
				for p: Vector2 in [Vector2(0.085, 1.196), Vector2(0.115, 1.182), Vector2(0.142, 1.200), Vector2(0.165, 1.186), Vector2(0.128, 1.206)]:
					m.ball(Vector3(s * p.x, p.y, 0.288 - 0.9 * p.x * p.x), Vector3(0.0065, 0.0065, 0.004), Color("a8613f"), 5, 3)
		"glasses":
			var brass := Color("d9ab4a")
			for s: float in [-1.0, 1.0]:
				var ring := []
				var thick := []
				for i in 13:
					var a := i * TAU / 12.0
					ring.append(Vector3(s * 0.115 + cos(a) * 0.080, 1.240 + sin(a) * 0.080, 0.314 - 0.03 * absf(cos(a) * s + 0.4)))
					thick.append(0.0095)
				m.tube(ring, thick, brass, 5, 24)
				m.tube([Vector3(s * 0.195, 1.25, 0.285), Vector3(s * 0.285, 1.245, 0.15), Vector3(s * 0.318, 1.225, 0.02)], [0.008, 0.008, 0.008], brass, 5, 6)
			m.tube([Vector3(-0.037, 1.250, 0.303), Vector3(0, 1.262, 0.310), Vector3(0.037, 1.250, 0.303)], [0.008, 0.008, 0.008], brass, 5, 4)


# --- Hair ---------------------------------------------------------------------------------------------------------


static func _fringe(m: MeshKit) -> void:
	for i in 5:
		m.ball(Vector3((i - 2) * 0.115, 1.435 - 0.024 * absf(i - 2), 0.215 - 0.03 * absf(i - 2)), Vector3(0.085, 0.07, 0.06), HAIR, 8, 6)


## What is always there.
static func _hair(m: MeshKit, style: String) -> void:
	match style:
		_:
			m.ball(Vector3(0, 1.30, -0.075), Vector3(0.35, 0.33, 0.30), HAIR, 16, 11)
			_fringe(m)
			for s: float in [-1.0, 1.0]:
				m.ball(Vector3(s * 0.30, 1.13, 0.0), Vector3(0.09, 0.15, 0.09), HAIR, 8, 6)


## "top" is what a hat hides, and "tail" is what swings.
static func _hair_more(_m: MeshKit, _style: String, _part: String) -> void:
	pass
