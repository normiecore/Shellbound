class_name CloseUp
extends Node
## Talking to somebody: what they say stands in a bubble over their head, and the next touch goes on. The view stays as the
## player has it.
##   game.close.talk(node, "Olive", ["Hello.", "~ It looks at your shoes."], func() -> void: ...)
## Anybody will do. Where the head is is measured, unless the node has a face(). A line that begins with "~ " tells about
## them and isn't their own words. Whatever is opened in `done`, such as a choice or another talk, belongs to the same talk,
## and it is over once nothing is open any more.
## Two or more can talk among themselves: a line that begins with somebody's id and a colon, such as "bo: Mine.", is theirs if
## `about.cast` knows them. It is called with the id and gives {node, name}, or {}. Without a node they are only heard.

const SIDE := 1.15  ## Radians they turn away from the player at the most, to be seen.
const FAR := 22.0  ## Metres from which nobody is talked to.
const REACH := 70.0  ## Points from somebody that a touch is still for them.

signal said(line: String)  ## The one that can be read now.

var game: Node
var also: Array[Callable] = []  ## Asked with {node, name, who} when somebody has finished: each gives [] or [words, what to do].
var node: Node3D  ## Whoever is being talked to.
var _on := false
var _middle := Vector3.ZERO  ## From the node, in the world's directions.
var _tops := {}  ## How far over each of them the bubble's tail ends.
var _idle := 0
var _all: Array[Node3D] = []  ## Everybody who has a line in it.
var _speaks: Node3D  ## Whose head the bubble is over just now.
var _told := false  ## Whether the line is about them, and isn't theirs.
var _ended := Callable()


func _init(main: Node) -> void:
	game = main


func is_on() -> bool:
	return _on


## Whether the view is held by this just now. It never is, as long as how it should move is undecided.
func has_view() -> bool:
	return false


## `about` may have: again, called when the same one is touched after the last line, which gives another line or "";
## cast, as above; ended, called once it is over, however it ended; and who, an id for `also`.
func talk(whom: Node3D, called: String, lines: Array, done := Callable(), about := {}) -> void:
	if lines.is_empty():
		if done.is_valid():
			done.call()
		return
	var all := _everybody(whom, lines, about)
	if whom != node or not _on or all.any(func(each: Node3D) -> bool: return each not in _all):
		_let_go()
		node = whom
		_all = all
		_measure()
	_on = true
	_idle = 0
	_ended = about.get("ended", _ended)
	var left := lines.duplicate()
	_speaks = whom
	var bubble: Bubble = game.hud.open_bubble(called, _head_on_screen)
	var next := func() -> void:
		if left.is_empty() and about.has("again") and _is_touched():
			var more: String = about.again.call()
			if more != "":
				left.append(more)
		if not left.is_empty():
			_say(bubble, left.pop_front(), whom, called, about)
			return
		game.hud.close()
		if done.is_valid():
			done.call()
		if not game.hud.is_open():
			_offer(called, about)
	game.hud.on_touch(next)
	_say(bubble, left.pop_front(), whom, called, about)


func _say(bubble: Bubble, line: String, whom: Node3D, called: String, about: Dictionary) -> void:
	var who := _who_says(line, about)
	var here := is_instance_valid(who.get("node"))
	_speaks = who.node if here else whom
	bubble.speaker(who.name if not who.is_empty() else called)
	var words := line.substr(line.find(": ") + 2) if not who.is_empty() else line
	bubble.put(words if here or who.is_empty() else Sayings.TOLD + words)  # Only heard, from somewhere: no tail.
	game.hud.remind_later(bubble)
	_told = bubble.told
	said.emit(line)
	var mood: Variant = _speaks.get("mood") if is_instance_valid(_speaks) and not bubble.told else null
	game.sound.voice(line.left(line.find(": ")) if not who.is_empty() else str(about.get("who", "")), words,
			mood if mood is String else "", 1.0 if here or who.is_empty() else 0.5)
	if is_instance_valid(_speaks) and "talking" in _speaks and not bubble.told:
		_speaks.talking = 0.6 + line.length() * 0.04


## {node, name} of somebody else whose line this is, or {}.
func _who_says(line: String, about: Dictionary) -> Dictionary:
	var end := line.find(": ")
	if end <= 0 or not about.has("cast") or " " in line.left(end):
		return {}
	return about.cast.call(line.left(end))


