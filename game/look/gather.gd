class_name Gather
extends MeshInstance3D
## Draws all the small painted parts under a node as one, however they move. The parts stay where they are and are moved,
## turned, hidden and shown as before; only their own drawing is switched off. For animals made of a few pieces, a row of
## little crabs, or things lying on a beach. Call it once everything is in place:
##   Gather.under(node, look)

var _parts: Array[MeshInstance3D] = []
var _reach := PackedFloat32Array()  ## How far each reaches from its own middle.
var _last: Array[Transform3D] = []
var _bones: RID
var _line: MeshInstance3D  ## See outline().
var _shade: MeshInstance3D  ## Throws its shadow.


static func under(root: Node3D, look: Look) -> Gather:
	var parts: Array[MeshInstance3D] = []
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if part.material_override == look.paint and part.layers == 1 and part.mesh and part.mesh.get_surface_count() > 0:
			parts.append(part)
	if parts.size() < 2:
		return null
	var g := Gather.new()
	g._take(parts, look)
	root.add_child(g, false, Node.INTERNAL_MODE_BACK)  # Those who count the node's children don't see it.
	return g


func _init() -> void:
	_bones = RenderingServer.skeleton_create()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		RenderingServer.free_rid(_bones)


func _enter_tree() -> void:
	RenderingServer.instance_attach_skeleton(get_instance(), _bones)
	_bend_shade.call_deferred()  # It enters the tree after this one.
	_process(0.0)


func _bend_shade() -> void:
	if _shade and _shade.is_inside_tree():
		RenderingServer.instance_attach_skeleton(_shade.get_instance(), _bones)


func _take(parts: Array[MeshInstance3D], look: Look) -> void:
	_parts = parts
	var whole := Join.new()
	whole.shaded = true
	var casts := false
	for i in parts.size():
		whole.add(parts[i].mesh, Transform3D.IDENTITY, i)
		_reach.append(parts[i].get_aabb().get_center().length() + parts[i].get_aabb().size.length() * 0.5)
		_last.append(Transform3D(Basis.IDENTITY, Vector3.INF))
		casts = casts or parts[i].cast_shadow != SHADOW_CASTING_SETTING_OFF
		parts[i].layers = 0
	mesh = whole.mesh()
	material_override = look.joined
	cast_shadow = SHADOW_CASTING_SETTING_ON if casts else SHADOW_CASTING_SETTING_OFF
	if casts and mesh.has_meta("rough"):
		_shade = Look.lighten_shadow(self)
	RenderingServer.skeleton_allocate_data(_bones, parts.size())


## A faint light edge round everything in it, for things that are there to be taken (look/shaders/edge.gdshader).
func outline(look: Look) -> void:
	_line = MeshInstance3D.new()
	_line.mesh = Nature.simpler(mesh, 0.035)
	_line.material_override = look.edge
	_line.cast_shadow = SHADOW_CASTING_SETTING_OFF
	_line.set_meta("no_shadow", true)
	_line.visibility_range_end = 25.0  # Faded out by then. Those by the pool needn't be drawn from the river.
	_line.custom_aabb = custom_aabb
	add_child(_line)
	RenderingServer.instance_attach_skeleton(_line.get_instance(), _bones)


## The same edge round something drawn by itself, such as what the tide has left. It goes along with it.
static func edge(what: MeshInstance3D, look: Look) -> void:
	var line := MeshInstance3D.new()
	line.mesh = Nature.simpler(what.mesh, 0.035)
	line.material_override = look.edge
	line.cast_shadow = SHADOW_CASTING_SETTING_OFF
	line.set_meta("no_shadow", true)
	line.visibility_range_end = 25.0
	what.add_child(line)


func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	var root: Node = get_parent()
	var stirred := false
	for i in _parts.size():
		var to := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
		var part: Node = _parts[i] if is_instance_valid(_parts[i]) else null
		if part and part.is_visible_in_tree():
			to = _parts[i].transform
			part = part.get_parent()
			while part != root and part is Node3D:
				to = part.transform * to
				part = part.get_parent()
		if to != _last[i]:
			_last[i] = to
			stirred = true
			RenderingServer.skeleton_bone_set_transform(_bones, i, to)
	if stirred:
		_grow()


## The space it says it takes up only ever grows, so that small movements cost nothing.
func _grow() -> void:
	var box := custom_aabb
	for i in _parts.size():
		if _last[i].basis.x == Vector3.ZERO:
			continue
		var r := _reach[i] * maxf(_last[i].basis.x.length(), maxf(_last[i].basis.y.length(), _last[i].basis.z.length())) + 0.05
		var mine := AABB(_last[i].origin - Vector3.ONE * r, Vector3.ONE * r * 2.0)
		box = mine if box.size == Vector3.ZERO else box if box.encloses(mine) else box.merge(mine)
	if box != custom_aabb:
		custom_aabb = box
		if _line:
			_line.custom_aabb = box
		if _shade:
			_shade.custom_aabb = box
