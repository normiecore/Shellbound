class_name SmallCrabs
extends Node3D
## The small crabs as they are seen, at home or on a beach: where they go, what they are up to, and how they show it.
## Every habit is put together from a few shared parts: go beside a thing, climb on it, follow somebody, and hold a pose.
## It does not know about touches (play/crabs.gd does) or about growing (core/crabs.gd does).

const SPEED := 1.5
const LAID := 0.03

## What each kind likes to do: where it goes, how it holds itself there, and for how many seconds.
## Where: "thing" is beside a thing with one of these tags or ids, "on" is on top of one, "plant" is beside a plant,
## "person" is beside the player, "here" is any free spot nearby. `when` limits it to one kind of light.
const HABITS := {
	"biscuit": {"where": "person", "when_doing": ["sit", "floor", "eat"], "else": ["thing", ["table", "seat", "food"]], "pose": "peer", "for": 9.0},
	"pebble": {"where": "thing", "of": ["flat_stone", "path", "water_bowl", "pot"], "pose": "hide", "for": 16.0},
	"dapple": {"where": "here", "pose": "nap", "for": 20.0},
	"button": {"where": "here", "pose": "count", "for": 14.0, "prop": "beads"},
	"reed": {"where": "on", "of": ["fence", "table", "pot", "flat_stone"], "pose": "proud", "for": 14.0},
	"mudpie": {"where": "here", "pose": "dig", "for": 7.0, "prop": "mound"},
	"moss": {"where": "person", "when_doing": ["water"], "else": ["thing", ["water", "damp"]], "pose": "peer", "for": 8.0},
	"straw": {"where": "here", "pose": "lean", "for": 14.0},
	"barnacle": {"where": "here", "pose": "wait", "for": 22.0},
	"teacup": {"where": "person", "pose": "tip", "for": 7.0},
	"berry": {"where": "plant", "pose": "nap", "for": 18.0},
	"bottle": {"where": "here", "pose": "glint", "for": 12.0, "prop": "star", "when": ["dawn", "day", "dusk"]},
	"thimble": {"where": "on", "of": ["washing_line"], "pose": "proud", "for": 18.0},
	"fernlet": {"where": "here", "pose": "sway", "for": 10.0},
	"thistle": {"where": "person", "pose": "back", "for": 7.0},
	"bell": {"where": "here", "pose": "sway", "for": 6.0},
	"garden": {"where": "plant", "pose": "peer", "for": 11.0},
	"ember": {"where": "thing", "of": ["fire", "lamp"], "pose": "nap", "for": 18.0},
	"frost": {"where": "thing", "of": ["water"], "pose": "wait", "for": 12.0},
	"musicbox": {"where": "here", "pose": "play", "for": 6.0},
	"moonmilk": {"where": "person", "pose": "wait", "for": 5.0, "when": ["night", "dusk"]},
	"stargazer": {"where": "here", "pose": "point", "for": 12.0, "when": ["night", "dusk", "dawn"]},
	"lantern_keeper": {"where": "thing", "of": ["lamp"], "pose": "proud", "for": 6.0, "when": ["night", "dusk"]},
	"little_giant": {"where": "here", "pose": "copy", "for": 20.0},
}
const TRY_ON := ["pot", "cup", "hat"]


## One small crab.
class Pal:
	var c := {}  ## Its place in the saved home.
	var node: Node3D  ## Where it stands and which way it faces.
	var whole: MeshInstance3D  ## Holds its pose. A single mesh, for the times when nothing special happens.
	var shell: MeshInstance3D  ## Its shell and its body apart, for coming out and moving house.
	var body: MeshInstance3D
	var prop: MeshInstance3D
	var tile := Vector2i.ZERO
	var path: Array[Vector2i] = []
	var hop := {}  ## {from, to, t, high, secs}, in the home's own space.
	var perch := {}  ## What it is sitting on: {uid, at, thing_at}.
	var pose := ""
	var next := {}  ## What to do on getting there: {face, pose, for, on, prop}.
	var wait := 0.0
	var since := 0.0  ## Seconds in this pose.
	var yaw := 0.0
	var joy := 0.0
	var squash := 0.0
	var held := false  ## Somebody else is moving it: a hand, or a scene.
	var stay := false  ## Keeps where it is, as when it is about to be petted.
	var walking := 0.0
	var turn := 0  ## Counts the things it has gone to, so that it goes round them all.
	var offset := Vector3.ZERO  ## Out of the way of somebody's feet.
	var looks := ""
	var stuck := 0.0  ## Seconds until it looks again for somewhere to stand, when there was nowhere.

	func size() -> float:
		return SmallCrabModels.size_of(c.age)

	func middle() -> Vector3:
		return node.global_transform * Vector3(0, 0.25 * size(), 0)


