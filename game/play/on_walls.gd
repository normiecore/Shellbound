class_name OnWalls
extends Node
## Hanging things up by hand. The rules are in core/hanging.gd. Something that can hang goes to a wall when it is held over a
## bare bit of one, and turns into its hanging self in the hand; held over the floor it is as it always was. Things that
## only hang look for the nearest wall.

const NEAR := 0.52  ## Metres. How close to the middle of a place on a wall it has to be held to go there.
const FAR := 3.2  ## The same for what goes nowhere else.
const OUT := 0.14  ## How far from the wall it is held.
const LOW_ENOUGH := 1.06  ## Nothing hangs behind what is taller than this.

var game: Node
var _stood := 0  ## What House went by when it was last looked at.


func _init(main: Node) -> void:
	game = main


## It is about to be in the hand.
func lifted(job: Dictionary) -> void:
	job.on_wall = false
	if job.plant or job.how in Hands.SMALL or job.get("crew", []).size() > 1 or not game.content.objects.has(job.id):
		return
	job.on_wall = game.content.layer_of(job.id) == Content.WALL
	if Hanging.can(job.id):  # From here on its name is that of the thing on the floor, and `on_wall` says where it is held.
		job.hangs = true
		job.id = Hanging.of(job.id)
		job.floor_turn = 0 if job.on_wall else int(job.turn)
		job.floor_height = job.on_wall


## The places on walls on the floor of the house that is looked into.
func places(uid: int, id := "") -> Array:
	var sim: Sim = game.sim
	return Hanging.places(sim, uid, id).filter(func(p: Array) -> bool:
		if House.is_up(p[0]) != game.hands.is_high():
			return false
		var there := sim.item_at(p[0])
		return there.is_empty() or int(there.uid) == uid or ObjectModels.height(there.id) <= LOW_ENOUGH)


func middle(tile: Vector2i, side: int) -> Vector3:
	return game.home.tile_middle(tile) + Vector3(Rims.SIDES[side].x * 0.42, Hanging.EYE, Rims.SIDES[side].y * 0.42)


## Where the feet of the drawing are, for something on that side of a tile.
func rest(tile: Vector2i, side: int) -> Vector3:
	return game.home.tile_middle(tile) + Vector3(Rims.SIDES[side].x, 0, Rims.SIDES[side].y) * game.home.gap_at(tile, side)


## The place on a wall that is meant, as [tile, side], or []. Whatever is in the hand changes to suit it.
func over(job: Dictionary) -> Array:
	if not job.has("walls"):
		return []
	var at: Vector2 = game.hands.finger - Vector2(0, Hands.ABOVE * (0.75 if job.has("hangs") else 1.0))
	var best := []
	var least := NEAR if job.has("hangs") else FAR
	var before: bool = job.how == "move" and job.moved < 10.0  # It has only just been touched, so it stays where it is.
	if before and job.has("hangs") and not Hanging.is_on_wall(game.sim, job.thing):
		return []
	for p: Array in job.walls:
		if not game.home.wall_shows(p[0], p[1]):
			continue
		var to: Vector3 = game.home.to_global(middle(p[0], p[1]))
		if game.view.is_position_behind(to):
			continue
		var spot: Vector2 = game.view.unproject_position(to)
		var metre: float = maxf(1.0, spot.distance_to(game.view.unproject_position(to + game.view.global_basis.x)))
		var gap := spot.distance_to(at) / metre - (0.10 if job.on_wall and p[0] == job.tile and p[1] == int(job.turn) else 0.0)
		if before:
			gap = 0.0 if p[0] == Sim.tile_of(job.thing) and p[1] == int(job.thing.turn) else INF
		if gap < least:
			least = gap
			best = p
	if job.has("hangs") and best.is_empty() == job.on_wall:
		_change(job, not best.is_empty())
	return best


