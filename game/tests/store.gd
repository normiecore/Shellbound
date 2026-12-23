extends SceneTree
## Puts baked models into look/better/, one file each. Run with -- IN_FILE, which tools/bake.py makes.

const SLOTS := {"vertex": [Mesh.ARRAY_VERTEX, "to_vector3_array"], "normal": [Mesh.ARRAY_NORMAL, "to_vector3_array"], "color": [Mesh.ARRAY_COLOR, "to_color_array"],
	"uv": [Mesh.ARRAY_TEX_UV, "to_vector2_array"], "uv2": [Mesh.ARRAY_TEX_UV2, "to_vector2_array"], "custom0": [Mesh.ARRAY_CUSTOM0, "to_float32_array"],
	"custom1": [Mesh.ARRAY_CUSTOM1, "to_float32_array"], "index": [Mesh.ARRAY_INDEX, "to_int32_array"]}


func _initialize() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ)
	f.get_buffer(8)
	var count := f.get_32()
	for i in count:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var facts := {}
		var simpler := {}
		var shade := PackedInt32Array()
		for n in f.get_32():
			var named := f.get_buffer(f.get_8()).get_string_from_ascii()
			var kind := char(f.get_8())
			var across := f.get_32()
			var rows := f.get_32()
			var bytes := f.get_buffer(rows if kind == "j" else rows * across * 4)
			if kind == "j":
				facts[named] = JSON.parse_string(bytes.get_string_from_utf8())
			elif named.begins_with("simpler "):
				simpler[named.substr(8).to_float()] = bytes.to_int32_array()
			elif named == "shade":
				shade = bytes.to_int32_array()
			elif named == "sign":
				facts.sign = bytes.to_float32_array()
			else:
				arrays[SLOTS[named][0]] = Callable.create(bytes, SLOTS[named][1]).call()
		Better.keep(facts.file, arrays, simpler, facts.get("sign", PackedFloat32Array()), shade)
	print("%d models stored" % count)
	quit()