var pals: Array[Pal] = []
var home: Home  ## Null on a beach.
var flower := Color("f3a0b4")  ## What the garden crab grows.
var went: Callable  ## (pal, where to, what then): told of every walk, so that friends' phones can show the same.
var rung: Callable  ## (pal, what): a sound it makes by itself.
var _look: Look
var _rules: Crabs
var _middle: Callable
var _open: Callable
var _find: Callable  ## (from, ends, avoid) to a path.
var _shade := MultiMeshInstance3D.new()
var _now := {"ahead": {}, "taken": {}}  ## What is going on around them this frame, see step(). A friend's phone can say where one goes before the first.
var _tops := {}
static var _props := {}


func build(look: Look, rules: Crabs, middle: Callable, open: Callable, find: Callable, at_home: Home = null) -> void:
	_look = look
	_rules = rules
	_middle = middle
	_open = open
	_find = find
	home = at_home
	# All their soft shadows on the ground are one draw.
	var patch := Contact.new()
	patch.add(Transform3D.IDENTITY, Vector2(0.44, 0.40), 0.78)
	patch.finish()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = patch.mesh
	many.instance_count = 8
	many.visible_instance_count = 0
	_shade.multimesh = many
	_shade.material_override = patch.material_override
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 40, 40))
	add_child(_shade)
	patch.free()


# --- Who is here --------------------------------------------------------------------------------------------------


func find_pal(uid: int) -> Pal:
	for p in pals:
		if int(p.c.uid) == uid:
			return p
	return null


## Makes those on show match `list`. Someone new appears near `near`.
func show_these(list: Array, near: Vector2i) -> void:
	for p: Pal in pals.duplicate():
		if not list.any(func(c: Dictionary) -> bool: return int(c.uid) == int(p.c.uid)):
			remove(p)
	for c: Dictionary in list:
		var p := find_pal(int(c.uid))
		if p == null:
			add(c, free_near(near))
		else:
			p.c = c
			_dress(p)


func add(c: Dictionary, tile: Vector2i) -> Pal:
	var p := Pal.new()
	p.c = c
	p.node = Node3D.new()
	add_child(p.node)
	p.tile = tile
	p.node.position = _middle.call(tile)
	p.yaw = randf() * TAU
	p.wait = randf_range(0.5, 4.0)
	pals.append(p)
	_dress(p)
	return p


func remove(p: Pal) -> void:
	pals.erase(p)
	p.node.queue_free()


## Gives it the right mesh for its age, shell and glaze.
func _dress(p: Pal) -> void:
	var looks := "%s %s %s %d %s" % [p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), flower.to_html() if p.c.kind == "garden" else ""]
	if looks == p.looks:
		return
	p.looks = looks
	var mesh := SmallCrabModels.get_mesh(p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), "all", flower)
	if p.whole == null:
		p.whole = _look.put_mesh(mesh, p.node)
	p.whole.mesh = mesh
	p.whole.scale = Vector3.ONE * p.size()


## The shell and the body as separate things, or one crab again.
func take_apart(p: Pal, apart: bool) -> void:
	if apart == (p.shell != null):
		return
	p.whole.visible = not apart
	if apart:
		p.shell = _look.put_mesh(SmallCrabModels.get_mesh(p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), "shell", flower), p.node)
		p.body = _look.put_mesh(SmallCrabModels.get_mesh(p.c.kind, p.c.age, p.c.shell, int(p.c.glaze), "body", flower), p.node)
		p.shell.scale = Vector3.ONE * p.size()
		p.body.scale = Vector3.ONE * p.size()
	else:
		if p.shell.get_parent() == p.node:  # Otherwise it has been left behind for the next one.
			p.shell.queue_free()
		p.body.queue_free()
		p.shell = null
		p.body = null


