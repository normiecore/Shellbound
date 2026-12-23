class_name Stuffs
extends RefCounted
## What things are made of: the list in look/stuffs.json and its pictures in look/tex/stuffs.png, both made by
## tools/kiln/stuffs.py. MeshKit writes the number of a stuff on each point, and the paint shader reads its picture.

static var _all: Array = []
static var _number := {}


static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://look/stuffs.json"))
		for i in _all.size():
			_number[_all[i].name] = i
	return _all


static func at(i: int) -> Dictionary:
	return all()[i]


static func number(id: String) -> int:
	if _all.is_empty():
		all()
	if not _number.has(id):
		push_error("Nothing is made of '%s'. The list is look/stuffs.json." % id)
	return _number.get(id, 0)


static var _pictures: TextureLayered


static func pictures() -> TextureLayered:
	if _pictures == null:
		_pictures = load("res://look/tex/stuffs.png")
		if OS.has_feature("editor") and RenderingServer.get_video_adapter_name().contains("llvmpipe"):
			# Drawing in software, as in the cloud: unpacking a compressed picture for every pixel would take most of the time.
			var plain: Array[Image] = []
			for i in _pictures.get_layers():
				var one := _pictures.get_layer_data(i)
				one.decompress()
				plain.append(one)
			_pictures = Texture2DArray.new()
			_pictures.create_from_images(plain)
	return _pictures


## Tells a paint about them.
static func give(paint: ShaderMaterial) -> void:
	var how := PackedVector4Array()
	var ink := PackedVector4Array()
	for each: Dictionary in all():
		how.append(Vector4(each.relief, each.pool, each.coat, each.layer))
		var c := Color(each.ink).srgb_to_linear()
		ink.append(Vector4(c.r, c.g, c.b, each.inked))
	how.resize(64)
	ink.resize(64)
	paint.set_shader_parameter("stuffs", pictures())
	paint.set_shader_parameter("stuff_how", how)
	paint.set_shader_parameter("stuff_ink", ink)


## What a part is most likely made of, for the models that don't say.
static func guess(shape: String, c: Color, glow: float, sways: bool) -> String:
	if glow > 0.3 or glow < -0.3 and glow > -1.5:
		return "smooth"  # Lamps, windows and things that glow.
	if glow <= -2.0:
		return "skin"
	var green := c.g > c.r * 1.02 and c.g > c.b * 1.12
	var grey := absf(c.r - c.g) < 0.07 and absf(c.g - c.b) < 0.09
	var brown := c.r > c.g and c.g > c.b and c.r - c.b > 0.12 and c.s < 0.72 and c.v < 0.86
	match shape:
		"blade":
			return "leaf" if green or c.s > 0.35 and c.h > 0.09 and c.h < 0.2 else "petal"
		"sheet":
			if green and sways:
				return "leaf"
			return "cloth" if not green else "clay"
		"box", "quad":
			return "wood" if brown else ("stone" if grey and c.v < 0.85 and c.v > 0.4 else "clay")
		_:
			if brown and c.v < 0.45:
				return "soil"
			if brown:
				return "wood"
			if grey and c.v > 0.4 and c.v < 0.82:
				return "stone"
			if green and sways:
				return "leaf_clump"
	return "clay"
