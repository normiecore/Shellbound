class_name Burrows
extends RefCounted
## Rooms and passages inside the hill behind Grass Shoulder. What stands there is drawn by world/dress/burrows.gd. From
## outside they are under a roof of turf, which is not drawn while the player is in there.

const PLACE := "burrows"
## Where nobody walks, in this place's own rows, and what a touch says it is ("" for nothing).
const SOLID := [[7, 8, "stove"], [6, 8, "stove"], [9, 8, "roots"], [10, 8, "burrow_wall"], [6, 10, "burrow_table"],
	[1, 8, "burrow_bed"], [1, 9, "burrow_bed"], [3, 10, "shelf"],
	[4, 1, "shelf"], [5, 1, "shelf"], [7, 3, "shelf"], [7, 4, "shelf"], [3, 2, "shelf"],
	[14, 8, ""], [14, 9, ""], [12, 10, ""],
	[14, 2, "mound"], [14, 3, "mound"], [10, 2, "burrow_wall"], [10, 4, ""]]
const DIGS := ["dig_1", "dig_2", "dig_3"]  ## Spots where the player can help with the digging, one after another.
const DOOR := Vector2i(11, 9)
const FRAME := Vector3(3.16, 1.65, -14.5)  ## The foot of the inner door's frame, in its middle.
const ALONG := Vector3(0.309, 0, 0.951)  ## The way that frame runs. It is turned a little towards whoever looks in.
const HOLE := Vector2(0.57, 0.86)  ## Half as wide and high as its hole.
const SQUARE := 3.6  ## How square its shoulders are, so that a hat goes through. 2 would be round.
const SHUT := -1.257  ## How far the leaf is turned about its hinge.
const OPEN := -3.54  ## It swings into the hall and stands in the corner, where nobody walks.
const SWING := 1.2  ## Seconds.


## The turf over the rooms, for whoever is outside. While it is there nothing under it is drawn. Called every frame.
static func cover(s: Shore, on: bool) -> void:
	if not s.extras.has("turf"):
		return
	if s._lying and s._lying.visible == on:  # Put out anew now and then.
		s._lying.visible = not on
	if s.extras.get("covered", null) == on and s.extras.turf.visible == on:
		return
	s.extras.covered = on
	s.extras.turf.visible = on
	s.extras.rooms.visible = not on
	s.get_node("ground").visible = not on
	s._contact.visible = not on
	s.extras.lights = s.extras.lights_out if on else s.extras.lights_in


## The door between the hall and the last room. It opens slowly while somebody looks on.
static func open_door(s: Shore, open: bool, quietly := false) -> void:
	if not s.extras.has("door"):
		return
	var tile := DOOR + s._origin
	if open:
		s._blocked.erase(tile)
	else:
		s._blocked[tile] = true
	var door: Node3D = s.extras.door
	if s.extras.get("door_tween"):
		(s.extras.door_tween as Tween).kill()
		s.extras.erase("door_tween")
	var to := OPEN if open else SHUT
	if not quietly:
		door.rotation.y = to
		return
	var t := s.create_tween()
	s.extras.door_tween = t
	t.tween_property(door, "rotation:y", to, SWING).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## How many of the burrows have been joined up, and whether there is earth waiting to be moved for the next one.
static func show_dug(s: Shore, dug: int, asked: bool) -> void:
	var digs: Array = s.extras.get("digs", [])
	for i in digs.size():
		digs[i][0].visible = asked and i == dug
		digs[i][1].visible = i < dug
