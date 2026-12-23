class_name Batch
extends Node3D
## Draws many things that are standing still as one, because a phone slows down with the number of separate things
## more than with their detail. While a thing moves, its group is drawn separately again.

const GROUPS := 4
const CALM := 1.0  ## Seconds without change before a group is joined up.

var _groups: Array[Dictionary] = []
var held := {}  ## Things in the hand. They are never joined.


func _init(look: Look) -> void:
	for i in GROUPS:
		var whole := MeshInstance3D.new()
		whole.material_override = look.joined
		whole.visible = false
		add_child(whole)
		_groups.append({"whole": whole, "wait": 0.0, "parts": [], "job": {}, "done": false})


func _exit_tree() -> void:
	for g in _groups:
		_drop(g)


## Something in this thing's group is about to change or move.
func disturb(uid: int) -> void:
	var g := _groups[uid % GROUPS]
	g.wait = CALM
	_drop(g)
	if g.done:
		g.done = false
		g.whole.visible = false
		g.whole.mesh = null
		for thing: Variant in g.parts:  # At once, or the whole group would be missing for one frame.
			if is_instance_valid(thing):
				_show_parts(thing, true)
	g.parts = []


## Call every frame. `things` is uid to node, all children of the same parent as this. Returns whether there was
## anything left to do.
func step(dt: float, things: Dictionary) -> bool:
	for i in GROUPS:
		var g := _groups[i]
		if g.done:
			continue
		if g.wait == CALM:
			for uid: int in things:
				if uid % GROUPS == i:
					_show_parts(things[uid], true)
		g.wait -= dt
		if g.wait > 0.0:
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
		if uid % GROUPS != i or not things[uid].visible or held.has(uid):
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
	g.job = {"whole": whole, "task": WorkerThreadPool.add_task(func() -> void:
		var read := {}
		for each: Array in from:
			if each[0] is Mesh:
				if not read.has(each[0]):
					read[each[0]] = Better.parts_of(each[0])
				each[0] = read[each[0]]
			whole.add_parts(each[0], each[1])
		whole.copies())}


func _drop(g: Dictionary) -> void:
	if not g.job.is_empty():
		WorkerThreadPool.wait_for_task_completion(g.job.task)
		g.job = {}


func _finish(g: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(g.job.task)
	g.whole.mesh = g.job.whole.mesh()
	g.whole.visible = true
	for thing: Node3D in g.parts:
		_show_parts(thing, false)
	g.job = {}
	g.done = true