## Tiles with a crab on them, or that one is going to.
func tiles(but: Pal = null) -> Dictionary:
	var out := {}
	for p in pals:
		if p != but:
			out[p.tile] = true
			if not p.path.is_empty():
				out[p.path[-1]] = true
	return out


func is_free(tile: Vector2i, but: Pal = null) -> bool:
	return _open.call(tile) and not tiles(but).has(tile) and not _now.get("taken", {}).has(tile) and tile != _now.get("tile", Vector2i(-99, 0))


func free_near(tile: Vector2i, but: Pal = null, least := 0) -> Vector2i:
	for r in range(least, 8):
		var ring := []
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				if maxi(absi(x), absi(y)) == r and is_free(tile + Vector2i(x, y), but):
					ring.append(tile + Vector2i(x, y))
		if not ring.is_empty():
			if but == null:
				return ring[0]
			ring.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - but.tile).length_squared() < (b - but.tile).length_squared())
			return ring[0]
	return tile


# --- Every frame --------------------------------------------------------------------------------------------------


## `now`: person (where the player is, in this space), tile, ahead (tiles they are about to step on), action, seated,
## light, crab_moving, drowsy, music, taken (tiles that belong to somebody else), roam (whether anyone goes anywhere).
func step(time: float, dt: float, now: Dictionary) -> void:
	_now = now
	for p in pals:
		p.since += dt
		p.squash = move_toward(p.squash, 0.0, dt * 2.6)
		p.joy = move_toward(p.joy, 0.0, dt)
		if not p.held:
			if not p.hop.is_empty():
				_hop_on(p, dt)
			else:
				_move(p, dt)
		_hold_pose(p, time, dt)
	_lay_shadows()


func _lay_shadows() -> void:
	var many := _shade.multimesh
	var n := 0
	for p in pals:
		if n < many.instance_count and p.node.visible:
			var at := p.node.position
			if p.held:
				continue
			var s := p.size() * (1.0 - 0.5 * clampf(p.whole.position.y * 2.0, 0.0, 1.0))
			many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(s, 1, s)), at))
			n += 1
	many.visible_instance_count = n


func _move(p: Pal, dt: float) -> void:
	var walk := not p.path.is_empty()
	p.walking = move_toward(p.walking, float(walk), dt * 6.0)
	if walk:
		_follow_path(p, dt)
		return
	if not p.perch.is_empty():
		# Whatever it sits on may be picked up or put away.
		var thing: Node3D = home.things.get(int(p.perch.uid)) if home else null
		if thing == null or not thing.visible or thing.position.distance_to(p.perch.thing_at) > 0.03:
			get_down(p)
			return
	elif p.stuck > 0.0:
		p.stuck -= dt
	elif not _open.call(p.tile):  # Something has been put down where it stood.
		var to := free_near(p.tile, p)
		if to != p.tile:
			p.tile = to
			hop_to(p, _middle.call(to), 0.35)
			return
		p.stuck = 1.0 + 0.13 * (int(p.c.uid) % 7)  # The garden is full, and looking through all of it takes a while.
	elif _now.ahead.has(p.tile) and _now.walking:
		_step_aside(p)
	var watcher: Vector3 = _now.person
	var rest: Vector3 = p.node.position
	if p.perch.is_empty():
		rest = _middle.call(p.tile)
		var clear := Shore.out_of_the_way(rest, watcher)
		p.offset = p.offset.lerp(clear - rest, 1.0 - exp(-dt * 9.0))
		p.node.position = rest + p.offset
	p.wait -= dt
	if p.wait <= 0.0 and _now.roam and not p.stay:
		_think(p)


