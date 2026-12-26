extends RefCounted
## What the sea brought, rubbed clean and mended (core/sea_finds.gd). `look` on the thing says what each part of it is made
## of: {part: material}. See FurnitureModels for what these constants mean.

const HEIGHT := {"washed_bottle": 0.34, "washed_jar": 0.26, "washed_tin": 0.24, "diver_helmet": 0.52, "copper_kettle": 0.36, "ship_lamp": 0.50, "clockwork_crab": 0.24,
	"diver_boots": 0.34, "sea_globe": 0.32, "musical_box": 0.24, "weather_glass": 0.36, "concertina": 0.28, "ship_compass": 0.22}
const MATTER := {"washed_bottle": "stone", "washed_jar": "stone", "washed_tin": "stone", "diver_helmet": "stone", "copper_kettle": "stone", "ship_lamp": "stone", "clockwork_crab": "stone",
	"diver_boots": "stone", "sea_globe": "stone", "musical_box": "stone", "weather_glass": "stone", "concertina": "stone", "ship_compass": "stone"}
const USUAL := {"washed_bottle": {"stopper": "wax"}, "washed_jar": {"cover": "reeds"}, "washed_tin": {"handle": "copper"}, "diver_helmet": {"window": "glass", "handle": "reeds"},
	"copper_kettle": {"handle": "reeds", "top": "copper"}, "ship_lamp": {"pane": "glass", "wick": "wax"}, "clockwork_crab": {"key": "copper", "leg": "copper"},
	"diver_boots": {"laces": "reeds", "toes": "copper"}, "sea_globe": {"dome": "glass", "foot": "clay"}, "musical_box": {"comb": "copper", "crank": "copper"}, "weather_glass": {"works": "copper", "hand": "copper"}, "concertina": {"bellows": "bark", "straps": "reeds"}, "ship_compass": {"needle": "copper", "pane": "glass"},
	"washed_bell": {"bracket": "copper", "pull": "rope"}, "washed_trumpet": {"split": "copper"}, "washed_board": {"post": "driftwood", "tie": "rope"}, "washed_lamp": {"pane": "glass", "handle": "copper"}}  ## The last four go back to somebody and never stand at home.
const BRASS := Color("d9a441")
const More := preload("res://look/models/home/finds_more.gd")
const IN_MORE := ["diver_boots", "sea_globe", "musical_box", "weather_glass", "concertina", "ship_compass", "washed_bell", "washed_trumpet", "washed_board", "washed_lamp", "ticket_punch", "tin_box"]


static func own_look(thing: Dictionary) -> String:
	var look: Dictionary = thing.look if thing.get("look") is Dictionary else {}
	return JSON.stringify(USUAL[thing.id].keys().map(func(part: String) -> Variant: return look.get(part, USUAL[thing.id][part])))


## The find with its parts, or without those that `own` has as "".
static func own_mesh(id: String, own: String) -> ArrayMesh:
	var made: Array = JSON.parse_string(own)
	var of := {}
	for i in made.size():
		of[USUAL[id].keys()[i]] = made[i]
	var m := MeshKit.new()
	draw(m, id, of)
	return m.mesh()


## Draws a find into `m`. `of` is {part: material}, with "" for a part that is still missing.
static func draw(m: MeshKit, id: String, of: Dictionary) -> void:
	if id in IN_MORE:
		return More.draw(m, id, of)
	m.part(1, "set")
	var tall: float = HEIGHT.get(id, 0.4)
	m.ball(Vector3(0, tall * 0.5, 0), Vector3(tall * 0.4, tall * 0.5, tall * 0.4), BRASS, 12, 8)


static func _washed_bottle(m: MeshKit) -> void: draw(m, "washed_bottle", USUAL.washed_bottle)
static func _washed_jar(m: MeshKit) -> void: draw(m, "washed_jar", USUAL.washed_jar)
static func _washed_tin(m: MeshKit) -> void: draw(m, "washed_tin", USUAL.washed_tin)
static func _diver_helmet(m: MeshKit) -> void: draw(m, "diver_helmet", USUAL.diver_helmet)
static func _copper_kettle(m: MeshKit) -> void: draw(m, "copper_kettle", USUAL.copper_kettle)
static func _ship_lamp(m: MeshKit) -> void: draw(m, "ship_lamp", USUAL.ship_lamp)
static func _clockwork_crab(m: MeshKit) -> void: draw(m, "clockwork_crab", USUAL.clockwork_crab)
static func _diver_boots(m: MeshKit) -> void: draw(m, "diver_boots", USUAL.diver_boots)
static func _sea_globe(m: MeshKit) -> void: draw(m, "sea_globe", USUAL.sea_globe)
static func _musical_box(m: MeshKit) -> void: draw(m, "musical_box", USUAL.musical_box)
static func _weather_glass(m: MeshKit) -> void: draw(m, "weather_glass", USUAL.weather_glass)
static func _concertina(m: MeshKit) -> void: draw(m, "concertina", USUAL.concertina)
static func _ship_compass(m: MeshKit) -> void: draw(m, "ship_compass", USUAL.ship_compass)
