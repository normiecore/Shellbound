class_name NeighbourSpots
extends Node3D
## The animals with a name who are in one place now, on a beach or in the garden or anywhere else that has tiles. It draws them,
## walks them about, and lets each show how things stand between them and the player, as Named.manner says:
##   "news"     looks up, turns to you, and comes a step or two nearer
##   "talks"    looks up, and turns to you once you are beside them
##   "not_yet"  notices you, stops, and turns away. With `keeps` in their view of you they stay that many steps off
##   ""         gets on with things
## It knows nothing of the game or of anybody's story: where somebody is and what their day is like is in world/neighbours/<id>.gd,
## and who they are to talk to is in play/neighbours.gd.
##   spots.build(look, shore.at, shore.can_walk)
##   spots.put("norris", Vector2i(4, 13), 0.4)
##   spots.go("norris", Vector2i(2, 11), func() -> void: ...)

const EASY := 0.6  ## How finely they are drawn, unless somebody is talking to them up close.
const SEES := 6.0  ## Metres from which they notice somebody.
const BESIDE := 2.6
const COMES := 1.7  ## As near as somebody with news comes by themselves.
const HOPS := 0.08  ## A step higher than this is hopped.
const TURN := 21.0  ## Seconds from one of their habits to the next.
const NOWHERE := Vector2i(-99, 0)  ## The tile of somebody who isn't on one.
const ROOM := 1  ## Tiles that somebody comes nearer, or goes further off.


class One:
	var id := ""
	var node: Animal
	var tile := Vector2i.ZERO
	var yaw := 0.0  ## Which way they face when nobody is there.
	var act := ""  ## What they do while they stand, or "" for resting with a habit now and then. "sleep" ends when they are touched.
	var acts := []  ## Or several, one after another: [[act, seconds], ...]. "" among them is resting.
	var mood := ""  ## Theirs for now, whatever the player is to them. One of Face.MOODS.
	var live := Callable()  ## Called every frame with (spots, one, dt, person) while nobody talks to them, by whoever says what their day is like.
	var with_them := Callable()  ## Called the same way, and during a talk too: for somebody small who is with them.
	var path := []  ## Tiles or points they have still to come to.
	var how := "go"
	var pace := 1.0
	var then := Callable()
	var hop := {}  ## Up or down a ledge: {from, to, t}
	var held := false  ## Somebody is talking to them.
	var faces := 0.0  ## Which way they turn meanwhile.
	var manner := ""
	var keeps := 0.0  ## Metres they stay away from the player.
	var mine := false  ## Drawn here, and not by whoever put them here.
	var left := Vector2i.ZERO  ## Where they stood before they came a step nearer.
	var came := false
	var wait := 0.0
	var wet := false  ## In the sea, and drawn as seen through it.
	var paint: Material
	var minds := {}  ## For whoever says what their day is like.

	func is_busy() -> bool:
		return not path.is_empty() or not hop.is_empty()


var ones := {}
var keep_off := {}  ## Tiles nobody stands down on: where the player is and is going.
var _look: Look
var _middle: Callable
var _open: Callable
var _under: ShaderMaterial
var _feet := Walker.new(null)
var _starts := []  ## Somebody may live in a corner nobody else can stand in, and has to get out of it.


## `middle` says where the middle of a tile is, in this node's own space, and `open` whether anybody can stand there.
func build(look: Look, middle: Callable, open: Callable) -> void:
	_look = look
	_middle = middle
	_open = open
	_feet._middle = middle
	_feet._open = func(t: Vector2i) -> bool: return open.call(t) or t in _starts


## How they are drawn: as themselves once there is such a drawing, and until then as one of their kind.
static func model(id: String) -> String:
	return id if Animal.exists(id) else Named.about(id).get("animal", "")


## Somebody is here from now on: on a tile, or at a point such as the top of a post. `node` is for somebody who is drawn
## already. Whoever is here is simply there instead, so do it when nobody is looking, or send them with go().
func put(id: String, at: Variant, yaw := 0.0, node: Animal = null) -> One:
	var one: One = ones.get(id)
	if one == null or not is_instance_valid(one.node) or node != null and one.node != node:
		one = One.new()
		one.id = id
		one.mine = node == null
		one.node = node if node else Regulars.make(_look, model(id))
		if one.mine:
			add_child(one.node)
		one.node.clock = absi(hash(id)) % 17
		ones[id] = one
	stop(id)
	one.tile = at if at is Vector2i else NOWHERE
	one.left = one.tile
	one.came = false
	one.yaw = yaw
	one.act = ""
	one.acts = []
	one.node.visible = true
	one.node.position = _middle.call(at) if at is Vector2i else at
	one.node.rotation.y = yaw
	return one


func has(id: String) -> bool:
	return ones.has(id) and is_instance_valid(ones[id].node)


