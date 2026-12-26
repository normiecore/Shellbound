class_name UnderGlass
extends RefCounted
## The large glasshouse: two rows of beds with a walk between them, built a stage at a time (core/stages.gd), and each
## stage does something as soon as it stands.
##   1  the beds: eight, to plant in like any other
##   2  the frame, with gutters of copper: what grows in it is watered by itself, as beside a channel
##   3  the glass: everything takes half as long, as in the small glasshouse (core/workshop.gd)
##   4  the round window: butterflies stay in it by day, and every plant gives one more when it is picked
## It stands in the garden only. Nothing about it is saved but how far it is built.

const ID := "large_glasshouse"
const FRAME := 2
const GLASS := 3
const WINDOW := 4


static func built(house: Dictionary) -> int:
	return int(house.get("built", 1)) if house.get("id", "") == ID else 0


## Whether one of the tiles a thing stands on has earth in it. Some have a walk down the middle.
static func is_bed(sim: Sim, item: Dictionary, tile: Vector2i) -> bool:
	return sim.content.is_planter(item.get("id", "")) and not Placing.goes_under(sim, item, tile)


## The tiles of a pot, a trough or a glasshouse that something can grow in.
static func beds(sim: Sim, item: Dictionary) -> Array:
	return sim.cells(item.id, Sim.tile_of(item), int(item.turn)).filter(func(t: Vector2i) -> bool: return is_bed(sim, item, t))


static func standing(sim: Sim, least := 1) -> Array:
	return Rooms.garden(sim).items.filter(func(i: Dictionary) -> bool: return built(i) >= least)


## The large glasshouse this grows in, built at least so far, or {}.
static func over(sim: Sim, plant: Dictionary, least := 1) -> Dictionary:
	for house: Dictionary in standing(sim, least):
		if Sim.tile_of(plant) in beds(sim, house) and Rooms.garden(sim).plants.any(func(p: Dictionary) -> bool: return is_same(p, plant)):
			return house
	return {}


## The tiles its gutters water: {tile: true}.
static func watered(sim: Sim) -> Dictionary:
	var out := {}
	if not Rooms.is_inside(sim):
		for house: Dictionary in standing(sim, FRAME):
			for tile: Vector2i in beds(sim, house):
				out[tile] = true
	return out


## How many more a plant gives there.
static func more(sim: Sim, plant: Dictionary) -> int:
	return int(not over(sim, plant, WINDOW).is_empty())