func _everybody(whom: Node3D, lines: Array, about: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = [whom]
	for line: String in lines:
		var who := _who_says(line, about)
		if is_instance_valid(who.get("node")) and who.node not in out and who.node.is_visible_in_tree():
			out.append(who.node)
	return out


func _offer(called: String, about: Dictionary) -> void:
	if not is_instance_valid(node):
		return
	var options := []
	for each in also:
		var o: Array = each.call({"node": node, "name": called, "who": about.get("who", "")})
		if not o.is_empty():
			options.append(o)
	if not options.is_empty():
		game.hud.open_choice(called, options + [["Goodbye", game.hud.close]], game.hud.close)


func _is_touched() -> bool:
	if not is_instance_valid(node) or not is_instance_valid(_speaks):
		return false
	var at: Vector2 = game.hud.touched_at
	var middle := _on_screen(node.global_position + _middle)
	var top := _on_screen(_head())
	if middle == Vector2.INF or top == Vector2.INF:
		return false
	return at.distance_to(middle) < maxf(REACH, middle.distance_to(top) * 1.5)


# --- Who it is ----------------------------------------------------------------------------------------------------


## How much room somebody takes up as they stand there now.
static func room_of(who: Node3D) -> AABB:
	var box := AABB()
	for part: Node in [who] + who.find_children("*", "MeshInstance3D", true, false):
		if part is MeshInstance3D and part.mesh and part.is_visible_in_tree() and part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			var its: AABB = part.global_transform * part.get_aabb()
			box = box.merge(its) if box.has_volume() else its
	return box if box.has_volume() else AABB(who.global_position - Vector3(0.2, 0, 0.2), Vector3(0.4, 0.5, 0.4))


func _measure() -> void:
	_middle = room_of(node).get_center() - node.global_position
	_tops.clear()
	for each in _all:
		var its := room_of(each)
		_tops[each] = Vector3(its.get_center().x, its.end.y, its.get_center().z) - each.global_position


func _head() -> Vector3:
	if _speaks.has_method("face"):
		return _speaks.face() + Vector3(0, 0.34, 0)
	return _speaks.global_position + (_tops.get(_speaks, Vector3(0, 0.6, 0)) as Vector3)


func _on_screen(at: Vector3) -> Vector2:
	return Vector2.INF if game.view.is_position_behind(at) else game.view.unproject_position(at)


func _head_on_screen() -> Vector2:
	if _told and game.stories.looks_on():  # What is told about stands in the middle then, and not in front of it.
		return Vector2.INF
	if not is_instance_valid(_speaks) or not _speaks.is_visible_in_tree():
		return Vector2.INF
	var at := _on_screen(_head())
	return at if at != Vector2.INF and game.get_viewport().get_visible_rect().grow(20.0).has_point(at) else Vector2.INF


## Whether somebody standing there would be in front of the view: 0 for not at all, up to 1.
func blocks(at: Vector3) -> float:
	if not is_instance_valid(node):
		return 0.0
	var off := at - node.global_position
	var yaw := _to_view()
	var towards := Vector2(sin(yaw), cos(yaw))
	var flat := Vector2(off.x, off.z)
	return clampf(1.6 - absf(flat.cross(towards)), 0.0, 1.0) if flat.dot(towards) > 0.0 else 0.0


func _to_view() -> float:
	var off: Vector3 = game.view.global_position - node.global_position
	return atan2(off.x, off.z)


## Which way they turn to be seen as well as to see: between the player and the view, in the space of `inside`.
func faces(inside: Node3D) -> float:
	var at := node.global_position
	var to: Vector3 = game.person.global_position - at
	var mine := atan2(to.x, to.z)
	var yaw := mine + clampf(wrapf(_to_view() - mine, -PI, PI), -SIDE, SIDE) * 0.6
	return yaw - inside.global_rotation.y


func step(_dt: float) -> void:
	if not _on:
		return
	if game.hud.is_open() and is_instance_valid(node):
		_idle = 0
		return
	_idle += 1
	if _idle > 2 or not is_instance_valid(node):  # A choice or an answer may still come after the last line.
		_end()


func _end() -> void:
	_on = false
	if game.hud.has_bubble():
		game.hud.close()
	_let_go()


func _let_go() -> void:
	var over := _ended
	_ended = Callable()
	node = null
	_all.clear()
	if over.is_valid():
		over.call()
