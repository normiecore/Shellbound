class_name CrabScarf
extends Node3D
## The scarf on the crab: wound round the feet of its two eye stalks, one end hanging down beside its face and in time a
## tail that lies back over the rim of the shell. It hangs from the crab's head and is worked out from the head it finds
## there, by feeling with rays where the head, the stalks and the shell are, so another crab gets one that fits as well.
## Everything is in the head's own space. Built only when it has changed. While it is worn it is one drawing.

const WIDE := 0.58  ## Across the band.
const THICK := 0.085  ## Half of it.
const STITCH := 0.050  ## One row of stitches along it.
const LOOSE := 0.17  ## How much further out each turn lies.
const OFF := 0.11  ## How far the middle of the band stays from what it lies on.
const STAGES := [0, 60, 150, 270]  ## Rows for one turn, two and three, and for the tail to begin.
const TAIL_ROWS := 260.0
const TAIL := 6.6
const END := Vector2(1.0, 2.1)  ## How far an end hangs down, at first and at most.
const AROUND := 10
const FOOT := 0.75  ## Below this the turns do not give way.

static var _paint: ShaderMaterial

var rows_shown := 0
var length := 0.0
var middle := Vector3.ZERO  ## Of the turns, for whoever looks at it.
var way := PackedVector3Array()  ## Where it goes, from one end to the other.
var _crab: CrabModel
var _head: Node3D
var _look: Look
var _shape := MeshInstance3D.new()
var _solid: TriangleMesh
var _shell: TriangleMesh
var _stalks := [Vector3.ZERO, Vector3.ZERO]
var _top := 0.0  ## The upper edge of the highest turn.
var _rest := Vector3.ZERO  ## Where the head is on the body when it is not drawn in.
var _lamps := PackedVector4Array()
var _swing := Vector3.ZERO
var _speed := Vector3.ZERO
var _was := Vector3.INF
var _squash := 1.0


## The paint of everything else, with stitches in it. The picture `yarn` says the colour of each stitch; across it are the
## stitches of a row, and the other way the rows.
static func paint(look: Look) -> ShaderMaterial:
	if _paint:
		return _paint
	var code := look.paint.shader.code
	for change: Array in [
		["instance uniform float ghost = 0.0;", "instance uniform float ghost = 0.0;\nuniform sampler2D yarn : filter_nearest, repeat_disable;\nuniform float rows = 1.0;\nuniform float wound = 1.0;\nuniform float squash = 1.0;\nuniform vec3 pulled;\n#define FOOT 0.75\nuniform vec3 swing;\nvarying vec3 knit_n;\nvarying vec3 object_pos;\nvarying vec3 sway_;\nvarying vec2 st;\n" + KNIT],
		["	extra = UV2;", "	extra = UV2;\n	object_pos = VERTEX;\n	st = vec2(UV.x * 13.0, UV.y);\n	sway_ = COLOR.rgb;\n	VERTEX.y = mix(FOOT + (VERTEX.y - FOOT) * squash, VERTEX.y, sway_.r);\n	VERTEX += swing * sway_.g - pulled * sway_.r;"],
		["	base = paint_.rgb;", WORK],
		["vec3 n = normalize(world_normal);", "vec3 n = normalize(knit_n);"],
		["float coat = how.z * (1.0 - 0.5 * leaf) * (1.0 - fill * 0.8);", "float coat = 0.10;"],
		["vec4 h = texture(stuffs, vec3(at, how.w));", "vec4 h = vec4(0.502, 0.502, 0.5, 0.0);"],
		["float leaf = step(0.0001, extra.x) * (1.0 - step(0.5, bend));", "float leaf = 0.0;"],
	]:
		if not code.contains(change[0]):
			push_warning("The paint has changed, so the scarf is painted plainly: " + change[0])
			return look.paint
		code = code.replace(change[0], change[1])
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = code
	Stuffs.give(_paint)
	return _paint