func _change(job: Dictionary, up: bool) -> void:
	if up:
		job.floor_turn = int(job.turn)
	else:
		job.turn = job.floor_turn
	job.on_wall = up
	var id: String = Hanging.MARK + job.id if up else job.id
	var node: Node3D = job.node
	if job.how == "move":
		job.node = game.home.show_as(int(job.uid), id)
	else:
		for part in node.get_children():
			part.queue_free()
		var part: MeshInstance3D = game.look.put_mesh(ObjectModels.whole(id, FurnitureModels.dye_of(game.sim.next_stored(job.id))), node)
		if job.get("fresh", false):
			part.set_instance_shader_parameter("ghost", 1.0)
	# What is in the hand stays where it is seen. Its feet are further down on a wall than on the floor.
	job.at.y += -0.75 if up else 0.75
	job.last = job.at
	game.sound.effect("tap", 1.25 if up else 1.0, 0.5)
	game.buzz(0.15)


## It is let go. Its name is that of what it has become.
func settle(job: Dictionary) -> void:
	if job.has("hangs") and job.on_wall:
		job.id = Hanging.MARK + job.id


## Hangs up what is in the hand as near as can be to another. Returns whether there was a wall for it.
func put_beside(job: Dictionary, near: Vector3) -> bool:
	var least := INF
	for p: Array in job.get("walls", []):
		var gap: float = rest(p[0], p[1]).distance_to(near) + (0.0 if game.home.wall_shows(p[0], p[1]) else 30.0)
		if gap < least:
			least = gap
			job.tile = p[0]
			job.turn = p[1]
	job.on_wall = least < INF
	return job.on_wall


## Walks up to something on a wall and faces it, right in front of it if there is nothing in the way.
func go(thing: Dictionary, then: Callable) -> void:
	var tile := Sim.tile_of(thing)
	var arrived := func() -> void:
		var node: Node3D = game.home.things.get(int(thing.uid))
		if game.sim.by_uid(int(thing.uid)).is_empty() or node == null:
			return
		var to: Vector3 = middle(tile, int(thing.turn)) - game.person.position
		var yaw: float = game.person.rotation.y
		game.person.create_tween().tween_property(game.person, "rotation:y", yaw + wrapf(atan2(to.x, to.z) - yaw, -PI, PI), 0.16)
		then.call()
	var aside: Array[Vector2i] = []
	if Hanging.of(thing.id) == "keepsake_shelf":
		aside = _aside(tile, int(thing.turn))
	if not aside.is_empty():
		game.walker.go(aside, false, arrived)
	elif game.open_at_home(tile):
		game.walker.go([tile] as Array[Vector2i], false, arrived)
	else:
		game.walker.go([tile] as Array[Vector2i], true, arrived)


## Where to stand to the left or right of something on a wall, for what is looked at from the front while it is filled.
func _aside(tile: Vector2i, side: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for along: Vector2i in [Rims.SIDES[posmod(side + 1, 4)], Rims.SIDES[posmod(side + 3, 4)]]:
		if game.open_at_home(tile + along) and game.sim.terrace_of(tile + along) == game.sim.terrace_of(tile) and House.can_cross(game.sim, tile, along):
			out.append(tile + along)
	return out


## Whether the walls inside are in the way: something is carried that doesn't hang on one, and where it goes has to be seen.
func wants_low() -> bool:
	return game.hands.busy() and not game.hands.carrying.has("walls")


## Whatever took a wall away, what hung on it is seen to.
func step(_dt: float) -> void:
	if _stood == House._stood or game.hands.busy() or game.build.stroke != null:
		return
	_stood = House._stood
	sweep(false)


## Whatever hung on a wall that has just been taken away goes into the satchel. Undo in Build brings back both.
func sweep(joined := true) -> void:
	var gone := Inner.astray(game.sim) + Hanging.astray(game.sim)
	if gone.is_empty():
		return
	var called: String = game.content.name_of(gone[0].id).to_lower()
	game.build.things._carry_out({"stow": gone})
	if joined:
		game.build.undo.join_before()
	game.hud.bump()
	var say: Dictionary = game.content.said.walls
	_say.call_deferred((say.astray as String).format({"thing": called}) if gone.size() == 1 else say.astray_all)


func _say(what: String) -> void:
	game.hud.say(what, 5.0)


## Why nothing in the hand can be hung anywhere, and what would help.
func why_not(id := "") -> String:
	if Hanging.wants(id) == "window":
		return game.content.said.parlour["own_window" if game.rooms.on() else "no_window"]
	var say: Dictionary = game.content.said.walls
	if game.rooms.on():
		return say.no_wall_room
	return say.no_wall if House.at(game.sim, game.walker.tile).is_empty() else say.no_wall_left
