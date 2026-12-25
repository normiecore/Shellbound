class_name Walker
extends RefCounted
## Moves a person over tiles: finds a way round things, hops up and down ledges, then does what it came to do.

const SPEED := 2.9
const CLIMB := 1.5  ## Seconds on the stairs.
const HOP := 0.3  ## Height differences above this are jumped.

var person: PersonModel
var tile := Vector2i.ZERO
var errand := 0  ## Goes up each time it is sent somewhere, so that whoever sent it can tell if it was called away.
var _path: Array[Vector2i] = []
var _then := Callable()
var waits := false  ## Something is open that comes first. They stand on the next tile, and go on once it has gone.
var _brisk := 1.0  ## A long way is walked a little faster.
var _face: Variant = null
var _from := Vector3.ZERO
var _t := 0.0
var _middle: Callable  ## tile to Vector3
var _open: Callable  ## tile to bool
var eye := Callable()  ## Where the camera is, in the space the person moves in, so that they don't stand in front of what they came to.
var others := Callable()  ## Tiles that an animal with a name is on. It is asked once for each walk.
var _seated := false  ## Off the tiles, on something.
var _hop := {}  ## Getting on or off it: {from, to, turn, face, t, action}.


func _init(who: PersonModel) -> void:
	person = who


## Changes which ground it walks on.
func enter(at: Vector2i, middle: Callable, open: Callable) -> void:
	_seated = false
	stop()
	_path.clear()
	_hop.clear()
	tile = at
	_middle = middle
	_open = open
	person.position = middle.call(at)


## Goes no further, but for the step or jump they are in the middle of.
func stop() -> void:
	errand += 1
	if _t > 0.0:
		var n := 1
		while n < _path.size() and _is_stair(_path[n - 1]):  # Nobody stays on the stairs.
			n += 1
		_path = _path.slice(0, n)
	elif is_walking():  # Sent somewhere a moment ago, perhaps from between two tiles.
		_path = _way_back()
	_then = Callable()
	_face = null
	get_up()


## Nobody stays between two tiles: back onto the one they are on, if they had begun to leave it.
func _way_back() -> Array[Vector2i]:
	var back: Array[Vector2i] = []
	if _middle.is_valid() and _hop.is_empty() and person.position.distance_to(_middle.call(tile)) > 0.05:
		back.append(tile)
	return back


## Onto a seat, given in the same space the person moves in.
func take_seat(at: Transform3D, action: String) -> void:
	person.action = ""
	_seated = true
	_hop = {"from": person.position, "to": at.origin, "turn": person.rotation.y, "face": at.basis.get_euler().y, "t": 0.0, "action": action}


## Back onto the tile they got on from.
func get_up() -> void:
	person.action = ""
	if _seated:
		_seated = false
		_hop = {"from": person.position, "to": _middle.call(tile), "turn": person.rotation.y, "face": person.rotation.y, "t": 0.0, "action": ""}


func _get_on_with(dt: float) -> void:
	if _hop.has("at") and not person.position.is_equal_approx(_hop.at):  # Someone else has moved them.
		_hop.clear()
		_seated = false
		return
	_hop.t = minf(1.0, _hop.t + dt / 0.38)
	var k := smoothstep(0.0, 1.0, _hop.t)
	person.position = _hop.from.lerp(_hop.to, k) + Vector3(0, 0.16 * sin(k * PI), 0)
	person.rotation.y = lerp_angle(_hop.turn, _hop.face, k)
	_hop.at = person.position
	if _hop.t > 0.45 and _hop.action != "":
		person.action = _hop.action
	if _hop.t >= 1.0:
		_hop.clear()


func is_seated() -> bool:
	return _seated


## The tile they stand on and the next few they will step on.
func way_ahead() -> Dictionary:
	var out := {tile: true}
	for t in _path.slice(0, 4):
		out[t] = true
	return out


func is_walking() -> bool:
	return not _path.is_empty()


## The tile they stand on, or the one they are just stepping onto.
func next_tile() -> Vector2i:
	return _path[0] if _t > 0.0 and not _path.is_empty() else tile


## Whether nothing has been put where they stand or are about to walk, and no wall between.
func is_way_open() -> bool:
	var way: Array = [tile] + _path
	for i in way.size():
		var on_stairs := i < way.size() - 1 and _is_stair(way[i]) and (i == 0 or _other_end(way[i]) in way)  # Not where they stay, nor stairs that came up in their way.
		if not on_stairs and not _open.call(way[i]):
			return false
		if i > 0 and (way[i] - way[i - 1]).length_squared() <= 2 and not can_cross(way[i - 1], way[i] - way[i - 1]):
			return false
	return true


