class_name Batch
extends Node3D
## Draws many things that are standing still as one, because a phone slows down with the number of separate things
## more than with their detail. While a thing moves, its group is drawn separately again.
## A group is a strip of the home from side to side, so that those further off can be drawn from their simpler copies.

const GROUPS := 6
const FRONT := 2.0  ## Where the first strip ends, towards the sea.
const DEEP := 2.6  ## How deep each strip is.
const FULL := 12000  ## Triangles in a strip, above which what is finer than a few millimetres is left out of it.
const CALM := 1.0  ## Seconds without change before a group is joined up.

var _groups: Array[Dictionary] = []
var _in := {}  ## The group each thing is in, by uid.
var held := {}  ## Things in the hand. They are never joined.


func _init(look: Look) -> void:
	for i in GROUPS:
		var whole := MeshInstance3D.new()
		whole.material_override = look.joined
		whole.visible = false
		Look.lighten_shadow(whole)
		add_child(whole)
		_groups.append({"whole": whole, "wait": 0.0, "parts": [], "job": {}, "done": false})


func _exit_tree() -> void:
	for g in _groups:
		_drop(g)


## Something about this thing is about to change, or it is about to move.
func disturb(uid: int) -> void:
	if _in.has(uid):
		_open(_groups[_in[uid]])
		_in.erase(uid)


## Which strip a place at home is in.
static func strip(z: float) -> int:
	return clampi(ceili((FRONT - z) / DEEP), 0, GROUPS - 1)


## Its things are drawn one by one again, until it has been calm for a while.
func _open(g: Dictionary) -> void:
	g.wait = CALM
	_drop(g)
	if g.done:
		g.done = false
		g.whole.visible = false
		g.whole.mesh = null
		Look.shade_of(g.whole).mesh = null
		for thing: Variant in g.parts:  # At once, or the whole group would be missing for one frame.
			if is_instance_valid(thing):
				_show_parts(thing, true)
	g.parts = []


## Call every frame. `things` is uid to node, all children of the same parent as this. Returns whether there was
## anything left to do.
func step(dt: float, things: Dictionary) -> bool:
	if _in.size() < things.size():
		for uid: int in things:
			if not _in.has(uid):
				_in[uid] = strip(things[uid].position.z)
				_open(_groups[_in[uid]])
	for i in GROUPS:
		var g := _groups[i]
		if g.done:
			continue
		if g.wait == CALM:
			for uid: int in things:
				if _in.get(uid, -1) == i:
					_show_parts(things[uid], true)
		g.wait -= dt
	for i in GROUPS:
		var g := _groups[i]
		if g.done or g.wait > 0.0:
			continue
		if g.job.is_empty():
			_begin(g, i, things)
		elif WorkerThreadPool.is_task_completed(g.job.task):
			_finish(g)
		return true  # A little each frame, so that joining never shows as a stutter.
	return _groups.any(func(g: Dictionary) -> bool: return not g.done)


func _show_parts(thing: Node3D, on: bool) -> void:
	for part in thing.get_children():
		if part is MeshInstance3D:
			part.layers = 1 if on else 0


## The joining itself is done beside the game, so that it never shows as a stutter.
func _begin(g: Dictionary, i: int, things: Dictionary) -> void:
	var from := []
	for uid: int in things:
		if _in.get(uid, -1) != i or not things[uid].visible or held.has(uid):
			continue
		g.parts.append(things[uid])
		for part in things[uid].get_children():
			if part is MeshInstance3D and part.mesh and part.mesh.get_surface_count() > 0:
				# Reading the improved copies from their files can wait for the other thread. Anything else has to be asked for here.
				from.append([part.mesh if part.mesh.has_meta("from") else Better.parts_of(part.mesh), things[uid].transform * part.transform])
	if from.is_empty():
		g.done = true
		return
	var whole := Join.new()
	whole.shaded = true
	g.job = {"whole": whole, "task": WorkerThreadPool.add_task(func() -> void:
		var read := {}
		for each: Array in from:
			if each[0] is Mesh:
				if not read.has(each[0]):
					read[each[0]] = Better.parts_of(each[0])
				each[0] = read[each[0]]
		whole.least = _least(from)
		for each: Array in from:
			whole.add_parts(each[0], each[1])
		whole.prepare()
		whole.copies())}


## How fine the detail of a strip has to be: all of it, unless so much stands there that a phone would slow down. Even
## then it is less than anyone sees from where the camera can go.
static func _least(from: Array) -> float:
	for off: float in [0.0, Join.STEPS[0]]:
		var count := 0
		for each: Array in from:
			count += Join.finest(each[0], off).size() / 3
		if count <= FULL:
			return off
	return Join.STEPS[1]


func _drop(g: Dictionary) -> void:
	if not g.job.is_empty():
		WorkerThreadPool.wait_for_task_completion(g.job.task)
		g.job = {}


func _finish(g: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(g.job.task)
	g.whole.mesh = g.job.whole.mesh()
	Look.shade_of(g.whole).mesh = Look.shade_mesh(g.whole.mesh)
	g.whole.visible = true
	for thing: Node3D in g.parts:
		_show_parts(thing, false)
	g.job = {}
	g.done = true