func take_away(id: String) -> void:
	if has(id):
		if ones[id].mine:
			ones[id].node.queue_free()
		else:
			ones[id].node.visible = false
	ones.erase(id)


## Walks to a tile, or as near as there is a way. False if there is none at all.
func go(id: String, to: Vector2i, then := Callable(), pace := 1.0) -> bool:
	var one: One = ones[id]
	stop(id)
	_starts = [one.tile, to]
	var way := _feet.find_path(one.tile, {to: true}, {})
	_starts = []
	if way.is_empty() and to != one.tile or one.tile == NOWHERE:
		return false
	one.path = way
	one.left = to
	one.how = "go"
	one.pace = pace
	one.then = then
	if way.is_empty() and then.is_valid():
		one.then = Callable()
		then.call()
	return true


## Goes from point to point and minds no tiles, such as out to sea with `how` = "swim". They are at `tile` when they get there.
func along(id: String, points: Array, how := "go", tile := NOWHERE, then := Callable(), pace := 1.0) -> void:
	var one: One = ones[id]
	stop(id)
	one.path = points.duplicate()
	one.how = how
	one.pace = pace
	one.then = then
	one.tile = tile
	one.left = tile


func stop(id: String) -> void:
	var one: One = ones[id]
	one.path = []
	one.hop = {}
	one.then = Callable()


## They stop for a talk, and turn to `yaw`, in this node's own space.
func hold(id: String, yaw: float) -> void:
	var one: One = ones[id]
	one.held = true
	one.faces = yaw
	if one.act == "sleep":
		one.act = ""


func let_go(id: String) -> void:
	if ones.has(id):
		ones[id].held = false
		ones[id].wait = 2.0


func middle_of(id: String) -> Vector3:
	return ones[id].node.global_transform * Vector3(0, float(ones[id].node.about.get("size", 0.4)) * 0.45, 0)


## Whoever is nearest to a touch, or "". `gap` says how far a point in the world is from it.
func nearest(gap: Callable, most: float) -> String:
	var best := ""
	for id: String in ones:
		if has(id) and ones[id].node.is_visible_in_tree():
			var off: float = gap.call(middle_of(id))
			if off < most:
				most = off
				best = id
	return best


## Tiles somebody stands on or is about to, for others to walk round.
func tiles() -> Dictionary:
	var out := {}
	for one: One in ones.values():
		if one.tile != NOWHERE:
			out[one.tile] = true
	return out


## `person` is where the player is, in this node's own space, or far away.
func step(dt: float, person: Vector3) -> void:
	for id: String in ones.keys():
		if not has(id):
			ones.erase(id)
			continue
		var one: One = ones[id]
		if one.live.is_valid() and not one.held:
			one.live.call(self, one, dt, person)
		if one.with_them.is_valid():
			one.with_them.call(self, one, dt, person)
		if one.node.visible:
			_live(one, dt, person)


func _live(one: One, dt: float, person: Vector3) -> void:
	var a := one.node
	var from := a.position
	one.wait = maxf(0.0, one.wait - dt)
	if not one.hop.is_empty():
		_hop_on(one, dt)
	elif not one.path.is_empty() and not one.held:
		_go_on(one, dt)
	var off := person.distance_to(a.position)
	var way := atan2(person.x - a.position.x, person.z - a.position.z)
	var turn := one.yaw
	var what := _busy_with(one)
	var sees := off < SEES and one.manner != "" and what != "sleep"
	if one.held:
		turn = one.faces
		what = one.act if one.act != "" else "rest"  # And whatever they were busy with waits.
	elif one.is_busy():
		turn = a.rotation.y
		what = one.how
	elif sees:
		match one.manner:
			"news":
				turn = way
				what = "rest"
				_come_nearer(one, off, person)
			"talks":
				turn = way if off < BESIDE else one.yaw
				what = "rest" if off < BESIDE else what
			"not_yet":
				turn = way + PI * 0.72 if off < maxf(BESIDE, one.keeps) else one.yaw
				what = ("ignore" if a.can("ignore") else "wary") if off < maxf(BESIDE, one.keeps) else what
				_keep_away(one, off, person)
	elif one.came and one.wait <= 0.0:  # Back to where they were.
		one.came = false
		go(one.id, one.left)
	if what == "rest" and one.act == "" and one.acts.is_empty() and not one.held and not sees and fmod(a.clock, TURN) > 11.0 and fmod(a.clock, TURN) < 17.0:
		what = "habit"
	if one.hop.is_empty() and one.path.is_empty() or one.held:
		a.rotation.y = lerp_angle(a.rotation.y, turn, 1.0 - exp(-dt * 4.0))
	a.near = a.transform.affine_inverse() * (person + Vector3(0, 1.1, 0)) if (one.held or sees and not (one.manner == "not_yet" and off < BESIDE)) else Vector3.INF
	if not one.held:
		a.mood = "wary" if sees and one.manner == "not_yet" else "curious" if sees and one.manner == "news" and one.mood == "" else one.mood
	var wet := one.is_busy() and one.how == "swim"
	if wet != one.wet:
		one.wet = wet
		if wet:
			one.paint = a.material_override
		a.material_override = _under_water(0.0) if wet else one.paint
	a.lod_bias = 1.0 if one.held else EASY
	a.play(what if one.how != "swim" or not one.is_busy() else "swim")
	a.step(dt, Vector2(a.position.x - from.x, a.position.z - from.z).length() / a.scale.x)