func _is_stair(t: Vector2i) -> bool:
	var ground: Object = _middle.get_object()
	return ground is Home and House.is_stair((ground as Home).sim, t)


func _other_end(t: Vector2i) -> Vector2i:
	return House.other_end((_middle.get_object() as Home).sim, t)


## Part of the way up or down the stairs.
func _is_climbing() -> bool:
	return _t > 0.0 and not _path.is_empty() and House.is_up(tile) != House.is_up(_path[0]) and _is_stair(tile)


## Whether only stairs could lead there. Those of a floor of one square don't exist, and others may be shut in.
func _is_out_of_reach(t: Vector2i) -> bool:
	var ground: Object = _middle.get_object()
	return ground is Home and House.is_up(t) and not House.is_same_floor((ground as Home).sim, t, tile)


## Go to a tile, or beside it if `beside`, then face it and call `then`.
func go(targets: Array[Vector2i], beside: bool, then := Callable()) -> void:
	errand += 1
	get_up()
	var climbed := _t if _is_climbing() else 0.0
	var ends := {}
	for t in targets:
		if beside:
			for x in range(-1, 2):
				for y in range(-1, 2):
					var near := t + Vector2i(x, y)
					if near not in targets and _open.call(near) and can_cross(near, -Vector2i(x, y)):
						ends[near] = true
		elif _open.call(t):
			ends[t] = true
	var total := Vector3.ZERO
	for t in targets:
		total += _middle.call(t)
	_face = total / targets.size() if beside else null
	var start := tile
	var path := _way_to(ends, beside, {})
	var taken: Dictionary = others.call() if others.is_valid() else {}
	if path.any(func(t: Vector2i) -> bool: return taken.has(t)) or path.is_empty() and taken.has(tile):
		if not beside and not then.is_valid():  # Only for a walk, so the next tile does as well.
			for t in targets:
				if taken.has(t):
					for x in range(-1, 2):
						for y in range(-1, 2):
							var near := t + Vector2i(x, y)
							if _open.call(near) and can_cross(near, -Vector2i(x, y)):
								ends[near] = true
		var free := ends.duplicate()
		for t: Vector2i in taken:
			free.erase(t)
		for avoid: Dictionary in [taken, {}]:  # Past them if there is no way round: an animal in a passage shuts nobody in.
			var way := _way_to(free, beside, avoid)
			if not way.is_empty() or free.has(tile):
				path = way
				ends = free
				break
	if path.is_empty() and not ends.has(tile):
		# Walled in. Rather than refuse, squeeze through to the nearest place it could stand.
		var best: Variant = null
		for e: Vector2i in ends:
			if _is_out_of_reach(e):
				continue
			if best == null or (e - tile).length_squared() < (best - tile).length_squared():
				best = e
		if best != null:
			path = [best]
	_path = path if not path.is_empty() else _way_back()
	_brisk = 1.0 + 0.6 * smoothstep(8.0, 22.0, path.size())
	_from = person.position if _hop.is_empty() else _middle.call(tile)
	_t = 0.0
	_then = then
	if _path.is_empty():
		_finish()
	elif climbed > 0.0:  # On from where they are on the stairs, or back again.
		if _path[0] != _other_end(tile):
			if _path[0] != tile:
				_path.push_front(tile)
			tile = _other_end(tile)
			climbed = 1.0 - climbed
		_from = _middle.call(tile)
		_t = climbed
	elif start != tile:
		tile = start


## The way to the nearest of `ends`, and `beside` something to one from which it can still be seen, unless that is much further.
func _way_to(ends: Dictionary, beside: bool, avoid: Dictionary) -> Array[Vector2i]:
	var path := find_path(tile, ends, avoid, {}, true)
	if beside and eye.is_valid():
		var clear := _not_in_front(ends, _face)
		var round_it := find_path(tile, clear, avoid, {}, true)
		if clear.has(tile) or not round_it.is_empty() and round_it.size() <= path.size() + 3:
			path = round_it
	return path