func _follow_path(p: Pal, dt: float) -> void:
	p.offset = Vector3.ZERO
	if p.path[0] == _now.tile or not _open.call(p.path[0]):
		p.path.clear()
		p.next = {}
		p.wait = 0.6
		return
	var aim: Vector3 = _middle.call(p.path[0])
	if absf(aim.y - p.node.position.y) > 0.3:
		p.tile = p.path.pop_front()
		hop_to(p, aim, 0.45)
		return
	var gap := Vector3(aim.x - p.node.position.x, 0, aim.z - p.node.position.z)
	var stride := dt * SPEED * (1.9 if p.path.size() > 3 else 1.0)
	p.node.position.y = lerpf(p.node.position.y, aim.y, 1.0 - exp(-dt * 12.0))
	if gap.length() <= stride:
		p.node.position = Vector3(aim.x, p.node.position.y, aim.z)
		p.tile = p.path.pop_front()
		if p.path.is_empty():
			_arrive(p)
	else:
		p.node.position += gap.normalized() * stride
		p.yaw = atan2(gap.x, gap.z)


func _arrive(p: Pal) -> void:
	var n := p.next
	p.next = {}
	if n.has("on") and home and home.things.has(int(n.on)):
		var thing: Node3D = home.things[int(n.on)]
		var top := top_of(thing, int(n.on))
		if top != Vector3.INF:
			p.perch = {"uid": int(n.on), "at": top, "thing_at": thing.position}
			hop_to(p, top, 0.5)
	if n.has("face"):
		face(p, n.face)
	set_pose(p, n.get("pose", ""), n.get("for", randf_range(3.0, 7.0)), n.get("prop", ""))


func set_pose(p: Pal, pose: String, seconds: float, prop := "") -> void:
	p.pose = pose
	p.since = 0.0
	p.wait = seconds * randf_range(0.8, 1.25)
	_hold(p, prop)


func face(p: Pal, point: Vector3) -> void:
	var d := point - p.node.position
	if Vector2(d.x, d.z).length() > 0.05:
		p.yaw = atan2(d.x, d.z)


func hop_to(p: Pal, to: Vector3, high: float, secs := 0.42) -> void:
	p.hop = {"from": p.node.position, "to": to, "t": 0.0, "high": high, "secs": secs}
	p.offset = Vector3.ZERO
	var d := to - p.node.position
	if Vector2(d.x, d.z).length() > 0.2:
		p.yaw = atan2(d.x, d.z)


func _hop_on(p: Pal, dt: float) -> void:
	p.hop.t = minf(1.0, p.hop.t + dt / p.hop.secs)
	var k: float = p.hop.t
	p.node.position = p.hop.from.lerp(p.hop.to, smoothstep(0.0, 1.0, k)) + Vector3(0, sin(k * PI) * p.hop.high, 0)
	if k >= 1.0:
		p.hop = {}
		p.squash = 0.6
		if p.path.is_empty() and not p.next.is_empty():
			_arrive(p)


func get_down(p: Pal) -> void:
	p.perch = {}
	if not is_free(p.tile, p):
		p.tile = free_near(p.tile, p)
	hop_to(p, _middle.call(p.tile), 0.3)


func _step_aside(p: Pal) -> void:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var t := p.tile + d
		if is_free(t, p) and not _now.ahead.has(t) and absf(_middle.call(t).y - _middle.call(p.tile).y) < 0.3:
			p.path = [t] as Array[Vector2i]
			p.next = {"pose": p.pose if p.pose != "hide" else "", "for": maxf(p.wait, 2.0)}
			_hold(p, "")
			return


## The highest point of a thing near its middle, to sit on, in the home's own space.
func top_of(thing: Node3D, uid: int) -> Vector3:
	var id: String = _rules.sim.by_uid(uid).get("id", "")
	if not _tops.has(id):
		var best := Vector3.INF
		var solid := ObjectModels.get_mesh(id).generate_triangle_mesh()
		for x: float in [0.0, 0.12, -0.12] if id != "washing_line" else [0.55]:
			for z: float in [0.0, 0.06, -0.06, 0.12]:
				var hit := solid.intersect_ray(Vector3(x, 4.0, z), Vector3.DOWN)
				if not hit.is_empty() and (best == Vector3.INF or hit.position.y > best.y + 0.02):
					best = hit.position
		_tops[id] = best
	return thing.transform * (_tops[id] as Vector3) if _tops[id] != Vector3.INF else Vector3.INF


