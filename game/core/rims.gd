class_name Rims
extends RefCounted
## Low edging that lies on the line between two tiles and takes no room: a bed can have a border, and both tiles stay free.
## A piece is kept on one of the two, with `turn` for which side of it: 0 is towards the back, then on round to the right.

const SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## A side of a tile, said the same way from both tiles that share it.
static func line(tile: Vector2i, turn: int) -> Vector3i:
	turn = posmod(turn, 4)
	if turn == 1:
		return Vector3i(tile.x + 1, tile.y, 1)
	if turn == 2:
		return Vector3i(tile.x, tile.y + 1, 0)
	return Vector3i(tile.x, tile.y, 0 if turn == 0 else 1)


## Every piece that lies there: line to thing.
static func all(sim: Sim) -> Dictionary:
	var out := {}
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) == Content.RIM:
			out[line(Sim.tile_of(item), int(item.turn))] = item
	return out


## Those that are kept on this tile.
static func of(sim: Sim, tile: Vector2i) -> Array:
	return sim.state.home.items.filter(func(i: Dictionary) -> bool: return sim.content.layer_of(i.id) == Content.RIM and Sim.tile_of(i) == tile)


static func fits(sim: Sim, tile: Vector2i, turn: int, ignore_uid := -1) -> bool:
	if House.is_up(tile) or sim.terrace_of(tile) == "" or Content.ROOM_RECTS.has(sim.terrace_of(tile)):
		return false
	var there: Dictionary = all(sim).get(line(tile, turn), {})
	if not there.is_empty() and int(there.uid) != ignore_uid:
		return false
	for ground: bool in [false, true]:  # Not through the middle of anything.
		var one := sim.item_at(tile, ground)
		if not one.is_empty() and int(sim.item_at(tile + SIDES[posmod(turn, 4)], ground).get("uid", -1)) == int(one.uid):
			return false
	return true


## The pieces something on these tiles would lie across.
static func under(sim: Sim, cells: Array[Vector2i]) -> Array:
	if cells.size() < 2:
		return []
	var out := []
	for item: Dictionary in sim.state.home.items:
		if sim.content.layer_of(item.id) == Content.RIM and Sim.tile_of(item) in cells and Sim.tile_of(item) + SIDES[int(item.turn) % 4] in cells:
			out.append(item)
	return out


## The side of a tile that a point is nearest to, given from its middle.
static func side(off: Vector2) -> int:
	if absf(off.x) > absf(off.y):
		return 1 if off.x > 0.0 else 3
	return 2 if off.y > 0.0 else 0