## Those of the places beside something from which the person would not hide it.
func _not_in_front(ends: Dictionary, thing: Vector3) -> Dictionary:
	var out := {}
	var to_eye: Vector3 = eye.call() - thing
	var front := Vector2(to_eye.x, to_eye.z).normalized()
	for e: Vector2i in ends:
		var off: Vector3 = _middle.call(e) - thing
		if Vector2(off.x, off.z).normalized().dot(front) < 0.5:
			out[e] = true
	return out


## Whether the person hides what lies on a tile next to theirs.
func is_hiding(t: Vector2i) -> bool:
	return eye.is_valid() and t != tile and _not_in_front({tile: true}, _middle.call(t)).is_empty()


## Whether nothing stands on the line between two tiles.
func can_cross(from: Vector2i, d: Vector2i) -> bool:
	var ground: Object = _middle.get_object()
	return not (ground is Home) or (ground as Home).can_cross(from, d)


## Shortest way from `start` to any of `ends`, not including `start`. Corners are never cut. `came` fills with every tile
## that was reached on the way there. Only with `climbs` does it use stairs: up or down them and off again.
func find_path(start: Vector2i, ends: Dictionary, avoid := {}, came := {}, climbs := false) -> Array[Vector2i]:
	came[start] = start
	var queue: Array[Vector2i] = [start]
	var out: Array[Vector2i] = []
	if ends.has(start):
		return out
	if climbs and _is_stair(start):  # Already on them.
		came[_other_end(start)] = start
		queue.append(_other_end(start))
	var head := 0
	while head < queue.size():
		var here := queue[head]
		head += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var next := here + d
			if came.has(next) or avoid.has(next):
				continue
			if climbs and not (d.x and d.y) and _is_stair(next) and can_cross(here, d):
				var far := _other_end(next)
				if not came.has(far):
					came[next] = here
					came[far] = next
					queue.append(far)
				continue
			if not _open.call(next) or d.x and d.y and _is_stair(here):
				continue
			if d.x and d.y and not (_open.call(here + Vector2i(d.x, 0)) and _open.call(here + Vector2i(0, d.y))):
				continue
			if not can_cross(here, d):
				continue
			if absf(_middle.call(next).y - _middle.call(here).y) > (1.2 if d.x == 0 or d.y == 0 else HOP):
				continue
			came[next] = here
			if ends.has(next):
				while next != start:
					out.push_front(next)
					next = came[next]
				return out
			queue.append(next)
	return out


func _finish() -> void:
	if _face != null:
		_turn_to(_face, 1.0)
	if waits:
		return
	var then := _then
	_then = Callable()
	if then.is_valid():
		then.call()


func _turn_to(point: Vector3, amount: float) -> void:
	var d := point - person.position
	if Vector2(d.x, d.z).length() > 0.05:
		person.rotation.y = lerp_angle(person.rotation.y, atan2(d.x, d.z), amount)


func step(dt: float) -> void:
	var stands := waits and _t == 0.0
	person.step(dt, is_walking() and not stands)
	if not _hop.is_empty():
		_get_on_with(dt)
		return
	if stands:
		return
	if _path.is_empty():
		if _then.is_valid():
			_finish()
		return
	var to: Vector3 = _middle.call(_path[0])
	if House.is_up(tile) != House.is_up(_path[0]) and _is_stair(tile):
		_climb(dt, to)
		return
	var flat := Vector2(to.x - _from.x, to.z - _from.z).length()
	_t += dt * SPEED * _brisk / maxf(flat, 0.4)
	_turn_to(to, 1.0 - exp(-dt * 14.0))
	var p := _from.lerp(to, minf(_t, 1.0))
	var rise := absf(to.y - _from.y)
	if rise > HOP:
		p.y = lerpf(_from.y, to.y, smoothstep(0.1, 0.75, _t)) + sin(minf(_t, 1.0) * PI) * 0.4
	person.position = p
	if _t >= 1.0:
		_arrive(to)


func _arrive(at: Vector3) -> void:
	tile = _path.pop_front()
	_from = at
	_t = 0.0
	if _path.is_empty():
		_finish()


## Round and round on the stairs.
func _climb(dt: float, to: Vector3) -> void:
	_t = minf(1.0, _t + dt / CLIMB)
	var foot := Vector3(to.x, minf(to.y, _from.y), to.z)
	var up := to.y > _from.y
	var before := person.position
	person.position = foot + HouseView.on_stairs(_t if up else 1.0 - _t)
	_turn_to(person.position + (person.position - before) * Vector3(30, 0, 30), 1.0 - exp(-dt * 14.0))
	if _t >= 1.0:
		_arrive(to)
