extends SceneTree
## Carries the improved models out to tools/spares.py, and the spare copies it makes of them back into look/spares/.
## scripts/improve-meshes.sh runs it last. Run with -- out FILE [all], then with -- in FILE.

const WIDEST := 100.0  ## Metres. Land and sky do without.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(Better.SPARES)
	if args[0] == "out":
		_out(args[1], "all" in args)
	else:
		_in(args[1])
	quit()


func _out(to: String, all: bool) -> void:
	var wanted := {}
	for file in ResourceLoader.list_directory(Better.FOLDER):
		wanted[file] = true
	for file in ResourceLoader.list_directory(Better.SPARES):
		if not wanted.has(file) or all or load(Better.SPARES.path_join(file)).get_meta("size") != load(Better.FOLDER.path_join(file)).get_meta("size"):
			DirAccess.remove_absolute(Better.SPARES.path_join(file))
	var models := []
	for file: String in wanted:
		if FileAccess.file_exists(Better.SPARES.path_join(file)):
			continue
		var kept := load(Better.FOLDER.path_join(file)) as Resource
		var parts := Better.read(kept, false)
		var box := AABB(parts[0][Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
		for at: Vector3 in parts[0][Mesh.ARRAY_VERTEX]:
			box = box.expand(at)
		if box.get_longest_axis_size() <= WIDEST:
			models.append([file, kept.get_meta("size"), parts])
	var f := FileAccess.open(to, FileAccess.WRITE)
	f.store_buffer("MODELS2\n".to_ascii_buffer())
	f.store_32(models.size())
	for each: Array in models:
		var a: Array = each[2][0]
		var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var rows := {"vertex": [3, a[Mesh.ARRAY_VERTEX]], "normal": [3, a[Mesh.ARRAY_NORMAL]], "color": [4, colors], "uv2": [2, a[Mesh.ARRAY_TEX_UV2]]}
		for more: Array in [["uv", 2, Mesh.ARRAY_TEX_UV], ["custom0", 2, Mesh.ARRAY_CUSTOM0], ["custom1", 2, Mesh.ARRAY_CUSTOM1]]:
			if a[more[2]] != null:
				rows[more[0]] = [more[1], a[more[2]]]
		var whole := {"index": a[Mesh.ARRAY_INDEX]}
		for off: float in each[2][1]:
			whole["simpler %f" % off] = each[2][1][off]
		var facts := {"file": each[0], "size": each[1]}
		f.store_32(rows.size() + whole.size() + facts.size())
		for name: String in rows:
			_head(f, name, "f", rows[name][0], colors.size(), rows[name][1].to_byte_array())
		for name: String in whole:
			_head(f, name, "i", 1, whole[name].size(), whole[name].to_byte_array())
		for name: String in facts:
			var text := JSON.stringify(facts[name]).to_utf8_buffer()
			_head(f, name, "j", 0, text.size(), text)
	print("%d models have no spare copies" % models.size())


func _head(f: FileAccess, name: String, kind: String, across: int, rows: int, bytes: PackedByteArray) -> void:
	f.store_8(name.length())
	f.store_buffer(name.to_ascii_buffer())
	f.store_8(kind.unicode_at(0))
	f.store_32(across)
	f.store_32(rows)
	f.store_buffer(bytes)


func _in(from: String) -> void:
	var f := FileAccess.open(from, FileAccess.READ)
	f.get_buffer(8)
	var count := f.get_32()
	for i in count:
		var out := Resource.new()
		var copies := {}
		var file := ""
		for n in f.get_32():
			var named := f.get_buffer(f.get_8()).get_string_from_ascii()
			var kind := char(f.get_8())
			var across := f.get_32()
			var rows := f.get_32()
			var bytes := f.get_buffer(rows if kind == "j" else rows * across * 4)
			if named == "file":
				file = JSON.parse_string(bytes.get_string_from_utf8())
			elif named == "size":
				out.set_meta("size", int(JSON.parse_string(bytes.get_string_from_utf8())))
			else:
				copies[named.to_float()] = bytes.to_int32_array()
		out.set_meta("copies", copies)  # Without any, it still says that there are none to be had.
		ResourceSaver.save(out, Better.SPARES.path_join(file), ResourceSaver.FLAG_COMPRESS)
	print("%d models have spare copies stored" % count)