# --- What it does next --------------------------------------------------------------------------------------------


func go(p: Pal, to: Vector2i, next := {}) -> bool:
	if went.is_valid():
		went.call(p, to, next)
	if not p.perch.is_empty():
		p.next = next
		get_down(p)
		return true
	_hold(p, "")
	p.pose = ""
	p.next = next
	if to == p.tile:
		_arrive(p)
		return true
	var way: Array[Vector2i] = _find.call(p.tile, {to: true}, _now.ahead.merged(tiles(p)).merged(_now.taken))
	if way.is_empty():  # A crowd. They can squeeze past each other.
		way = _find.call(p.tile, {to: true}, _now.ahead.merged(_now.taken))
	if way.is_empty():
		p.next = {}
		p.wait = 2.0
		return false
	p.path = way
	return true


## Beside the player, where it will not be trodden on.
func come(p: Pal, next := {}) -> void:
	var beside := free_near(_now.tile, p, 1)
	go(p, beside, {"face": _now.person, "pose": "", "for": 3.0}.merged(next, true))


func _think(p: Pal) -> void:
	var close := _rules.closeness(p.c)
	var gap := Vector2(p.tile - (_now.tile as Vector2i)).length()
	if home == null:  # Out for a walk together.
		if gap > 2.3:
			come(p, {"for": 1.2})
		else:
			p.wait = 0.7
			if randf() < 0.25:
				_do_habit(p)
		return
	var shell := int(p.c.get("for_uid", -1))
	if shell >= 0 and home.things.has(shell) and randf() < 0.7:
		var tile := Sim.tile_of(_rules.sim.by_uid(shell))
		go(p, free_near(tile, p, 1), {"face": home.things[shell].position, "pose": "peer", "for": 12.0})
		return
	if shell < 0 and _rules.wants_shell(p.c) and randf() < 0.5:
		var at := _beside(p, ["pot", "water_bowl", "table", "crab_nook"])
		go(p, at[0] if not at.is_empty() else _somewhere(p), {"pose": "try", "for": 8.0, "prop": TRY_ON[randi() % TRY_ON.size()]})
		return
	if close == 0 and gap < 2.0 and randf() < 0.6:  # Not sure of you yet.
		go(p, _somewhere(p, 3), {"pose": "", "for": 5.0, "face": _now.person})
		return
	if close >= 2 and gap > 3.5 - 0.5 * close and randf() < 0.45 or close >= 1 and randf() < 0.12 or close == 3 and _now.seated and gap > 1.6:
		come(p, {"for": 10.0 if _now.seated else 5.0, "pose": "nap" if close == 3 and _now.seated else ""})
		return
	if randf() < 0.62 and _do_habit(p):
		return
	go(p, _somewhere(p), {"for": randf_range(2.0, 6.0)})


func _do_habit(p: Pal) -> bool:
	var h: Dictionary = HABITS.get(p.c.kind, {})
	if h.is_empty() or h.has("when") and _now.light not in h.when:
		return false
	var how := {"pose": h.pose, "for": h["for"], "prop": h.get("prop", "")}
	if h.pose == "sway" and p.c.kind == "fernlet" and not _now.music:
		return false
	match h.where:
		"here":
			go(p, _somewhere(p) if home and randf() < 0.6 else p.tile, how)
			return true
		"person":
			if not h.has("when_doing") or _now.action in h.when_doing:
				come(p, how)
				return true
			var at := _beside(p, h["else"][1])
			if at.is_empty():
				return false
			go(p, at[0], how.merged({"face": at[1]}))
			return true
		"plant", "thing":
			var at := _beside(p, h.get("of", []), h.where == "plant")
			if at.is_empty():
				return false
			go(p, at[0], how.merged({"face": at[1]}))
			return true
		"on":
			var at := _beside(p, h.of, false, true)
			if at.is_empty():
				return false
			go(p, at[0], how.merged({"on": at[2]}))
			return true
	return false


