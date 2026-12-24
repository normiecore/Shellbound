class_name Burrows
extends RefCounted
## Rooms and passages inside the hill behind Grass Shoulder. What stands there is drawn by world/dress/burrows.gd. From
## outside they are under a roof of turf, which is not drawn while the player is in there.

const PLACE := "burrows"
## Where nobody walks, in this place's own rows, and what a touch says it is ("" for nothing).
const SOLID := []


## The turf over the rooms, for whoever is outside.
static func cover(_s: Shore, _on: bool) -> void:
	pass


## The door between the hall and the last room. It opens slowly while somebody looks on.
static func open_door(_s: Shore, _open: bool, _quietly := false) -> void:
	pass