## Every stitch is a V of two fat strands. Which row a point belongs to depends on how far it is from the middle of its V.
const KNIT := "
float strand(vec2 p) {
	float a = abs(fract(p.x) - 0.5) * 2.0;
	float f = fract(p.y - a * 0.85);
	float c = 1.0 - (2.0 * a - 1.0) * (2.0 * a - 1.0);
	float g = 1.0 - (2.0 * f - 1.0) * (2.0 * f - 1.0);
	return sqrt(max(c, 0.0)) * pow(max(g, 0.0), 0.3);
}
"
const WORK := "	if (UV.y > wound * rows) discard;
	vec2 cell = vec2(floor(st.x), floor(st.y - abs(fract(st.x) - 0.5) * 1.7));
	vec3 wool = texture(yarn, (vec2(clamp(cell.x, 0.0, 12.0), clamp(cell.y, 0.0, rows - 1.0)) + 0.5) / vec2(13.0, rows)).rgb;
	wool = lin(wool);
	wool = max(mix(vec3(dot(wool, vec3(0.3, 0.59, 0.11))), wool, 1.22), vec3(0.0)) * 0.80;
	vec2 q = sway_.b > 0.5 ? vec2(st.x, 0.5) : st;
	vec2 step1 = dFdx(q);
	vec2 step2 = dFdy(q);
	float near = smoothstep(1.0, 0.35, max(length(step1), length(step2)));
	float h = strand(q);
	base = wool * mix(0.78, mix(0.34, 1.06, smoothstep(0.1, 0.85, h)), near);
	vec3 at_x = dFdx(world_pos);
	vec3 at_y = dFdy(world_pos);
	vec3 n0 = normalize(world_normal);
	vec3 r1 = cross(at_y, n0);
	vec3 r2 = cross(n0, at_x);
	float det = dot(at_x, r1);
	vec3 slope = sign(det) * ((strand(q + step1) - h) * r1 + (strand(q + step2) - h) * r2);
	knit_n = normalize(abs(det) * n0 - slope * 0.036 * near);"


func build(look: Look, crab: CrabModel) -> void:
	_look = look
	_crab = crab
	_head = _head_of(crab)
	if _head == null:
		return
	_head.add_child(self)
	add_child(_shape)
	_shape.material_override = paint(look)
	_shape.visible = false
	_feel()


## The part of the crab its eyes grow from.
static func _head_of(crab: CrabModel) -> Node3D:
	for each: Node in crab.find_children("*", "Node3D", true, false):
		if not each is MeshInstance3D and (each as Node3D).global_position.distance_to(crab.eye(0)) < 0.001:
			return each.get_parent() as Node3D
	return null


## Finds what it has to lie on.
func _feel() -> void:
	var biggest := 0.0
	var parts := _head.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)
	var skull: MeshInstance3D = null
	for part: MeshInstance3D in parts:
		var size := part.get_aabb().size
		if size.x * size.z > biggest:
			biggest = size.x * size.z
			skull = part
	_solid = skull.mesh.generate_triangle_mesh()
	for i in 2:
		var eye := _head.to_local(_crab.eye(i))
		_stalks[i] = Vector3(eye.x * 0.85, 0, eye.z)
		var near := 0.5
		for part: MeshInstance3D in parts:  # The stalk under this eye, if it is a part of its own.
			var gap := Vector2(part.position.x - eye.x, part.position.z - eye.z).length()
			if part != skull and gap < near:
				near = gap
				_stalks[i] = Vector3(part.position.x, 0, part.position.z)
	if _stalks[0].x < _stalks[1].x:
		_stalks.reverse()  # The first is the one at x above 0.
	var body := _head.get_parent()
	biggest = 0.0
	for part: Node in body.get_children():
		if part is MeshInstance3D and (part as MeshInstance3D).get_aabb().get_volume() > biggest:
			biggest = (part as MeshInstance3D).get_aabb().get_volume()
			_shell = (part as MeshInstance3D).mesh.generate_triangle_mesh()
	_rest = _head.position


# --- Where it goes ----------------------------------------------------------------------------------------------------


## The height of the head under a point.
func _under(x: float, z: float) -> float:
	var hit := _solid.intersect_ray(Vector3(x, 1.9, z), Vector3.DOWN)
	return hit.position.y if not hit.is_empty() else 0.0


