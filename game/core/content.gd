class_name Content
extends RefCounted
## Everything that can exist in the game, read from data/content.json. Numbers live there, not in code.

## Home tiles share one grid so a save only needs [x, y]. y grows towards the crab's face.
## These rectangles are permanent: saved homes refer to them.
const TERRACE_RECTS := {
	"terrace_1": Rect2i(0, 0, 6, 6),
	"terrace_2": Rect2i(0, -4, 7, 4),
	"terrace_3": Rect2i(-2, -10, 6, 6),
}

var rules: Dictionary
var places := {}
var plants := {}
var objects := {}
var creatures := {}
var wonders := {}
var secrets := {}
var people := {}
var choices := {}
var terraces := {}


func _init(path := "res://data/content.json", phase := "first") -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	rules = data.rules
	for group: String in ["places", "plants", "objects", "creatures", "wonders", "secrets", "people", "choices"]:
		var into: Dictionary = get(group)
		for entry: Dictionary in data[group]:
			if phase == "release" or entry.phase == "first":
				into[entry.id] = entry
	Sites.add_to(objects)
	for entry: Dictionary in rules.terraces:
		if phase == "release" or entry.phase == "first":
			terraces[entry.id] = entry


func neighbours(place: String) -> Array:
	return places[place].neighbours.filter(func(id: String) -> bool: return places.has(id))


## The places the crab stops at. The others are reached on foot from one of these.
func landings() -> Array:
	return places.keys().filter(func(id: String) -> bool: return not places[id].has("walk_in_from"))


## The place further in from a landing, or "".
func inland_of(landing: String) -> String:
	for id: String in places:
		if places[id].get("walk_in_from", "") == landing:
			return id
	return ""


func size_of(id: String, turn: int) -> Vector2i:
	var size: Array = objects.get(id, {}).get("size", [1, 1])
	return Vector2i(int(size[1]), int(size[0])) if turn % 2 else Vector2i(int(size[0]), int(size[1]))


func is_ground(id: String) -> bool:
	return "ground" in objects.get(id, {}).get("tags", [])


func name_of(id: String) -> String:
	for group: Dictionary in [plants, objects, places, creatures, people]:
		if group.has(id):
			return group[id].name
	return "Covered crate"


## A place's name inside a sentence: "the Sounding Caves".
func place_in(id: String) -> String:
	var name := name_of(id)
	return "the " + name.substr(4) if name.begins_with("The ") else name