## A free tile beside one of the things with these tags or ids: [tile, where the thing is, its uid], or nothing.
## Each time it is the next one along, so in the end it goes round them all.
func _beside(p: Pal, of: Array, plants := false, alone := false) -> Array:
	if home == null:
		return []
	var sim := _rules.sim
	var found := []
	if plants:
		found = sim.state.home.plants.filter(func(t: Dictionary) -> bool: return int(t.stage) >= 1)
	else:
		found = sim.state.home.items.filter(func(t: Dictionary) -> bool:
			return t.id in of or sim.content.objects.get(t.id, {}).get("tags", []).any(func(tag: String) -> bool: return tag in of))
	if alone:  # Only one crab fits on top, and nothing else may be growing there.
		found = found.filter(func(t: Dictionary) -> bool:
			return sim.plant_at(Sim.tile_of(t)).is_empty() and not pals.any(func(o: Pal) -> bool: return o != p and int(o.perch.get("uid", -1)) == int(t.uid)))
	for i in found.size():
		p.turn += 1
		var thing: Dictionary = found[p.turn % found.size()]
		if not home.things.has(int(thing.uid)):
			continue
		var tile := Sim.tile_of(thing)
		var level := sim.terrace_of(tile)
		var spots := []
		for cell: Vector2i in [tile] if plants else sim.cells(thing.id, tile, int(thing.turn)):
			for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				if is_free(cell + d, p) and sim.terrace_of(cell + d) == level:
					spots.append(cell + d)
		if not spots.is_empty():
			return [spots[randi() % spots.size()], home.things[int(thing.uid)].position, int(thing.uid)]
	return []


func _somewhere(p: Pal, away := 0) -> Vector2i:
	for i in 12:
		var t := p.tile + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
		if is_free(t, p) and Vector2(t - (_now.tile as Vector2i)).length() >= away:
			return t
	return p.tile


# --- How it holds itself ------------------------------------------------------------------------------------------


func _hold_pose(p: Pal, time: float, dt: float) -> void:
	var t := time + int(p.c.uid) * 1.7
	var lift := 0.0
	var pitch := 0.0
	var roll := 0.0
	var tall := 1.0 + 0.018 * sin(t * 2.0)
	var beat := 0.0
	var pose := p.pose if p.path.is_empty() and p.hop.is_empty() else ""
	match pose:
		"nap":
			lift = -0.05
			tall = 0.92 + 0.02 * sin(t * 1.1)
		"hide":
			lift = -0.15
			tall = 0.97
		"dig":
			pitch = 0.24
			beat = absf(sin(t * 9.0)) * 0.04
			roll = 0.10 * sin(t * 9.0)
		"lean": roll = 0.24 + 0.05 * sin(t * 1.3)
		"tip": pitch = 0.42 * maxf(0.0, sin(p.since * 3.4)) if p.since < 1.9 else 0.0
		"sway":
			roll = 0.13 * sin(t * 2.6)
			tall += 0.05
		"peer": pitch = 0.16 * maxf(0.0, sin(t * 1.4))
		"point": pitch = -0.34 + 0.03 * sin(t * 1.5)
		"proud": tall += 0.03
		"count": pitch = 0.22 * maxf(0.0, sin(t * 2.1))
		"try":
			roll = 0.10 * sin(p.since * 7.0) * float(fmod(p.since, 3.0) < 1.4)
			pitch = -0.08
		"copy":  # Whatever the big one does, a moment later.
			beat = 0.05 * maxf(0.0, sin((t - 1.0) * 5.0)) if _now.crab_moving else 0.0
			lift = -0.05 if _now.drowsy else 0.0
		"play":
			roll = 0.08 * sin(t * 6.0)
			if p.since - dt <= 0.4 and p.since > 0.4 and rung.is_valid():
				rung.call(p, "bar")
		"held":
			roll = 0.12 * sin(t * 8.0)
	if p.walking > 0.01:
		beat += absf(sin(t * 13.0)) * 0.035 * p.walking
		roll += sin(t * 13.0) * 0.07 * p.walking
	if p.joy > 0.0:
		beat += absf(sin(p.joy * 8.5)) * 0.17
		roll += 0.16 * sin(p.joy * 17.0)
	var squeeze := 0.20 * sin(p.squash * PI) * p.squash
	var k := 1.0 - exp(-dt * 11.0)
	var s := p.size()
	p.whole.position = Vector3(0, lerpf(p.whole.position.y, (lift + LAID * 0.0) * s, k) if beat == 0.0 else (lift * s + beat), 0)
	p.whole.rotation = Vector3(lerpf(p.whole.rotation.x, pitch, k), 0, lerpf(p.whole.rotation.z, roll, k))
	p.whole.scale = Vector3(s * (1.0 + squeeze * 0.5), s * (tall - squeeze), s * (1.0 + squeeze * 0.5))
	var yaw := p.yaw + (PI if pose == "back" else 0.0)
	p.node.rotation.y = lerp_angle(p.node.rotation.y, yaw, 1.0 - exp(-dt * 9.0))
	if p.prop:
		_move_prop(p, t)