## How far the head reaches out at this height, going this way from its middle.
func _reach(way_out: Vector3, y: float) -> float:
	var hit := _solid.intersect_ray(Vector3(way_out.x * 6.0, y, way_out.z * 6.0), -way_out)
	return Vector2(hit.position.x, hit.position.z).length() if not hit.is_empty() else 0.0


## Round both stalks: from the side at x above 0 by way of the back. `out` is how far from the stalks.
func _ring(turn: float, out: float) -> Vector3:
	var a := turn * TAU
	var half := absf(_stalks[0].x - _stalks[1].x) * 0.5
	var c: Vector3 = (_stalks[0] + _stalks[1]) * 0.5
	return c + Vector3(half * clampf(cos(a) * 1.7, -1.0, 1.0) + cos(a) * out, 0, -sin(a) * out)


## The turns: points with the way out from the stalks at each.
func _turns(count: float, tail: bool) -> Array:
	var many := roundi(count * 44.0)
	var feet := PackedFloat32Array()
	for i in many + 1:
		var turn := count * i / many
		var out := 0.27 + 0.10 + OFF + LOOSE * turn
		var most := -1.0
		for d: float in [-0.17, 0.0, 0.17]:
			for along: float in [-0.035, 0.0, 0.035]:
				var p := _ring(turn + along, out + d)
				most = maxf(most, _under(p.x, p.z))
		if turn > 0.6:  # Over the end that comes up from below.
			var near := absf(wrapf(turn, -0.5, 0.5))
			most += 0.20 * smoothstep(0.16, 0.05, near)
		if tail:  # On its way up to the rim.
			most += 0.35 * smoothstep(count - 0.22, count, turn)
		feet.append(most)
	for pass_ in 3:
		var before := feet.duplicate()
		for i in many + 1:
			feet[i] = lerpf(before[i], (before[maxi(i - 1, 0)] + before[mini(i + 1, many)] + maxf(before[maxi(i - 2, 0)], before[mini(i + 2, many)])) / 3.0, 0.8)
	var out_ := []
	for i in many + 1:
		var turn := count * i / many
		var out := 0.27 + 0.10 + OFF + LOOSE * turn
		var p := _ring(turn, out)
		var flat := (_ring(turn, out + 0.1) - _ring(turn, out)).normalized()
		p.y = feet[i] + WIDE * 0.5 + 0.03 + 0.17 * maxf(0.0, count - 1.0 - turn) + 0.025 * sin(turn * 17.0)
		out_.append([p, (flat + Vector3(0, 0.12, 0)).normalized()])
	return out_


## An end that hangs down beside the face, from its tip up to where the turns begin. `s` is the side.
func _hanging(s: float, from: Vector3, far: float) -> Array:
	var c: Vector3 = (_stalks[0] + _stalks[1]) * 0.5
	var out := []
	var spots := [Vector3(from.x * s, from.y, from.z), Vector3(1.50, from.y - 0.13, c.z + 0.02), Vector3(1.68, 0.52, c.z + 0.18), Vector3(1.73, 0.16, c.z + 0.42)]
	for i in range(1, 9):
		spots.append(Vector3(1.73 - 0.05 * i / 8.0, 0.16 - far * i / 8.0, c.z + 0.42 + 0.16 * smoothstep(0.0, 0.5, i / 8.0)))
	var most := 0.0
	for i in spots.size():
		var p: Vector3 = spots[i]
		p.x *= s
		var flat := Vector3(p.x, 0, p.z).normalized()
		if i > 0 and p.y < 0.75:  # Never into the head, and once clear of it straight down.
			most = maxf(most, _reach(flat, p.y) + OFF + 0.03)
			var r := maxf(Vector2(p.x, p.z).length(), most)
			p = Vector3(flat.x * r, p.y, flat.z * r)
		var n := flat
		if i == 0:
			n = Vector3(s, 0.12, 0).normalized()
		out.append([p, n])
	out.reverse()
	return out


