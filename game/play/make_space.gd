class_name SpacePlay
extends Node
## What stands in the way of something large shivers as that is held over it, and hops aside when it is let go. The rules
## are in core/make_space.gd.

const LAST := 1.4  ## Metres. A clear place this much further away is still the better one.

var game: Node
var _aside := {}  ## Tiles where something would have to make way.
var _over: Variant = null
var _last := {}  ## {uid, was}: the last large thing that others made way for.


func _init(main: Node) -> void:
	game = main


## Adds the places that would only do if something made way.
func begin(job: Dictionary) -> void:
	_aside = {}
	_over = null
	_last = {}
	if job.plant or job.how not in ["made", "stored"] or job.get("on_wall", false) and not job.has("hangs"):
		return
	var sim: Sim = game.sim
	if not job.fits.is_empty() and not MakeSpace.is_large(sim, job.id):
		return
	for level: String in sim.state.home.terraces:
		for t in sim.tiles_of(level):
			if game.hands.is_high() and not House.at(sim, t).is_empty():  # From upstairs, the room below is out of sight.
				continue
			if t not in job.fits and MakeSpace.would_fit(sim, job.id, t, job.turn):
				job.fits.append(t)
				_aside[t] = true


func cost(_job: Dictionary, tile: Vector2i) -> float:
	return LAST if _aside.has(tile) else 0.0


func over(job: Dictionary) -> void:
	if job.tile == _over:
		return
	_over = job.tile
	if _over == null or job.stow or job.get("on_wall", false) or not _aside.has(_over):
		return
	for thing: Dictionary in MakeSpace.in_the_way(game.sim, job.id, _over, job.turn):
		game.home.pop(int(thing.uid), 0.09, false)


## Before it is set down. Returns what `shuffle` needs afterwards, or {}.
func clear(job: Dictionary) -> Dictionary:
	if job.get("on_wall", false) or not _aside.has(job.tile) or job.how not in ["made", "stored"]:
		return {}
	var was := {}
	for uid: int in game.home.things:
		was[uid] = game.home.things[uid].position
	for thing: Dictionary in MakeSpace.in_the_way(game.sim, job.id, job.tile, job.turn):
		game.chores.finish_now(int(thing.uid))
	var out := MakeSpace.clear(game.sim, job.id, job.tile, job.turn, game.clock.now(), game.furniture.put_away)
	out.from = was
	return out


## Everything hops from where it stood to where it stands now.
func shuffle(done: Dictionary) -> void:
	_aside = {}
	if done.is_empty():
		return
	var late := 0.0
	for uid: int in done.from:
		if not game.home.things.has(uid):
			continue
		var node: Node3D = game.home.things[uid]
		var to := node.position
		var from: Vector3 = done.from[uid]
		if from.distance_to(to) < 0.01:
			continue
		var t: Tween = game.home.move(uid)
		game.home.falling[uid] = true  # Neither a touch nor the shock of the landing stops it on the way.
		node.position = from
		t.tween_interval(late)
		t.tween_method(func(k: float) -> void: node.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 0.55, 0), 0.0, 1.0, 0.38).set_trans(Tween.TRANS_SINE)
		t.tween_callback(func() -> void: game.home.falling.erase(uid))
		late = minf(late + 0.05, 0.5)
	if not done.stowed.is_empty():
		game.hud.bump()
		var names := []
		for id: String in done.stowed:
			var called: String = game.content.name_of(id).to_lower()
			if called not in names:
				names.append(called)
		var said: String = names[0]
		if names.size() == 2:
			said = "%s and %s" % names
		elif names.size() > 2:
			said = "%s and %d more" % [names[0], done.stowed.size() - 1]
		game.hud.say(game.words.space.stowed % said, 5.0)


## Things made way for this one, and it can all be put back as it was.
func keep(done: Dictionary, thing: Dictionary) -> void:
	_last = {} if done.is_empty() else {"uid": int(thing.uid), "was": done.was}


func can_undo(uid: int) -> bool:
	return _last.get("uid", -1) == uid


func undo() -> void:
	var large: Dictionary = game.sim.by_uid(int(_last.uid))
	var was: Array = _last.was
	_last = {}
	if large.is_empty():
		return
	var from := {}
	for uid: int in game.home.things:
		from[uid] = game.home.things[uid].position
	game.chores.finish_now(int(large.uid))
	game.furniture.put_away(large)
	MakeSpace.undo(game.sim, large, was, game.clock.now())
	game.home.refresh()
	game.hud.bump()
	game.sound.effect("pick", 0.9, 0.7)
	for uid: int in from:
		if game.home.things.has(uid) and from[uid].distance_to(game.home.things[uid].position) > 0.01:
			game.arrange._hop(uid, from[uid])