func _move_prop(p: Pal, t: float) -> void:
	var s := p.size()
	match p.prop.name.rstrip("0123456789"):
		"star":
			var k := fposmod(t, 2.4) / 0.9
			p.prop.visible = k < 1.0
			p.prop.scale = Vector3.ONE * maxf(0.01, sin(k * PI) * 0.6)
		"mound": p.prop.scale = Vector3.ONE * clampf(p.since * 0.4, 0.05, 1.0)
		"beads", "food": pass
		_:  # Something it is trying on for size.
			p.prop.position = Vector3(0, p.whole.position.y + 0.40 * s, -0.10 * s)
			p.prop.rotation = Vector3(-0.35, 0, p.whole.rotation.z * 2.4)


## Something it has with it, or nothing.
func _hold(p: Pal, what: String, mesh: Mesh = null) -> void:
	if p.prop:
		p.prop.queue_free()
		p.prop = null
	if what == "":
		return
	if what == "star":
		p.prop = Shore._star()
		p.node.add_child(p.prop)
		p.prop.position = Vector3(0.06, 0.50, 0.05) * p.size()
	else:
		p.prop = _look.put_mesh(mesh if mesh else _prop(what), p.node)
		p.prop.position = Vector3(0, 0, 0.62 * p.size())
	p.prop.name = what


## Holds up something to eat for a few seconds.
func eat(p: Pal, mesh: Mesh) -> void:
	set_pose(p, "count", 3.0)
	_hold(p, "food", mesh)


static func _prop(what: String) -> ArrayMesh:
	if not _props.has(what):
		var m := MeshKit.new(5)
		match what:
			"beads":
				for i in 4:
					m.ball(Vector3(-0.21 + i * 0.14, 0.035, 0.03 * (i % 2)), Vector3(0.05, 0.035, 0.05), Color(["f4ead2", "6fa0a8", "d9694a", "e9b44c"][i]), 7, 4)
			"mound": m.ball(Vector3(0, 0.0, 0.05), Vector3(0.15, 0.08, 0.12), Color("8a6a50"), 9, 4, 0.12)
			"hat":
				m.ball(Vector3(0, 0.02, 0), Vector3(0.24, 0.03, 0.24), Color("f2b632"), 12, 4)
				m.ball(Vector3(0, 0.05, 0), Vector3(0.15, 0.12, 0.15), Color("f2b632"), 11, 6)
			"pot": m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.16, 0), Vector3(0, 0.20, 0)], [0.17, 0.12, 0.10], Color("c9714f"), 10, 3)
			"cup":
				m.tube([Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), Vector3(0, 0.15, 0)], [0.15, 0.11, 0.05], Color("fbf5e8"), 10, 3)
				m.tube([Vector3(0.13, 0.03, 0), Vector3(0.21, 0.06, 0), Vector3(0.12, 0.11, 0)], [0.018, 0.018, 0.018], Color("6fa0a8"), 5, 5)
		var seen: Variant = MeshKit.seen
		MeshKit.seen = null
		_props[what] = m.mesh()
		MeshKit.seen = seen
	return _props[what]