## What they do while nobody is there.
func _busy_with(one: One) -> String:
	if not one.acts.is_empty():
		var whole: float = one.acts.reduce(func(sum: float, each: Array) -> float: return sum + each[1], 0.0)
		var at := fmod(one.node.clock, whole)
		for each: Array in one.acts:
			at -= each[1]
			if at < 0.0:
				return each[0] if each[0] != "" else "rest"
	return one.act if one.act != "" else "rest"


## The paint for somebody seen through the surface of water at this height in this node's own space, as in Critters.
func _under_water(height: float) -> ShaderMaterial:
	if _under == null:
		_under = ShaderMaterial.new()
		_under.shader = load("res://look/shaders/under.gdshader")
	_under.set_shader_parameter("level", (global_transform * Vector3(0, height, 0)).y)
	return _under


func _speed(one: One) -> float:
	return float(one.node.about.get("speed", 0.4)) * one.node.scale.x * one.pace


func _go_on(one: One, dt: float) -> void:
	var next: Variant = one.path[0]
	var aim: Vector3 = _middle.call(next) if next is Vector2i else next
	var here := one.node.position
	if next is Vector2i and one.path.size() == 1 and keep_off.has(next):  # Somebody else is there. This will do.
		one.path = []
		_arrive(one)
		return
	if one.how == "go" and absf(aim.y - here.y) > HOPS:
		one.hop = {"from": here, "to": aim, "t": 0.0}
		one.node.rotation.y = atan2(aim.x - here.x, aim.z - here.z)
		return
	var gap := Vector3(aim.x - here.x, 0, aim.z - here.z)
	if gap.length() > 0.02:
		one.node.rotation.y = lerp_angle(one.node.rotation.y, atan2(gap.x, gap.z), 1.0 - exp(-dt * 7.0))
	one.node.position = here.move_toward(aim, dt * _speed(one))
	if one.node.position.distance_to(aim) < 0.01:
		_past(one)


func _hop_on(one: One, dt: float) -> void:
	var h := one.hop
	h.t = minf(1.0, h.t + dt / 0.42)
	one.node.position = (h.from as Vector3).lerp(h.to, smoothstep(0.0, 1.0, h.t)) + Vector3(0, sin(h.t * PI) * (0.12 + absf(h.to.y - h.from.y) * 0.4), 0)
	if h.t >= 1.0:
		one.hop = {}
		_past(one)


func _past(one: One) -> void:
	if one.path.is_empty():
		return
	var at: Variant = one.path.pop_front()
	if at is Vector2i:
		one.tile = at
	if one.path.is_empty():
		_arrive(one)


func _arrive(one: One) -> void:
	one.how = "go"
	var then := one.then
	one.then = Callable()
	if then.is_valid():
		then.call()


## Once, and not right up to them.
func _come_nearer(one: One, off: float, person: Vector3) -> void:
	if one.came or off < COMES or off > SEES - 1.0 or one.wait > 0.0 or one.tile == NOWHERE:
		return
	one.came = true
	_shuffle(one, person, func(gap: float) -> bool: return gap < off - 0.4 and gap > COMES * 0.8)


func _keep_away(one: One, off: float, person: Vector3) -> void:
	if one.keeps <= 0.0 or off >= one.keeps or one.wait > 0.0 or one.tile == NOWHERE:
		return
	one.wait = 1.5
	one.came = true
	_shuffle(one, person, func(gap: float) -> bool: return gap > off + 0.4)


## To a free tile beside where they belong, if there is one that will do.
func _shuffle(one: One, person: Vector3, will_do: Callable) -> void:
	var at := one.left
	var best := one.tile
	var most := -INF
	for x in range(-ROOM, ROOM + 1):
		for y in range(-ROOM, ROOM + 1):
			var t := at + Vector2i(x, y)
			if t == one.tile or not _open.call(t) or keep_off.has(t) or ones.values().any(func(o: One) -> bool: return o != one and o.tile == t):
				continue
			var gap := (_middle.call(t) as Vector3).distance_to(person)
			if will_do.call(gap) and -absf(gap - 2.0) > most:
				most = -absf(gap - 2.0)
				best = t
	if best != one.tile and go(one.id, best):
		one.left = at
