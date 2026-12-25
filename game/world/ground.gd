class_name Ground
extends RefCounted
## What you walk on in every landing: sand in banks, turf and rock in slabs, boards over water. The meshes are made
## beforehand by tools/make_ground.py from Shore.LAYOUTS. After changing a layout, run that again.

const PER_TILE := 8  ## Heights stored for each metre.

static var _heights := {}


static func draw(place: String, look: Look) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "ground"
	node.mesh = load("res://look/ground/%s.res" % place)
	node.material_override = look.paint
	node.set_meta("no_shadow", true)  # Its own soft light already darkens every foot and corner.
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Height of the ground at a point in the landing's space. Banks slope and
## outlines are rounded, so near the edge of a tile this is not what Shore.tile_height says. Below 0 is water.
static func height(place: String, x: float, z: float) -> float:
	if not _heights.has(place):
		_heights[place] = (load("res://look/ground/%s.res" % place) as Mesh).get_meta("heights")
	var from: Vector2i = Shore.ORIGIN.get(place, Vector2i.ZERO)
	var i := clampi(floori((x + 8.0 - from.x) * PER_TILE), 0, Shore.SIZE * PER_TILE - 1)
	var j := clampi(floori((z + 8.0 - from.y) * PER_TILE), 0, Shore.SIZE * PER_TILE - 1)
	return _heights[place][j * Shore.SIZE * PER_TILE + i]