## The tail: from the back of the turns over the rim of the shell and along its shoulder.
func _tail(from: Vector3, far: float) -> Array:
	var out := []
	var to_head := -_rest
	var spots := []
	var tip := Vector3(-1, 1.35, 0).normalized()
	for i in 48:
		var z := 0.0 - i * 0.16
		var start := Vector3(-2.35 - 0.5 * smoothstep(0.0, 10.0, float(i)), 1.75, z) - to_head
		var hit := _shell.intersect_ray(start + tip * 4.0, -tip)
		if not hit.is_empty() and hit.position.y + to_head.y > _top * 0.75:  # The upper half of the rim, not what lies below it.
			var before := smoothstep(-1.0, -0.2, z)  # In front of the rim it lies on what faces forwards.
			spots.append([hit.position + to_head + tip * (OFF + 0.13 + 0.12 * before) + Vector3(0, 0, 0.28 * before), (tip + Vector3(0, 0, 0.9 * before)).normalized()])
	if spots.is_empty():
		return []
	for i in range(1, 4):  # Slung across the gap between.
		var k := i / 4.0
		out.append([from.lerp(spots[0][0], k) + Vector3(0, 0.32 * sin(k * PI), 0), Vector3(-0.35, 1, 0.1).normalized().lerp(tip, k)])
	out.append_array(spots)
	var gone := 0.0
	for i in range(1, out.size()):
		gone += out[i][0].distance_to(out[i - 1][0])
		if gone > far + 1.4:
			return out.slice(0, i + 1)
	return out


## Lays it out for that many rows.
func _lay(rows: int) -> Array:
	var stage := 0
	while stage + 1 < STAGES.size() and rows >= STAGES[stage + 1]:
		stage += 1
	var since := rows - int(STAGES[stage])
	var k := clampf(float(since) / (float(STAGES[stage + 1] - STAGES[stage]) if stage < 3 else TAIL_ROWS), 0.0, 1.0)
	var ends := lerpf(END.x, END.y, k) if stage < 3 else END.y
	var count := float(mini(stage, 2)) + (1.5 if stage < 3 else 1.32)
	var turns := _turns(count, stage == 3)
	_top = 0.0
	middle = Vector3.ZERO
	for each: Array in turns:
		_top = maxf(_top, each[0].y + WIDE * 0.5)
		middle += each[0] / turns.size()
	var out := _hanging(1.0, turns[0][0], ends)
	out.pop_back()
	out.append_array(turns)
	if stage < 3:
		var other := _hanging(-1.0, turns[-1][0], ends * 0.86)
		other.reverse()
		out.append_array(other.slice(1))
	else:
		out.append_array(_tail(turns[-1][0], lerpf(0.4, TAIL, k)))
	return out


# --- The knitting -----------------------------------------------------------------------------------------------------


## Shows the scarf for these runs of [wool, rows]. Nothing at all takes it off.
func show_rows(runs: Array) -> void:
	var rows := 0
	for run: Array in runs:
		rows += int(run[1])
	if _head == null:
		return
	rows_shown = rows
	_shape.visible = rows > 0
	if rows == 0:
		return
	var spots := _even(_lay(rows))
	length = spots[-1][2]
	way.clear()
	for each: Array in spots:
		way.append(each[0])
	var long := maxi(1, roundi(length / STITCH))
	_shape.mesh = _knit(spots, long)
	var mat := _shape.material_override as ShaderMaterial
	mat.set_shader_parameter("yarn", ImageTexture.create_from_image(_picture(runs, rows, long)))
	mat.set_shader_parameter("rows", float(long))
	mat.set_shader_parameter("wound", 2.0)


