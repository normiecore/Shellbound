class_name Skins
extends RefCounted
## Finished animals, drawn beforehand and kept in look/skins/<id>.res, so that a beach full of them is there at once instead of
## being drawn while somebody waits. tools/animal_skins.gd makes them, with soft light stored in every point. Each file has
##   shapes: [{joints: [[name, hinge, number of the joint it hangs from]], points...}]   colourings of one shape share it
##   kinds: [{shape, colors}]                                                               one for each colouring
##   from: what they were made from, so that a test can tell when they are out of date.

const FOLDER := "res://look/skins/"
const SMALL := {Mesh.ARRAY_VERTEX: [Image.FORMAT_RGBF, Image.FORMAT_RGBH], Mesh.ARRAY_NORMAL: [Image.FORMAT_RGBF, Image.FORMAT_RGBH],
	Mesh.ARRAY_TEX_UV: [Image.FORMAT_RGF, Image.FORMAT_RGH], Mesh.ARRAY_TEX_UV2: [Image.FORMAT_RGF, Image.FORMAT_RGH],
	Mesh.ARRAY_COLOR: [Image.FORMAT_RGBAF, Image.FORMAT_RGBA8]}  ## How each list is held in memory, and in the file.

static var _files := {}
static var _meshes := {}


## What is stored for one animal, or {} if nothing is.
static func of(id: String) -> Dictionary:
	if not _files.has(id):
		var path := FOLDER + id + ".res"
		_files[id] = (load(path) as Resource).get_meta("d") if ResourceLoader.exists(path) else {}
	return _files[id]


## Starts fetching one from storage in the background.
static func fetch(id: String) -> void:
	if not _files.has(id) and ResourceLoader.exists(FOLDER + id + ".res"):
		ResourceLoader.load_threaded_request(FOLDER + id + ".res")


## Whether it has come. True as well if there is nothing to wait for.
static func is_here(id: String) -> bool:
	return _files.has(id) or ResourceLoader.load_threaded_get_status(FOLDER + id + ".res") != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## The mesh for one colouring. Two of a kind share it.
static func mesh(id: String, kind: int) -> ArrayMesh:
	var called := "%s:%d" % [id, kind]
	if not _meshes.has(called):
		var d := of(id)
		var look: Dictionary = d.kinds[kind]
		var held: Dictionary = d.shapes[look.shape].held
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for what: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
			arrays[what] = held[what]
		for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
			arrays[what] = _large(what, held[what]).to_vector3_array()
		for what: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[what] = _large(what, held[what]).to_vector2_array()
		var made: PackedByteArray = held[Mesh.ARRAY_CUSTOM0]
		var stuffs := PackedFloat32Array()
		stuffs.resize(made.size() * 2)
		for i in made.size():
			stuffs[i * 2] = made[i]
		arrays[Mesh.ARRAY_CUSTOM0] = stuffs
		arrays[Mesh.ARRAY_COLOR] = _large(Mesh.ARRAY_COLOR, look.colors).to_color_array()
		_meshes[called] = Figure.mesh_of(arrays)
	return _meshes[called]


## Points and the rest of a shape, small enough to store. Colours are kept apart: see small().
static func pack(arrays: Array) -> Dictionary:
	var out := {}
	for what: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
		out[what] = arrays[what]
	for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		out[what] = small(what, arrays[what].to_byte_array())
	var made := PackedByteArray()
	for i in range(0, arrays[Mesh.ARRAY_CUSTOM0].size(), 2):
		made.append(int(arrays[Mesh.ARRAY_CUSTOM0][i]))
	out[Mesh.ARRAY_CUSTOM0] = made
	return out


static func small(what: int, bytes: PackedByteArray) -> PackedByteArray:
	return _changed(bytes, SMALL[what][0], SMALL[what][1])


static func _large(what: int, bytes: PackedByteArray) -> PackedByteArray:
	return _changed(bytes, SMALL[what][1], SMALL[what][0])


static func _changed(bytes: PackedByteArray, from: Image.Format, to: Image.Format) -> PackedByteArray:
	var each := Image.create_empty(1, 1, false, from).get_data_size()
	var image := Image.create_from_data(bytes.size() / each, 1, false, from, bytes)
	image.convert(to)
	return image.get_data()


## What an animal is made from, as one short word.
static func signature(id: String) -> String:
	var all := ""
	for path: String in [Animal.FOLDER + id + ".gd", "res://look/figure.gd", "res://look/plumage.gd"]:
		all += FileAccess.get_file_as_string(path)
	return all.md5_text()