## The same way in even steps, softened: [point, way out, metres from the start].
func _even(spots: Array) -> Array:
	for pass_ in 2:
		var before := spots.duplicate()
		for i in range(1, spots.size() - 1):
			spots[i] = [(before[i - 1][0] + before[i][0] * 2.0 + before[i + 1][0]) * 0.25, (before[i - 1][1] + before[i][1] * 2.0 + before[i + 1][1]).normalized()]
	var far := PackedFloat32Array([0.0])
	for i in range(1, spots.size()):
		far.append(far[-1] + spots[i][0].distance_to(spots[i - 1][0]))
	var steps := clampi(roundi(far[-1] / 0.16), 40, 220)
	var out := []
	var i := 0
	for q in steps + 1:
		var d := far[-1] * q / steps
		while i < spots.size() - 2 and far[i + 1] < d:
			i += 1
		var t := clampf((d - far[i]) / maxf(far[i + 1] - far[i], 0.0001), 0.0, 1.0)
		var a: Vector3 = spots[i][0]
		var b: Vector3 = spots[i + 1][0]
		var p := a.cubic_interpolate(b, spots[maxi(i - 1, 0)][0], spots[mini(i + 2, spots.size() - 1)][0], t)
		out.append([p, (spots[i][1] as Vector3).slerp(spots[i + 1][1], t).normalized(), d])
	return out


## Which wool each stitch that can be seen is made of. There are more or fewer of them than were knitted, so stripes keep
## their share of the length and the small patterns are drawn at their own size where their rows are.
func _picture(runs: Array, rows: int, long: int) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(long * KnittingModels.ACROSS * 3)
	var run := 0
	var end := int(runs[0][1])
	var k := 0
	for y in long:
		var row := mini(rows - 1, int((y + 0.5) * rows / long))
		while row >= end and run < runs.size() - 1:
			run += 1
			end += int(runs[run][1])
		var wool: String = runs[run][0]
		var main := KnittingModels.colour(wool)
		var second := KnittingModels.colour(KnittingModels.other(wool))
		var band := KnittingModels.band(row)
		var from := 0
		var tall := 0
		if not band.is_empty():
			from = ceili(float(row - int(band[1])) * long / rows)
			tall = band[0].size()
		for i in KnittingModels.ACROSS:
			var c := main
			if tall > 0 and rows < long * 2:
				var up := (y - from) % (tall + (2 if tall != 4 else 0))
				if up >= 0 and up < tall and band[0][tall - 1 - up if tall == 7 else up][i] == "X":
					c = second
			bytes[k] = c.r8
			bytes[k + 1] = c.g8
			bytes[k + 2] = c.b8
			k += 3
	return Image.create_from_data(KnittingModels.ACROSS, long, false, Image.FORMAT_RGB8, bytes)


func _knit(spots: Array, long: int) -> ArrayMesh:
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var tris := PackedInt32Array()
	var total: float = spots[-1][2]
	var lies: bool = spots[-1][0].z < -1.5  # The far end is the tail on the shell.
	for q in spots.size():
		var at: Vector3 = spots[q][0]
		var ahead: Vector3 = (spots[mini(q + 1, spots.size() - 1)][0] - spots[maxi(q - 1, 0)][0]).normalized()
		var out: Vector3 = spots[q][1]
		out = (out - ahead * out.dot(ahead)).normalized()
		var side := ahead.cross(out)
		var d: float = spots[q][2]
		var pull := smoothstep(0.35, -0.35, at.z) if lies else 0.0
		var hang := smoothstep(0.75, -1.2, at.y) if pull == 0.0 else 0.0
		var plump := 1.0 + 0.03 * sin(d * 9.0)
		for i in AROUND + 1:
			var a := i * TAU / AROUND
			var x := cos(a)
			var y := sin(a)
			var bulge := signf(y) * pow(absf(y), 0.75)
			p.append(at + side * x * WIDE * 0.5 * plump + out * bulge * THICK)
			n.append((side * x * THICK * 1.6 + out * y * WIDE * 0.5).normalized())
			c.append(Color(pull, hang * hang, 0.0, lerpf(0.72, 1.0, clampf(y * 0.5 + 0.5 + hang * 0.3, 0.0, 1.0))))
			uv.append(Vector2(0.5 - 0.5 * x, d / total * long))
			uv2.append(Vector2(0.0, -1.75))
			if q > 0 and i > 0:
				var k := p.size() - 1
				var w := AROUND + 1
				tris.append_array([k, k - 1, k - w, k - 1, k - w - 1, k - w])
	for end in 2:
		var q := 0 if end == 0 else spots.size() - 1
		var next := 1 if end == 0 else q - 1
		var at: Vector3 = spots[q][0]
		var ahead: Vector3 = (at - spots[next][0]).normalized()
		var out: Vector3 = spots[q][1]
		out = (out - ahead * out.dot(ahead)).normalized()
		var side := ahead.cross(out)
		var tail: bool = end == 1 and lies
		for i in 6:
			var x := (i - 2.5) / 2.5
			var root := at + side * x * WIDE * 0.42 - ahead * 0.04
			var splay := side * x * 0.08 + out * 0.025 * (i % 2)
			for ring in 5:
				var t := ring / 4.0
				var r: float = [0.03, 0.075, 0.055, 0.075, 0.015][ring]
				var m := root + ahead * (0.02 + 0.42 * t) + splay * t
				for j in 6:
					var a := j * TAU / 5.0
					var way_out := side * cos(a) + out * sin(a)
					p.append(m + way_out * r)
					n.append((way_out + ahead * (0.6 if ring == 4 else 0.0)).normalized())
					c.append(Color(1.0 if tail else 0.0, 0.0 if tail else 1.0 + 0.5 * t, 1.0, lerpf(0.7, 1.0, t)))
					uv.append(Vector2(float(i) / 5.0 * 0.9 + 0.04 + j * 0.02, 0.5 if end == 0 else long - 0.5))
					uv2.append(Vector2(0.0 if tail else 0.02 * t, -1.75))
					if ring > 0 and j > 0:
						var k := p.size() - 1
						tris.append_array([k, k - 6, k - 1, k - 1, k - 6, k - 7])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


# --- Every frame ------------------------------------------------------------------------------------------------------


func is_worn() -> bool:
	return _shape.visible


func triangles() -> int:
	return _shape.mesh.surface_get_array_index_len(0) / 3 if _shape.mesh else 0


## How much of it has been wound on so far, from 0 to 1. For the first time it gets it.
func wind(amount: float) -> void:
	(_shape.material_override as ShaderMaterial).set_shader_parameter("wound", amount if amount < 1.0 else 2.0)


## The point it has been wound to, in the world.
func wound_to(amount: float) -> Vector3:
	return to_global(way[clampi(roundi(amount * (way.size() - 1)), 0, way.size() - 1)]) if way.size() else _head.global_position


## Where a point of its way is just now, in the head's space, as the shader has it.
func now(i: int) -> Vector3:
	var p := way[i]
	return p if p.z < -0.35 else Vector3(p.x, FOOT + (p.y - FOOT) * _squash, p.z)


func step(dt: float, still: bool) -> void:
	if not _shape.visible or dt <= 0.0:
		return
	var mat := _shape.material_override as ShaderMaterial
	if _look._lamps_sent != _lamps:
		_lamps = _look._lamps_sent
		mat.set_shader_parameter("lamps", _lamps)
	# The turns give way under an eye that is lowered onto them.
	var low := minf(_head.to_local(_crab.eye(0)).y, _head.to_local(_crab.eye(1)).y) - 0.62
	_squash = lerpf(_squash, clampf((low - FOOT) / maxf(_top - FOOT, 0.1), 0.72, 1.0), 1.0 - exp(-dt * 12.0))
	mat.set_shader_parameter("squash", _squash)
	mat.set_shader_parameter("pulled", _head.position - Vector3(0, _head.position.y, 0) - Vector3(_rest.x, 0, _rest.z))
	# The ends lag behind the head and swing a little.
	var here := _head.global_transform
	if _was == Vector3.INF or still:
		_was = here.origin
	var gone := here.basis.inverse() * (here.origin - _was)
	_was = here.origin
	var push := Vector3(-gone.x, 0, -gone.z) / dt * 0.05
	_speed += ((push.limit_length(0.10) - _swing) * 14.0 - _speed * 2.4) * minf(dt, 0.05)
	_swing = (_swing + _speed * minf(dt, 0.05)).limit_length(0.13)
	mat.set_shader_parameter("swing", Vector3.ZERO if still else _swing)
