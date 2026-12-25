class_name CrabPlay
extends Node
## What the player does with the small crabs: meeting one on a beach, petting, carrying and feeding those at home, putting
## out a bigger shell and watching them move house, and opening the book. The rules are in core/crabs.gd, how they behave
## by themselves is in world/small_crabs.gd, and the book is ui/crab_book.gd.

const TUNES := {  ## Semitones above C, one after another. The rarer, the longer it goes on.
	"common": [0, 4, 7], "uncommon": [0, 4, 7, 12, 11], "rare": [-5, 0, 4, 7, 12, 16, 19],
	"once_in_a_tide": [-5, 0, 4, 7, 11, 12, 16, 19, 24, 19, 24],
}
const BAR := [7, 11, 14, 11, 16, 14]  ## All the music-box crab remembers.
const OWN_ANSWER := {"teacup": "tip", "stargazer": "point", "reed": "proud", "thimble": "proud", "fernlet": "sway", "musicbox": "play",
	"bottle": "glint", "thistle": "back", "little_giant": "copy", "mudpie": "dig"}  ## What some do besides, once they know you.
const BETWEEN := 25.0  ## Seconds of quiet before a second line moves house in one visit. It takes over the picture.
const CALM := 1.2
const GROWING := 2.6  ## Seconds a shell rocks before its crab comes out bigger.
const PLACES := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]

var game: Node
var rules: Crabs:
	get: return game.sim.crabs
var at_home: SmallCrabs
var ashore: SmallCrabs
var shell: Node3D  ## The one on this beach that is not empty.
var spare: Node3D  ## A bigger one lying empty.
var book: CrabBook
var _shell_tile := Vector2i(-99, 0)
var _spare_tile := Vector2i(-99, 0)
var _here: Dictionary = {}  ## Who is waiting.
var _where := ""  ## The place they count as living at: this beach, or the iceberg aground beside it.
var _on_beach: Shore
var _part: Shore  ## The part of it the player is in, or the place further in. The shells above are the ones lying here.
var _others := {}  ## What lies in the parts they are not in: Shore to [who, shell, its tile, spare, its tile].
var _scene := false  ## Somebody is coming out, or moving house.
var _scene_at := Vector2i.ZERO  ## Where the shell they move into is.
var _run := 0
var _hurry := false
var _pressed: SmallCrabs.Pal
var _pressed_for := 0.0
var _tick := 0.0
var _named := {}  ## Tiles with an animal that has a name on. They stay a while, so once a second is often enough to ask.
var _moved_on := -1  ## The visit in which a line last moved house, and the home it was in.
var _moved_at := {}
var _calm := 0.0
var _greeted := {}  ## Who has been introduced since the game was opened.
var _was_out := false
var _notes := []  ## Still to be played: [in how many seconds, semitones, loudness].
var _view_was := [1.0, 0.0, 0.0]
var _stars: Array[MeshInstance3D] = []
var _star_t := 9.0
var _star_at := Vector3.ZERO


func _init(main: Node) -> void:
	game = main


func build() -> void:
	for i in 7:
		var star := Shore._star()
		game.add_child(star)
		_stars.append(star)


## Tiles with one of them on, for Nipper to go round.
func tiles() -> Dictionary:
	var group := ashore if game.shore else at_home
	return group.tiles() if group and is_instance_valid(group) else {}


## A scene is playing that nothing else should talk over.
func busy() -> bool:
	return _scene


func say(what: String, fill := {}) -> String:
	return (game.words.small_crabs[what] as String).format(fill)


func sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


# --- Every frame --------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	_play_notes(dt)
	_animate_stars(dt)
	if not game.sim.seen("water"):
		return
	_find_ground()
	_learn_shapes()
	_tick -= dt
	if _tick <= 0.0:
		_tick = 1.0
		_every_second()
	var walker: Walker = game.walker
	var on_beach: bool = game.shore != null
	var here := {"person": game.person.position, "tile": walker.tile, "ahead": walker.way_ahead(), "walking": walker.is_walking(),
		"action": game.person.action, "seated": game.person.action in PersonModel.SEATS, "light": game.light_now(),
		"crab_moving": game.crab_is_moving(), "drowsy": game.crab.drowsy, "music": game.sound.tune_playing(),
		"taken": game.nipper.tiles().merged(game.nipper._crablets()).merged(game.tides.pelican_tile()).merged(_named), "named": _named,
		"stood": game.nipper.tiles(false).merged(game.nipper._crablets()).merged(game.tides.pelican_tile()), "nipper": game.nipper.place(), "roam": game.mode != game.Mode.MOVING and not _scene}
	for group: SmallCrabs in [at_home, ashore]:
		if group:
			group.still = game.view.still
	if at_home:
		var away := here
		if on_beach or game.mode == game.Mode.MOVING:
			away = here.merged({"person": Vector3(99, 0, 99), "tile": Vector2i(-99, 0), "ahead": {}, "walking": false, "action": "", "seated": false,
				"taken": {}, "stood": {}, "named": {}, "nipper": {}, "roam": false}, true)
		at_home.step(game.time(), dt, away)
	if ashore:
		ashore.step(game.time(), dt, here if on_beach else here.merged({"roam": false, "ahead": {}, "nipper": {}, "stood": {}, "named": {}}, true))
	_rock(dt)
	if _pressed and game.hud.is_open():  # What has just opened hears of that finger now, and not the garden.
		unpress()
	if _pressed:
		_pressed_for += dt
		if _pressed_for > Hands.HOLD:
			_lift(_pressed)
	if not on_beach and _was_out and game.mode == game.Mode.HOME:
		_was_out = false
		_come_home()
	elif on_beach:
		_was_out = true


## Keeps up with which home and beach there are. Both are rebuilt or left behind by others.
func _find_ground() -> void:
	if at_home == null or not is_instance_valid(at_home) or at_home.home != game.home:
		at_home = SmallCrabs.new()
		game.home.add_child(at_home)
		at_home.build(game.look, rules, game.home.tile_middle, game.open_at_home, _way_home, game.home)
		at_home.rung = _rung
		at_home.clothes = worn_by
		at_home.games = CrabGames.new(at_home)
		_greeted.clear()
		_show_home()
	var beach: Shore = game.ashore.land() if game.shore or game.mode == game.Mode.MOVING and not game.together.away.on() else null
	if beach != _on_beach:
		if _scene and _on_beach == null:  # Off ashore while they were moving house. They start afresh from what the rules say.
			cancel()
		_leave_beach()
		if beach and game.take_turn():
			_dress_beach(beach)
	if _part and not _scene and game.ashore.part() and game.ashore.part() != _part:
		_turn_to(game.ashore.part())
	if ashore and game.shore and ashore.pals.is_empty() and not _scene and not game.sim.crabs.companion().is_empty() and not _shown_companion:
		_shown_companion = true
		var c := rules.companion()
		var p := ashore.add(c, ashore.free_near(game.walker.tile, null, 1))
		p.node.position = game.person.position + Vector3(0, 0.6, 0)
		ashore.hop_to(p, game.shore.at(p.tile), 0.5)
		rules.be_kind(c, game.clock.now())  # Going for a walk together.
		_show_home()


var _shown_companion := false
var _learnt: Node3D  ## The shell whose surroundings are known.
var _to_learn: Array[Mesh] = []
var _shapes := {}  ## Mesh to TriangleMesh, for what stands near the shells of this beach. Let go of on leaving it.


func _way_home(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
	return game.walker.find_path(from, ends, avoid)


## Round the shells that wait on the beach, or whoever comes along would stop in front of one for good.
func _way_ashore(from: Vector2i, ends: Dictionary, avoid: Dictionary) -> Array[Vector2i]:
	return game.walker.find_path(from, ends, avoid.merged({_shell_tile: true, _spare_tile: true}))


func _show_home() -> void:
	at_home.flower = _flower()
	var away := _walking_with()
	at_home.show_these(rules.out().filter(func(c: Dictionary) -> bool: return int(c.uid) != away) + game.together.visiting_crabs(), Vector2i(3, 4))


## What one of ours has on. A friend's phone says what theirs wears.
func worn_by(c: Dictionary) -> Dictionary:
	return c.get("worn", {}) if c.has("by") else Wardrobe.on(game.sim, key(c))


## What it is called where clothes are kept.
static func key(c: Dictionary) -> String:
	return "crab:%d" % int(c.uid)


func _walking_with() -> int:
	return int(ashore.pals[0].c.uid) if ashore and is_instance_valid(ashore) and not ashore.pals.is_empty() else -1


## The colour of whatever flowers most at home, for the garden crab.
func _flower() -> Color:
	var count := {}
	var best := ""
	for plant: Dictionary in game.sim.state.home.plants:
		count[plant.id] = int(count.get(plant.id, 0)) + 1
		if best == "" or count[plant.id] > count[best]:
			best = plant.id
	return Color({"moonflower": "f6f0ff", "pigface": "dc5fa4", "morning_glory": "9a6fd0", "sea_spinach": "cfe39a", "taro": "e8c25a", "ginger": "d8405e"}.get(best, "f3a0b4"))


func _every_second() -> void:
	_named = game.whereabouts.tiles()
	if at_home and game.shore == null and not _scene:
		_show_home()
	if _on_beach:
		for p in ashore.pals:
			ashore._dress(p)
	var still: bool = game.mode == game.Mode.HOME and not game.hud.is_open() and not game.hud.cloth.open and not game.build.on and not game.hands.busy() \
			and not game.chores.busy() and not game.walker.is_walking() and game._close_for <= 0.0 and not _scene and not game.travel.seated
	_calm = _calm + 1.0 if still else 0.0
	if _calm < CALM:
		return
	var ready := rules.ready_shell(game.clock.now())
	if ready >= 0 and game.home.things.has(ready) and _calm >= CALM + (BETWEEN if _moved_on == int(game.sim.state.visit.number) and is_same(_moved_at, game.sim.state) else 0.0):
		_moved_on = int(game.sim.state.visit.number)
		_moved_at = game.sim.state
		move_house(ready)
		return
	if not rules.helped.is_empty() and _calm > 5.0 and game.nipper.has_been_quiet():
		var who := rules.by_uid(rules.helped.uid)
		if not who.is_empty():
			game.nipper.later(say(rules.helped.what, {"name": rules.name_of(who), "thing": game.content.name_of(rules.helped.thing).to_lower()}))
			var p := at_home.find_pal(int(who.uid))
			if p and not p.held:
				at_home.games.leave(p)
				at_home.come(p, {"pose": "offer", "for": 7.0, "prop": "stone" if rules.helped.what == "stone" else "drop"})
				at_home.look_at_person(p, 9.0)
		rules.helped = {}
	elif not rules.found.is_empty() and _calm > 3.0 and game.nipper.has_been_quiet():
		var who := rules.by_uid(rules.found.uid)
		var p := at_home.find_pal(int(rules.found.uid))
		if p == null:
			rules.found = {}
		elif not p.held and p.perch.is_empty() and at_home.games.game == "":  # Or it keeps until then.
			p.path.clear()
			at_home.set_pose(p, "admire", 5.0)
			at_home.face_us(p)
			sparkle(p.node.global_position)
			game.nipper.later(say("kept", {"name": sentence(rules.name_of(who)), "thing": game.words.small_crabs.kept_things[rules.found.what]}))
			rules.found = {}


# --- Tunes and stars ----------------------------------------------------------------------------------------------


func tune(notes: Array, gap := 0.16, loud := 0.6) -> void:
	for i in notes.size():
		_notes.append([i * gap, notes[i], loud])


func _play_notes(dt: float) -> void:
	for n: Array in _notes.duplicate():
		n[0] -= dt
		if n[0] <= 0.0:
			game.sound.effect("note", pow(2.0, n[1] / 12.0), n[2])
			_notes.erase(n)


func _rung(p: SmallCrabs.Pal, _what: String) -> void:
	if game.screen_gap(p.middle(), Vector2(195, 400)) < 420.0:
		tune(BAR, 0.24, 0.22)
		game.caption("tune", {"name": sentence(rules.name_of(p.c))})


func sparkle(at: Vector3) -> void:
	_star_t = 0.0
	_star_at = at


func _animate_stars(dt: float) -> void:
	if _star_t >= 1.6:
		return
	_star_t += dt
	for i in _stars.size():
		var k := (_star_t - i * 0.09) / 0.9
		_stars[i].visible = k > 0.0 and k < 1.0
		var a := i * 2.4 + _star_t
		_stars[i].global_position = _star_at + Vector3(cos(a) * (0.35 + 0.35 * k), 0.25 + 0.7 * k + 0.1 * (i % 3), sin(a) * (0.35 + 0.35 * k))
		_stars[i].scale = Vector3.ONE * maxf(0.01, 0.55 * sin(clampf(k, 0.0, 1.0) * PI))


# --- The beach ----------------------------------------------------------------------------------------------------


func _leave_beach() -> void:
	_run += 1
	for node: Node in [ashore, shell, spare] + _others.values().map(func(o: Array) -> Node: return o[1]) + _others.values().map(func(o: Array) -> Node: return o[3]):
		if node and is_instance_valid(node):
			node.queue_free()
	_others.clear()
	_part = null
	ashore = null
	shell = null
	spare = null
	_on_beach = null
	_to_learn.clear()
	_shapes.clear()
	_shown_companion = false
	_scene = false


func _dress_beach(beach: Shore) -> void:
	_on_beach = beach
	ashore = SmallCrabs.new()
	beach.add_child(ashore)
	ashore.build(game.look, rules, beach.at, _open_ashore, _way_ashore)
	ashore.rung = _rung
	ashore.clothes = worn_by
	for part in beach.parts():
		if part != beach and rules.abroad.is_empty():
			_lay(part)
			_others[part] = [_here, shell, _shell_tile, spare, _spare_tile, _where]
	_lay(beach)


## Makes the shells lying in one part of the beach the ones that are rocking, looked for and met.
func _turn_to(part: Shore) -> void:
	if part == _part:
		return
	if shell:
		(shell.get_node("star") as Node3D).visible = false
	_others[_part] = [_here, shell, _shell_tile, spare, _spare_tile, _where]
	var there: Array = _others[part]
	_others.erase(part)
	_part = part
	_here = there[0]
	shell = there[1]
	_shell_tile = there[2]
	spare = there[3]
	_spare_tile = there[4]
	_where = there[5]


## Puts out whoever is waiting in one part, and any empty shell.
func _lay(beach: Shore) -> void:
	_part = beach
	shell = null
	spare = null
	_where = rules.abroad.key if not rules.abroad.is_empty() else "iceberg" if beach.berg and (rules.earned_at("iceberg") != "" or rules.still_waits("iceberg")) else beach.place
	_here = rules.waiting_at(_where, game.clock.now(), game.light_now())
	_shell_tile = Vector2i(-99, 0)
	_spare_tile = Vector2i(-99, 0)
	var spots := shell_spots(beach, int(_here.from_utc))
	if _where == "iceberg":
		_put_shell(Iceberg.SHELL)
	elif not spots.is_empty():
		_put_shell(spots[0])
	if _here.get("shell", "") != "" and spots.size() > 1:
		_spare_tile = spots[1]
		spare = Node3D.new()
		beach.add_child(spare)
		spare.position = beach.at(_spare_tile)
		spare.rotation.y = randf() * TAU
		spare.set_meta("place", _where)  # Who waits here may change while it lies there.
		game.look.put_mesh(ObjectModels.get_mesh(_here.shell), spare)
		Contact.under(spare, Vector2(0.42, 0.42), 0.75)


## The shell of whoever is waiting, on this tile.
func _put_shell(tile: Vector2i) -> void:
	if _here.kind == "" or not SmallCrabModels.has(_here.kind):
		return
	_shell_tile = tile
	shell = Node3D.new()
	_on_beach.add_child(shell)
	shell.position = _on_beach.at(_shell_tile)
	shell.rotation.y = randf() * TAU
	var turns := Node3D.new()
	turns.name = "shell"
	shell.add_child(turns)
	var mesh: MeshInstance3D = game.look.put_mesh(SmallCrabModels.get_mesh(_here.kind, "little", "", int(_here.glaze), "shell"), turns)
	mesh.transform = SmallCrabFigure.shut_shell("little")
	Gather.edge(mesh, game.look)  # Some are the colour of the sand they lie on.
	Contact.under(shell, Vector2(0.28, 0.26), 0.75)
	var star := Shore._star()
	shell.add_child(star)


## Somebody has just sat on the iceberg, warm. Whoever lives there comes to see, at once.
func someone_on_the_ice() -> void:
	rules.saw("iceberg_warm")
	if _on_beach == null or _on_beach.berg == null or _scene or _where == "iceberg" or rules.earned_at("iceberg") == "":
		return
	if shell and is_instance_valid(shell):
		shell.queue_free()  # That one is still there next time.
	shell = null
	_where = "iceberg"
	_here = rules.waiting_at(_where, game.clock.now(), game.light_now())
	_put_shell(Iceberg.SHELL)
	if shell:
		shell.scale = Vector3.ONE * 0.01
		shell.create_tween().tween_property(shell, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sparkle(shell.global_position)


## Where one crab's shell and an empty one lie, on the beach being looked at.
func lying_at() -> Array:
	return [_shell_tile, _spare_tile].filter(func(t: Vector2i) -> bool: return t.x > -90)


## Free tiles near where you step ashore that can be walked to, with nothing else on them and none under the big crab's
## claws (they rest over the sand level with the entry and beyond): those close by, then those further along. `climb` is
## the highest step on the way, and `far` how many there may be. With somebody standing on the only easy way up, it looks
## over a higher one and further in.
static func free_spots(beach: Shore, climb := 0.4, far := 9) -> Array:
	var taken := {}
	for p: Array in Shore.SPOTS[beach.place].pickups:
		taken[Vector2i(p[0], p[1])] = true
	for t: Array in Shore.OUT_OF_SIGHT.get(beach.place, []):
		taken[Vector2i(t[0], t[1])] = true
	for what: String in Shore.SPOTS[beach.place]:
		if what != "pickups":
			var near := 0 if ["prints_", "vane_", "patch_"].any(what.begins_with) else 1  # Marks in the sand, where to stand by a pole, and what grows there.
			for x in range(-near, near + 1):
				for y in range(-near, near + 1):
					taken[beach.spot(what) + Vector2i(x, y)] = true
	var entry := beach.spot("entry")
	# Outwards from the entry, one step at a time, the way a person would walk.
	var steps := {entry: 0}
	var queue: Array[Vector2i] = [entry]
	var out := []
	var further := []
	while not queue.is_empty():
		var here: Vector2i = queue.pop_front()
		for d in PLACES:
			var t: Vector2i = here + d
			if steps.has(t) or not beach.can_walk(t) or absf(beach.at(t).y - beach.at(here).y) > climb:
				continue
			steps[t] = steps[here] + 1
			queue.append(t)
			if steps[t] >= 3 and steps[t] <= far and t.y < entry.y and not taken.has(t) and not Iceberg.has(t) and PLACES.all(func(e: Vector2i) -> bool: return beach.can_walk(t + e)):
				(out if steps[t] <= 5 else further).append(t)
	if out.is_empty() and further.is_empty() and climb < 0.6:
		return free_spots(beach, 0.6, 14)
	return [out, further]


## Two of those, one for each shell, that stay the same until somebody new moves in.
static func shell_spots(beach: Shore, seed_value: int) -> Array:
	var free := free_spots(beach)
	var out: Array = free[0]
	if out.size() < 4:
		out.append_array(free[1])
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s %d" % [beach.place, seed_value])
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var was: Vector2i = out[i]
		out[i] = out[j]
		out[j] = was
	if not out.is_empty():  # The second is not beside the first.
		var first: Vector2i = out[0]
		var other := out.filter(func(t: Vector2i) -> bool: return (t - first).length_squared() > 5)
		return [first] + other.slice(0, 1)
	return out


func _open_ashore(tile: Vector2i) -> bool:
	return _on_beach.can_walk(tile) and tile != _shell_tile and tile != _spare_tile \
			and not _others.values().any(func(o: Array) -> bool: return tile in [o[2], o[4]])


## It rocks now and then, as if someone inside were turning over, and catches the light.
func _rock(_dt: float) -> void:
	if shell == null or _scene:
		return
	var t: float = game.time()
	var mesh: Node3D = shell.get_node("shell")
	var wake := fposmod(t, 3.4)
	var k := sin(wake * 15.0) * 0.16 * maxf(0.0, 1.0 - wake / 0.9)
	var meant: bool = game.nipper.idea.get("id", "") == "shell" and game.ideas_on  # Being talked about, it gives itself away: two small hops.
	mesh.rotation = Vector3(k * 0.6, 0, k) * (1.8 if meant else 1.0)
	mesh.position.y = 0.14 * absf(sin(wake * 9.0)) * float(wake < 0.7) if meant else 0.0
	var star: MeshInstance3D = shell.get_node("star")
	var s := (wake - 1.1) / 0.85
	star.visible = s > 0.0 and s < 1.0 and not game.close.has_view()
	if meant and not game.close.has_view():
		game.nipper.shine(star)
	elif star.visible:
		star.scale = Vector3.ONE * maxf(0.01, sin(s * PI))


## Where somebody is waiting to be found, for Nipper.
func waiting_tile() -> Vector2i:
	return _shell_tile


## While somebody is being met, a touch only moves that along. Returns whether it did.
func hurry() -> bool:
	_hurry = _hurry or _scene
	return _scene


## How far a touch on the beach is from the nearest of these, or INF.
func gap_ashore(at: Vector2) -> float:
	if ashore == null:
		return INF
	var best: float = game.REACH * 1.15
	for nodes: Array in _others.values() + [[_here, shell, _shell_tile, spare]]:
		for node: Node3D in [nodes[1], nodes[3]]:
			if node and node.is_visible_in_tree():
				best = minf(best, game.screen_gap(node.global_position + Vector3(0, 0.16, 0), at))
	var p := _pal_at(at, minf(best, 34.0))
	if p:
		return game.screen_gap(p.middle(), at)
	return best if best < game.REACH * 1.15 else INF


## Whether a touch on the beach was for one of these.
func tap_ashore(at: Vector2) -> bool:
	if hurry():
		return true
	if ashore == null:
		return false
	var best: float = game.REACH * 1.15
	var to := Vector2i(-99, 0)
	var then: Callable
	var where: Shore
	var lying := _others.duplicate()
	lying[_part] = [_here, shell, _shell_tile, spare, _spare_tile]
	for part: Shore in lying:
		for i: int in [1, 3]:
			var node: Node3D = lying[part][i]
			if node:
				var gap: float = game.screen_gap(node.global_position + Vector3(0, 0.16, 0), at)
				if gap < best:
					best = gap
					where = part
					to = lying[part][i + 1]
					then = _meet if i == 1 else _take_shell
	# Something lying nearer to the finger goes before any of them.
	var lying_near := INF
	for part in _on_beach.parts():
		for node in part.pickup_nodes:
			if node.visible:
				lying_near = minf(lying_near, game.screen_gap(node.global_position + Vector3(0, 0.15, 0), at))
		for id: String in part.patches:  # Nor may a shell behind a wild plant take the touches meant for what it bears.
			if part.patches[id].gift.visible:
				lying_near = minf(lying_near, game.screen_gap(part.patch_middle(id), at))
		for who: String in part.people:  # Nor one beside somebody the touch on them.
			if part.people[who].visible:
				lying_near = minf(lying_near, game.screen_gap(part.people[who].global_position + Vector3(0, 0.8, 0), at))
	lying_near = minf(lying_near, minf(game.tides.gap(at), game.whereabouts.gap(at)))
	var p := _pal_at(at, minf(minf(best, 34.0), lying_near))
	if p:
		pet(p)
		return true
	if where == null or lying_near < best:
		return false
	game.sound.play("tap")
	game.walker.go([to] as Array[Vector2i], true, func() -> void:
		_turn_to(where)  # It may lie just past where one part ends and the next begins.
		then.call())
	return true


func _take_shell() -> void:
	if spare == null:
		return
	var id := rules.take_shell(spare.get_meta("place"))
	if id == "":
		return
	var node := spare
	spare = null
	_spare_tile = Vector2i(-99, 0)
	game.person.action = "pick"
	var here: int = game.homes
	await _wait(0.45)
	if here != game.homes or not is_instance_valid(node):
		if is_instance_valid(node):
			node.queue_free()
		return
	if game.person.action == "pick":
		game.person.action = ""
	game.sound.play("pick")
	game.into_satchel(node, node.queue_free)
	game.hud.say(say("found_" + id), 5.0)


# --- Meeting one --------------------------------------------------------------------------------------------------


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits, unless the player hurries it along.
func _pause(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _hurry:
		await get_tree().process_frame
		left -= get_process_delta_time()


## You crouch, it goes still, and after a moment it comes out: a claw first, then two eyes, then all of it, turning into the light.
func _meet() -> void:
	if shell == null or _scene or game.hud.is_open() or game.hud.cloth.open:  # What was opened on the way comes first.
		return
	_scene = true
	_hurry = false
	var run := _run
	var beach := _on_beach
	_view_was = [game.view.zoom, game.view.tilt, game.view.turn]
	game.hud.hush()
	game.person.action = "pat"
	(shell.get_node("shell") as Node3D).rotation = Vector3.ZERO
	(shell.get_node("star") as Node3D).visible = false
	_look_closely(shell.position)
	game.sound.effect("tap", 0.8, 0.5)
	await _pause(2.0)
	if run != _run:
		return
	var c := {"uid": -7, "kind": _here.kind, "glaze": int(_here.glaze), "age": "little", "shell": "", "name": ""}
	var rare: String = rules.kinds[_here.kind].rarity
	var p := ashore.add(c, _shell_tile)
	p.held = true
	p.node.rotation.y = shell.rotation.y
	p.yaw = shell.rotation.y
	p.whole.tucked = 1.0
	p.whole.settle(p.node.position, p.yaw)
	shell.visible = false
	# A claw feels about on the sand, and then there are two eyes over it, looking round.
	game.sound.effect("scoop", 1.3, 0.4)
	var t := p.node.create_tween()
	t.tween_property(p.whole, "tucked", 0.6, 0.35)
	t.tween_interval(0.2)
	t.tween_callback(func() -> void:
		p.whole.tucked = -1.0
		ashore.set_pose(p, "peep", 99.0))
	await _pause(1.9)
	if run != _run:
		return
	t.kill()
	# Up it comes.
	p.whole.tucked = -1.0
	ashore.set_pose(p, "", 99.0)
	var eye: Vector3 = beach.to_local(game.view.global_position)
	var to_light := atan2(eye.x - p.node.position.x, eye.z - p.node.position.z) + 0.35
	t = create_tween()
	t.tween_property(p, "yaw", to_light, 0.9 if not _hurry else 0.2).set_trans(Tween.TRANS_SINE)
	ashore.look_at_person(p, 9.0)
	tune(TUNES[rare], 0.15 if rare in ["common", "uncommon"] else 0.17, 0.7)
	if rare in ["rare", "once_in_a_tide"]:
		game.sound.effect("pad", 1.0, 0.6)
		sparkle(p.node.global_position)
	await _pause(0.45)
	if run != _run:
		return
	p.joy = 1.1
	p.whole.set_instance_shader_parameter("flash", 0.7)
	create_tween().tween_method(func(v: float) -> void:
		if is_instance_valid(p.whole):
			p.whole.set_instance_shader_parameter("flash", v), 0.7, 0.0, 0.6)
	await _pause(1.5 if rare in ["common", "uncommon"] else 2.4)
	if run != _run:
		return
	var met := rules.meet(_where, game.clock.now())
	if met.is_empty():
		_after_meeting()
		return
	game.sim.mark_seen("met_crab")
	game.save()
	_offer(p, met, run)


func _offer(p: SmallCrabs.Pal, met: Dictionary, run: int) -> void:
	var kind: Dictionary = rules.kinds[met.kind]
	var question := ""
	if met.new:
		question = "%s\n%s\n%s" % [kind.name, rules.rarity_names[kind.rarity], kind.look]
	else:
		question = say("new_glaze" if met.new_glaze else "again", {"kind": kind.name})
	var options := [["Bring it home", _bring.bind(p, run)]]
	if not met.new:
		options.append(["Wave goodbye", _wave_off.bind(p, run)])
	options.append(["Not now", _not_now.bind(p, run)])
	game.hud.open_choice(question, options)


func _after_meeting() -> void:
	_scene = false
	_hurry = false
	game.person.action = ""
	var back: float = game.view.turn + wrapf(_view_was[2] - game.view.turn, -PI, PI)
	game.view.ease_to({"zoom": _view_was[0], "tilt": _view_was[1], "turn": back, "slide": Vector3.ZERO}, 1.2)


## Comes in from the side, so that neither of them hides the other, and holds the crab above where the words will be.
func _look_closely(at: Vector3) -> void:
	var beach: Shore = _on_beach
	var from: Vector3 = game.person.position
	var between := at - from
	var side := atan2(between.x, between.z) + PI * 0.5
	var base: float = game.view.want().yaw + game.view.turn
	var turn := clear_turn(at, side, base)
	var middle := beach.basis * (between * 0.8)
	var from_where := base + turn
	if rules.abroad.is_empty():  # Nipper stays at home when we are out.
		game.nipper.stand_back(at, at + Vector3(sin(from_where), 0, cos(from_where)))
	game.view.ease_to({"turn": game.view.turn + turn, "zoom": 0.25, "tilt": 0.06, "slide": Vector3(middle.x, -1.0, middle.z)}, 1.2)


## How far to turn for a side view of a meeting. Whichever side is nearer, a little past the player's shoulder rather than
## square on, unless one of the big crab's limbs hangs in the way there.
func clear_turn(at: Vector3, side: float, base: float) -> float:
	var best := 0.0
	var least := INF
	var near := _standing_near(at)
	for i in 24:
		var yaw := i * TAU / 24.0 + side
		var from_side := minf(absf(wrapf(yaw - side + 0.35, -PI, PI)), absf(wrapf(yaw - side - PI - 0.35, -PI, PI)))
		var way := wrapf(yaw - base, -PI, PI)
		var cost := absf(way) * 0.25 + from_side * 1.2 + 6.0 * _in_the_way(at, yaw) + 1.5 * _hidden(at, yaw, near)
		if cost < least:
			least = cost
			best = way
	return best


## Whatever stands on the beach close enough to hide a small crab: washing, grass, rocks, trees. Each is a shape and the
## way from the beach into it.
func _standing_near(at: Vector3) -> Array:
	var ground: Transform3D = _on_beach.global_transform
	var out := []
	for m in _drawn_near(at):
		var shape := _shape_of(m.mesh)
		if shape:
			out.append([shape, m.global_transform.affine_inverse() * ground])
	return out


func _drawn_near(at: Vector3) -> Array[MeshInstance3D]:
	var about := AABB(_on_beach.global_transform * at - Vector3(5.5, 1.0, 5.5), Vector3(11.0, 4.0, 11.0))
	var out: Array[MeshInstance3D] = []
	for m: MeshInstance3D in _on_beach.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.is_visible_in_tree() and not (shell and (m == shell or shell.is_ancestor_of(m))) and about.intersects(m.global_transform * m.get_aabb()):
			out.append(m)
	return out


## Works out the shapes round the shell ahead of time, one each frame. A whole beach of grass and rocks takes too
## long at the moment somebody taps the shell.
func _learn_shapes() -> void:
	if shell and shell != _learnt and is_instance_valid(shell) and _on_beach.is_visible_in_tree() and game.take_turn():
		_learnt = shell
		_to_learn.assign(_drawn_near(shell.position).map(func(m: MeshInstance3D) -> Mesh: return m.mesh))
	elif not _to_learn.is_empty() and game.take_turn():
		_shape_of(_to_learn.pop_back())


## The shape of a mesh, or null if it has none. It is asked of a copy that is thrown away: a mesh keeps its own for as long
## as it is there, and after five beaches that was some 90 MB.
func _shape_of(mesh: Mesh) -> TriangleMesh:
	if not _shapes.has(mesh):
		var copy := ArrayMesh.new()
		for i in mesh.get_surface_count():
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var from := mesh.surface_get_arrays(i)
			var only := []
			only.resize(Mesh.ARRAY_MAX)
			only[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
			only[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX]
			copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, only)
		_shapes[mesh] = copy.generate_triangle_mesh()
	return _shapes[mesh]


## How much of a small crab here would be hidden from a camera close by on that side, 0 to 4.
func _hidden(at: Vector3, yaw: float, near: Array) -> int:
	var eye := at + Vector3(sin(yaw) * 5.0, 1.8, cos(yaw) * 5.0)
	var across := Vector3(cos(yaw), 0, -sin(yaw)) * 0.35
	var n := 0
	for to: Vector3 in [at + Vector3(0, 0.15, 0), at + Vector3(0, 0.6, 0), at + across + Vector3(0, 0.35, 0), at - across + Vector3(0, 0.35, 0)]:
		for each: Array in near:
			if not (each[0] as TriangleMesh).intersect_segment(each[1] * eye, each[1] * to).is_empty():
				n += 1
				break
	return n


## How many of the big crab's parts are between this spot on the beach and a camera close by on that side.
func _in_the_way(at: Vector3, yaw: float) -> int:
	var ground: Transform3D = _on_beach.global_transform
	var eye := ground * (at + Vector3(sin(yaw) * 5.0, 1.8, cos(yaw) * 5.0))
	var n := 0
	for part: Array in game.crab.limbs():
		var to_part: Transform3D = part[0].affine_inverse()
		var box: AABB = part[1].grow(1.1 / part[0].basis.get_scale().x)
		for h: float in [0.2, 1.4]:
			var from := to_part * (ground * (at + Vector3(0, h, 0)))
			if box.has_point(from) or box.has_point(to_part * eye) or box.intersects_segment(from, to_part * eye):
				n += 1
	return n


func _empty_spot() -> void:
	if shell:
		shell.queue_free()
		shell = null
	_shell_tile = Vector2i(-99, 0)


func _bring(p: SmallCrabs.Pal, run: int) -> void:
	game.hud.close()
	if run != _run:
		return
	var first := rules.mine().is_empty()
	var c := rules.bring_home(_where, game.clock.now())
	_empty_spot()
	_after_meeting()
	game.sound.play("grow")
	p.joy = 1.4
	if not c.is_empty():
		if ashore.pals.size() == 1 and c.out:  # It comes along for the rest of the visit.
			p.c = c
			p.held = false
			p.wait = 1.4
			_shown_companion = true
		else:
			ashore.remove.call_deferred(p) if _walking_with() == int(c.uid) else _hop_to_person(p)
	game.save()
	if first:
		game.nipper.later(say("first"))
		game.nipper.later(say("nook"))
	elif not c.out:
		game.hud.say(say("full", {"name": sentence(rules.name_of(c))}), 5.0)
	else:
		game.hud.say(say("brought", {"name": rules.name_of(c)}), 4.0)
	game.hud.bump()


## Someone is walking with you already, so this one rides in the satchel.
func _hop_to_person(p: SmallCrabs.Pal) -> void:
	ashore.pals.erase(p)
	game.into_satchel(p.node, p.node.queue_free)


func _not_now(p: SmallCrabs.Pal, run: int) -> void:
	game.hud.close()
	if run != _run:
		return
	p.joy = 0.0
	p.whole.tucked = 1.0
	await _wait(0.5)
	if run != _run:
		return
	shell.rotation.y = p.node.rotation.y
	shell.visible = true
	ashore.remove(p)
	_after_meeting()
	game.hud.say(say("not_now", {"kind": rules.kinds[_here.kind].name}), 4.0)
	game.save()


func _wave_off(p: SmallCrabs.Pal, run: int) -> void:
	game.hud.close()
	if run != _run:
		return
	rules.wave_off(_where, game.clock.now())
	_empty_spot()
	game.person.action = "point"
	p.joy = 1.0
	game.sound.play("chirp")
	await _wait(1.0)
	if run != _run:
		return
	_after_meeting()
	# Off along the sand, and out of sight behind something.
	p.held = false
	p.stay = true
	var far := p.tile
	for x in Shore.SIZE:
		for y in Shore.SIZE:
			var t := Vector2i(x, y)
			if ashore.is_free(t, p) and (t - p.tile).length_squared() > (far - p.tile).length_squared() and (t - p.tile).length() < 8.0 \
					and not game.walker.find_path(p.tile, {t: true}).is_empty():
				far = t
	ashore.go(p, far, {"for": 9.0})
	var t := create_tween()
	t.tween_interval(3.0)
	t.tween_property(p.node, "scale", Vector3.ONE * 0.02, 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		if run == _run and p in ashore.pals:
			ashore.remove(p))
	game.save()


# --- Company at home ----------------------------------------------------------------------------------------------


func _pal_at(at: Vector2, within := 28.0) -> SmallCrabs.Pal:
	var group := ashore if game.shore else at_home
	var best: SmallCrabs.Pal = null
	if group and is_instance_valid(group):
		for p in group.pals:
			var gap: float = game.screen_gap(p.middle(), at)
			if gap < within and p.node.visible and (game.shore or not game.hands.hides(p.middle()) and not game.home.covers(game.view.global_position, p.middle())):
				within = gap
				best = p
	return best


## Whether one of them is nearer to a touch than this many points.
func is_touched(at: Vector2, within: float) -> bool:
	return _pal_at(at, within) != null


## Whether a touch at home was for one of them. `thing` is what else is under the finger.
func tap_home(at: Vector2, thing: Dictionary) -> bool:
	if _scene:
		_hurry = true
		return true
	var within := 30.0
	if not thing.is_empty() and game.home.things.has(int(thing.uid)):
		within = minf(within, game.screen_gap(game.home.things[int(thing.uid)].global_position + Vector3(0, 0.25, 0), at))
	var p := _pal_at(at, within)
	if p == null:
		return false
	pet(p)
	return true


## It knows at once. If you are near enough you crouch down to it as well.
func pet(p: SmallCrabs.Pal) -> void:
	var c := p.c
	if int(c.uid) < 0:
		return
	if c.has("by"):  # A friend's.
		game.together.pet_visitor(p)
		return
	var group: SmallCrabs = game.housemates.crabs if game.rooms.on() else (ashore if game.shore else at_home)
	var first: bool = c.get("extra_day", "") != Crabs.day_of(game.clock.now())
	rules.be_kind(c, game.clock.now())
	if group == at_home:
		game.together.petted(p)
	if group.games:
		group.games.leave(p)
	p.path.clear()
	p.next = {}
	p.squash = 1.0
	if not game.close.is_on() or game.close.node != p.node:
		var lines := _words_of(p)
		game.close.talk(p.node, sentence(rules.name_of(c)), lines, Callable(), {"who": "crab:%d" % int(c.uid), "view": false, "ended": func() -> void: p.stay = false,
			"again": func() -> String:
				if is_instance_valid(p.node):
					pet(p)
				return _words_of(p)[-1]})
	p.stay = game.close.is_on()
	group.face_us(p)
	_answer(group, p, first)
	game.buzz(0.2)
	game.sound.effect("chirp", 0.85 + 0.5 * fposmod(hash(c.kind) * 0.618, 1.0), 0.8)
	match c.kind:
		"bell": tune([24], 0.1, 0.5)
		"musicbox": tune(BAR, 0.22, 0.4)
	var person: PersonModel = game.person
	if person.action == "" and not game.walker.is_walking() and p.perch.is_empty() and p.node.position.distance_to(person.position) < 1.7:
		game.walker._turn_to(p.node.position, 1.0)
		person.action = "pat"
		person.strike = 1.0
		var errand: int = game.walker.errand
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if person.action == "pat" and errand == game.walker.errand and not _scene:
				person.action = "")


## What there is to say about it now. `says` in the data is what it says itself, one after another.
func _words_of(p: SmallCrabs.Pal) -> Array:
	var c := p.c
	var uid := int(c.uid)
	var kind: Dictionary = rules.kinds[c.kind]
	var times: int = _greeted.get(uid, 0)
	_greeted[uid] = times + 1
	var says: Array = kind.get("says", [])
	var out := []
	if times == 0:
		out.append(Sayings.TOLD + (say("called", {"name": c.name, "kind": Content.a(kind.name)}).trim_suffix(".") + ". " if c.name != "" else "") + kind.habit)
	elif says.is_empty() or times % 2 == 0:
		if int(c.for_uid) >= 0:
			out.append(Sayings.TOLD + say("chosen", {"name": sentence(rules.name_of(c)), "when": _when(c.ready_utc)}))
		elif rules.wants_shell(c):
			out.append(Sayings.TOLD + say("wants", {"name": sentence(rules.name_of(c))}))
		elif says.is_empty():
			out.append(Sayings.TOLD + (kind.habit if times % 2 == 0 else kind.look))
	if not says.is_empty():
		out.append(says[times % says.size()])
	return out


## What it does when it is touched depends on its kind and on how well it knows you: it hides, peeps out, leans into the
## finger, or comes and puts its claws up on your shoe.
func _answer(group: SmallCrabs, p: SmallCrabs.Pal, first: bool) -> void:
	var close := rules.closeness(p.c)
	match CrabWays.ease(p.c.kind, close):
		0: group.act(p, [["hide", 1.5], ["peep", 2.8], ["shy", 1.8], ["", 2.0]])
		1: group.act(p, [["peep", 1.3], ["shy", 1.4], ["peer", 2.6], ["", 1.5]])
		2:
			group.act(p, [["finger", 2.6], ["", 2.0]] if p.c.kind not in OWN_ANSWER else [["finger", 1.4], [OWN_ANSWER[p.c.kind], 2.6]])
			get_tree().create_timer(1.8).timeout.connect(_glad.bind(p, 1.3 if first else 0.0))
		3:
			var near: bool = p.perch.is_empty() and p.node.position.distance_to(game.person.position) < 7.0
			var last := ["come", 6.0] if near else [OWN_ANSWER.get(p.c.kind, "peer"), 3.0]
			group.act(p, [["finger", 2.0], ["", 1.2 if first else 0.1], last])
			if first:
				get_tree().create_timer(2.0).timeout.connect(_glad.bind(p, 1.1))


## It may have gone off to the nook meanwhile, or the home been closed.
func _glad(p: SmallCrabs.Pal, much: float) -> void:
	if is_instance_valid(p.node):
		p.joy = maxf(p.joy, much)


func _when(at: Variant) -> String:
	return Guide.in_words((float(at) - game.clock.now()) / 3600.0, game.clock.local_hour()) if at != null else "soon"


## The nook, and shells left lying about at home. True if it was one of those.
func touch_thing(thing: Dictionary) -> bool:
	match thing.id:
		Crabs.NOOK:
			game.home.pop(int(thing.uid), 0.10, false)
			open_book("mine")
			return true
		"shell_smooth", "shell_ridged":
			game.home.pop(int(thing.uid), 0.10, false)
			game.hands.touched(thing.id)
			var line := rules.line_for(int(thing.uid))
			if House.is_up(Sim.tile_of(thing)):
				game.hud.say(say("shell_up"), 5.0)
			elif line.is_empty():
				var change: bool = rules.out().any(rules.wants_shell)
				game.hud.say(say("shell_wait" if change else "shell_idle"), 5.0)
			else:
				game.hud.say(say("shell_one" if line.size() == 1 else "shell_line",
						{"name": sentence(rules.name_of(line[0])), "count": line.size(), "when": _when(line[0].ready_utc)}), 5.0)
			return true
	return false


## The bell rings once when you come home.
func _come_home() -> void:
	_show_home()
	for p in at_home.pals:
		if p.c.kind == "bell":
			await _wait(1.2)
			tune([24], 0.1, 0.55)
			if is_instance_valid(at_home) and p in at_home.pals:
				p.joy = 0.6
			return


## A bell has been rung, and all of ours that are out come to see. Returns how many.
func call_all() -> int:
	var n := 0
	if at_home == null or game.shore or _scene:
		return n
	for p in at_home.pals:
		if p.held or p.stay or p.c.has("by"):
			continue
		at_home.games.leave(p)
		at_home.come(p, {"for": 5.0, "pose": "peer"})
		at_home.look_at_person(p, 7.0)
		n += 1
	return n


# --- Lifting and feeding ------------------------------------------------------------------------------------------


## A finger has landed. True if it is on one of them.
func press(at: Vector2) -> bool:
	if _scene:  # Nothing is lifted meanwhile, least of all the shell they are all waiting for.
		return true
	if at_home == null or game.shore:
		return false
	var thing: Dictionary = game.hands.thing_at(at)
	var within := 28.0
	if not thing.is_empty() and game.home.things.has(int(thing.uid)):
		within = minf(within, game.screen_gap(game.home.things[int(thing.uid)].global_position + Vector3(0, 0.25, 0), at))
	_pressed = _pal_at(at, within)
	_pressed_for = 0.0
	if _pressed and _pressed.c.has("by"):  # A friend's crab is petted, not lifted.
		_pressed = null
		return true
	if _pressed:
		_pressed.stay = true
		_pressed.squash = 0.5
	return _pressed != null


func unpress() -> void:
	if _pressed:
		_pressed.stay = false
	_pressed = null


func _lift(p: SmallCrabs.Pal) -> void:
	unpress()
	game.forget_tap()
	at_home.games.leave(p)
	at_home.put_down(p)
	p.held = true
	p.path.clear()
	p.next = {}
	p.perch = {}
	p.hop = {}
	at_home.set_pose(p, "held", 99.0)
	game.hands.carrying = {"id": "crab", "how": "crab", "plant": false, "pal": p, "uid": -1}
	game.hud.hush()
	game.sound.effect("chirp", 1.3, 0.7)
	game.buzz(0.3)


## Called while one is in the hand.
func carry(job: Dictionary, dt: float) -> void:
	var p: SmallCrabs.Pal = job.pal
	if not is_instance_valid(p.node):
		game.hands.carrying = {}
		return
	var at: Vector3 = game.hands._point_over_ground(game.hands.finger - Vector2(0, Hands.ABOVE * 0.8))
	p.node.position = p.node.position.lerp(at + Vector3(0, 0.75, 0), 1.0 - exp(-dt * 13.0))
	job.at = at


func let_go(job: Dictionary) -> void:
	var p: SmallCrabs.Pal = job.pal
	if not is_instance_valid(p.node):
		return
	p.held = false
	at_home.set_pose(p, "", 4.0)
	var at: Vector3 = job.get("at", p.node.position)
	for item: Dictionary in game.sim.state.home.items:
		if item.id != Crabs.NOOK or not game.home.things.has(int(item.uid)):
			continue
		var nook: Node3D = game.home.things[int(item.uid)]
		# Held over it, or simply dropped on it as it looks on the screen.
		if nook.position.distance_to(at) < 0.75 or game.screen_gap(nook.global_position + Vector3(0, 0.3, 0), game.hands.finger - Vector2(0, Hands.ABOVE * 0.8)) < 36.0:
			rules.set_out(p.c, false)
			at_home.remove(p)
			game.home.pop(int(item.uid), 0.14)
			game.sound.effect("place", 1.2, 0.6)
			game.buzz(0.3)
			game.hud.say(say("rests", {"name": sentence(rules.name_of(p.c))}), 4.0)
			return
	var best := p.tile
	var least := INF
	for level: String in game.sim.state.home.terraces:
		for t: Vector2i in game.sim.tiles_of(level):
			var gap: float = game.home.tile_middle(t).distance_to(at)
			if gap < least and at_home.is_free(t, p):
				least = gap
				best = t
	p.tile = best
	at_home.hop_to(p, game.home.tile_middle(best), 0.12, 0.24)
	p.joy = 0.4
	rules.be_kind(p.c, game.clock.now())
	game.sound.effect("step", 1.3, 0.7)


## The finger was taken away, for a call or another home. It is back where it was picked up.
func put_back(job: Dictionary) -> void:
	var p: SmallCrabs.Pal = job.pal
	if not is_instance_valid(p.node):
		return
	p.held = false
	at_home.set_pose(p, "", 4.0)
	if not at_home.is_free(p.tile, p):
		p.tile = at_home.free_near(p.tile, p)
	at_home.hop_to(p, game.home.tile_middle(p.tile), 0.12, 0.24)


## Something picked was held out and let go here. True if one of them took it.
## One of ours that something is held over, or null.
func under(at: Vector2, finger: Vector2) -> SmallCrabs.Pal:
	if game.rooms.on() or at_home == null or game.shore:
		return null
	var p := _pal_at(at, 46.0)
	if p == null:
		p = _pal_at(finger, 40.0)
	return null if p == null or p.c.has("by") else p


func fed(plant_id: String, at: Vector2, finger: Vector2) -> bool:
	if game.rooms.on():  # Whoever came in is asked by play/housemates.gd.
		return false
	var p := under(at, finger)
	return p != null and feed(at_home, p, plant_id)


## Gives it to one of a group, here or in a house. False if it isn't for them.
func feed(group: SmallCrabs, p: SmallCrabs.Pal, plant_id: String) -> bool:
	if not rules.feed(p.c, plant_id, game.clock.now()):
		return false
	if group.games:
		group.games.leave(p)
	group.eat(p, PlantModels.gift(plant_id))
	p.joy = 1.0
	p.squash = 0.6
	group.face(p, game.person.position)
	game.sound.effect("chirp", 1.15, 0.8)
	game.munch(3, 1.5, 0.35)
	game.buzz(0.3)
	game.hud.say(say("eats_%d" % (randi() % 3), {"name": sentence(rules.name_of(p.c)), "gift": game.content.plants.get(plant_id, {}).get("gift", "flower")}), 4.0)
	return true


# --- Moving house -------------------------------------------------------------------------------------------------


## Everyone waiting for a shell lines up by size, biggest nearest. The first moves in, and the rest each move along one.
func move_house(shell_uid: int) -> void:
	at_home.games.stop()
	var line := []
	for c: Dictionary in rules.line_for(shell_uid):
		var p := at_home.find_pal(int(c.uid))
		if p:
			line.append(p)
	if line.is_empty() or not game.home.things.has(shell_uid):
		return
	_scene = true
	_scene_at = Sim.tile_of(game.sim.by_uid(shell_uid))
	_hurry = false
	unpress()
	game.hands.unpress()
	_run += 1
	var run := _run
	var n := line.size()
	var from: Vector3 = game.home.things[shell_uid].position
	var steps := _line_way(Sim.tile_of(game.sim.by_uid(shell_uid)), n)
	var spots: Array[Vector3] = [from]
	var room := AABB(from, Vector3.ZERO)
	for step: Vector2i in steps:
		spots.append(spots[-1] + Vector3(step.x, 0, step.y) * 0.86)
		room = room.expand(spots[-1])
	var way := (spots[-1] - from).normalized()
	# Look at the whole line, from the side.
	game._close_on = room.get_center() + Vector3(0, 0.3, 0)
	game._close_for = 60.0
	game.view.zoom = 0.56 + 0.22 * n
	game.view.turn = clear_view(game._close_on, way)
	game.view.tilt = 0.26
	var from_where: float = View.SHOTS.close.yaw + game.view.turn
	game.nipper.stand_back(game._close_on, game._close_on + Vector3(sin(from_where), 0, cos(from_where)))
	game.hud.hush()
	if n > 1:
		game.nipper.say(Sayings.next(game.sim, "line_up", say("line_up")), 3.5)
	# Into line.
	for i in n:
		var p: SmallCrabs.Pal = line[i]
		at_home.put_down(p)  # It may be up on somebody's shell.
		p.hop = {}
		p.path.clear()
		p.next = {}
		p.perch = {}
		at_home.set_pose(p, "", 99.0)
		p.held = true
		_slide(p, spots[i + 1], 0.7 + 0.12 * i, 0.35, run, _by_the_door(p, spots[i + 1]))
	await _pause(1.5 + 0.12 * n)
	if run != _run:
		return
	for p: SmallCrabs.Pal in line:
		var at := line.find(p)
		p.node.position = spots[at + 1]
		p.yaw = atan2(spots[at].x - spots[at + 1].x, spots[at].z - spots[at + 1].z)
		p.squash = 0.8
	await _pause(0.6)
	if run != _run:
		return
	_watch(from, Sim.tile_of(game.sim.by_uid(shell_uid)), line)
	# From here it has happened, whatever interrupts the picture of it.
	var old: Array = line.map(func(p: SmallCrabs.Pal) -> MeshInstance3D:
		return at_home.leave_shell(p))
	var big: MeshInstance3D = game.look.put_mesh(ObjectModels.get_mesh(game.sim.by_uid(shell_uid).id), at_home, from)
	big.rotation = game.home.things[shell_uid].rotation
	old.push_front(big)  # Now old[i] is the shell that the crab at i is going to.
	rules.swap(shell_uid, game.clock.now())
	game.home.refresh()
	game.save()
	# One after another, out of the old and into the next.
	for i in n:
		var p: SmallCrabs.Pal = line[i]
		_slide(p, spots[i], 0.55, 0.5, run)
		game.sound.effect("scoop", 1.2, 0.4)
		get_tree().create_timer(0.5).timeout.connect(_moved_in.bind(p, old, i, n, run))
		await _pause(0.42)
		if run != _run:
			return
	await _pause(0.5 + GROWING)
	if run != _run:
		return
	# The smallest shell is left over, and goes back to the sand.
	var last: MeshInstance3D = old[-1]
	var sink := last.create_tween()
	sink.tween_property(last, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	sink.tween_callback(last.queue_free)
	var biggest: Dictionary = line[0].c
	game.hud.say(say("moved_" + ("line" if n > 1 else biggest.age), {"name": sentence(rules.name_of(biggest)), "count": n}), 5.0)
	_hurry = false
	await _pause(4.4)
	if run != _run:
		return
	for p: SmallCrabs.Pal in line:
		p.held = false
		p.tile = _tile_at(p)
		p.joy = 0.6
		at_home.set_pose(p, "", 3.0)
	_scene = false
	game.view.recentre()
	game._open_out(1.5)


## An angle for the camera from which the line is seen from the side with nothing tall in front of it. With no `way`, from any side.
func clear_view(middle: Vector3, way: Vector3) -> float:
	var line := atan2(way.x, way.z)
	var best := 0.0
	var least := INF
	for i in 24:
		var yaw := i * TAU / 24.0
		var cost := (1.6 * absf(cos(yaw - line)) if way != Vector3.ZERO else 0.0) + 0.25 * absf(wrapf(yaw - View.SHOTS.home.yaw - game.view.turn, -PI, PI))
		var towards := Vector2(sin(yaw), cos(yaw))
		var blocks := [[game.person.position, 1.6]]
		for item: Dictionary in game.sim.state.home.items:
			blocks.append([game.home.things[int(item.uid)].position, ObjectModels.height(item.id) * (1.6 if item.id in ["tarp_shelter", "washing_line", "hammock", "hut", "cottage", "arbour"] else 1.0)])
		for plant: Dictionary in game.sim.state.home.plants:
			blocks.append([game.home.things[int(plant.uid)].position, PlantModels.height(plant.id, int(plant.stage)) if game.content.plants.has(plant.id) else 0.5])
		for b: Array in blocks:
			var off := Vector2(b[0].x - middle.x, b[0].z - middle.z)
			var along := off.dot(towards)
			if along > 0.3 and along < 7.0 and absf(off.cross(towards)) < 1.0:
				cost += maxf(0.0, b[1] - along * 0.55) * 3.0
		if middle.y < Home.TOP.terrace_2 and towards.y < -0.3:  # The next terrace is a wall behind.
			cost += 2.0
		if cost < least:
			least = cost
			best = yaw
	return wrapf(best - View.SHOTS.close.yaw, -PI, PI)


func _tile_at(p: SmallCrabs.Pal) -> Vector2i:
	var best := p.tile
	var here: Vector2i = game.home.tile_at(p.node.position)
	var least := INF
	for x in range(-3, 9):
		for y in range(-10, 6):
			var t := Vector2i(x, y)
			if game.sim.terrace_of(t) != "" and at_home.is_free(t, p):
				var gap: float = game.home.tile_middle(t).distance_to(p.node.position)
				if gap < least and game.home.is_walled(here, t):
					gap += 4.0
				if gap < least:
					least = gap
					best = t
	return best


## Into its new shell, which takes on its own colours.
func _moved_in(p: SmallCrabs.Pal, shells: Array, i: int, n: int, run: int) -> void:
	if run != _run or not is_instance_valid(p.node):
		return
	shells[i].queue_free()
	p.whole.bare = false
	at_home._dress(p)
	p.squash = 1.0
	p.whole.shut()
	at_home.act(p, [["grow", GROWING], ["admire", 5.0], ["", 2.0]])
	p.whole.set_instance_shader_parameter("flash", 0.9)
	create_tween().tween_method(func(v: float) -> void:
		if is_instance_valid(p.whole):
			p.whole.set_instance_shader_parameter("flash", v), 0.9, 0.0, 0.7)
	game.hands.puff(p.node.global_position, 0.6)
	game.buzz(0.5)
	game.sound.effect("place", 0.9 + 0.12 * i, 0.7)
	tune([[0, 4, 7, 12, 16, 19][mini(i, 5)]], 0.14, 0.7)
	await _wait(GROWING)
	if run != _run or not is_instance_valid(p.node):
		return
	at_home.face_us(p)
	game.sound.effect("chirp", 1.2 - 0.1 * i, 0.6)
	if i == n - 1:
		tune([12, 16, 24], 0.14, 0.7)
		sparkle(p.node.global_position)


## Two of the others come over to see somebody grow.
func _watch(at: Vector3, tile: Vector2i, line: Array) -> void:
	var others := at_home.pals.filter(func(p: SmallCrabs.Pal) -> bool: return p not in line and not p.held and p.node.position.distance_to(at) < 6.0)
	for p: SmallCrabs.Pal in others.slice(0, 2):
		at_home.go(p, at_home.free_near(tile, p, 2), {"pose": "peer", "for": 9.0, "face": at})
		at_home.look_at_spot(p, at + Vector3(0, 0.3, 0), 14.0)


## The tile to look into a house for, while somebody moves house in it. Otherwise that of whoever is asked about.
func looks_in(on: Vector2i) -> Vector2i:
	return _scene_at if _scene and game.shore == null else on


## The points on the way to a place with a wall before it, or nothing if it can go straight there.
func _by_the_door(p: SmallCrabs.Pal, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var from: Vector2i = game.home.tile_at(p.node.position)
	var tile: Vector2i = game.home.tile_at(to)
	if game.home.is_walled(from, tile):
		var ends := {tile: true}
		if not game.open_at_home(tile):  # Somewhere beside it, on the same side of the wall.
			ends = {}
			for d: Vector2i in Critters.AROUND:
				if game.open_at_home(tile + d) and game.home.can_cross(tile, d):
					ends[tile + d] = true
		for t: Vector2i in game.walker.find_path(from, ends):
			out.append(game.home.tile_middle(t))
	return out


## Straight to a point in little hops, or past the points in `by`. With a wall before it and no way round, it draws itself in
## here and comes out there.
func _slide(p: SmallCrabs.Pal, to: Vector3, secs: float, high: float, run: int, by: Array[Vector3] = []) -> void:
	var from := p.node.position
	var d := to - from
	if Vector2(d.x, d.z).length() > 0.05:
		p.yaw = atan2(d.x, d.z)
	var hops := maxf(1.0, roundf(d.length() / 1.1))
	if not by.is_empty() or game.home.is_walled(game.home.tile_at(from), game.home.tile_at(to)):
		_go_past(p, [from] + by + [to], secs, high, run)
		return
	p.node.create_tween().tween_method(func(k: float) -> void:
		if run == _run:
			p.flying = k < 1.0
			p.node.position = from.lerp(to, k) + Vector3(0, absf(sin(k * PI * hops)) * high * 0.6, 0), 0.0, 1.0, secs)


func _go_past(p: SmallCrabs.Pal, points: Array, secs: float, high: float, run: int) -> void:
	var slips := points.size() == 2
	var size := p.node.scale
	var n := points.size() - 1
	p.node.create_tween().tween_method(func(k: float) -> void:
		if run != _run:
			p.node.scale = size
			return
		p.flying = k < 1.0
		if slips:
			p.node.position = points[0] if k < 0.5 else points[1]
			p.node.scale = size * maxf(absf(2.0 * k - 1.0), 0.04)
			return
		var i := mini(int(k * n), n - 1)
		var at := k * n - i
		var way: Vector3 = points[i + 1] - points[i]
		if Vector2(way.x, way.z).length() > 0.05:
			p.yaw = atan2(way.x, way.z)
		p.node.position = points[i] + way * at + Vector3(0, absf(sin(at * PI)) * high * 0.4, 0), 0.0, 1.0, secs)


## The way the line goes from the shell, one step for each crab: wherever there is most room, straight if it can be, and
## round one corner rather than over the edge of the garden or through a wall.
func _line_way(tile: Vector2i, n: int) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var most := -INF
	var level: String = game.sim.terrace_of(tile)
	for d: Vector2i in PLACES:
		for turn: Vector2i in [d, Vector2i(d.y, d.x), Vector2i(-d.y, -d.x)]:
			for corner in range(1, n) if turn != d else [n]:
				var steps: Array[Vector2i] = []
				var room := 0.2 * absi(d.x) + (1.5 if turn == d else 0.0)
				var t := tile
				var back := false
				for i in n:  # Where even the bent line would run off the edge, it bends once more and comes back.
					back = back or i > corner and (game.sim.terrace_of(t + turn) != level or not game.home.can_cross(t, turn))
					steps.append(d if i < corner else (-d if back else turn))
					var walled: bool = not game.home.can_cross(t, steps[-1])
					t += steps[-1]
					if walled or game.sim.terrace_of(t) != level:
						room -= 10.0
					elif game.open_at_home(t) and t != game.walker.tile:
						room += 1.0
				if room > most:
					most = room
					best = steps
	return best


# --- The book -----------------------------------------------------------------------------------------------------


func open_book(page := "kinds") -> void:
	game.hud.close()
	game.sim.mark_seen("crab_book")
	game.sound.effect("page", 1.0, 0.8)
	book = CrabBook.new(self, page, game.hud._safe)
	game.hud.show_page(book)
	book.stand_among(game.satchel.shelf(), "book")


func close_book() -> void:
	if book and is_instance_valid(book):
		book.queue_free()
	book = null
	game.hud.show_page(null)
	if at_home and game.shore == null:
		_show_home()
	if game.sim.dirty:
		game.save()


## Something else has happened, such as coming back after hours away.
func cancel() -> void:
	unpress()
	_run += 1
	if _scene:
		_scene = false
		game._close_for = 0.0
		game.view.zoom = 1.0
	close_book()
	if at_home and is_instance_valid(at_home):
		at_home.queue_free()
	at_home = null
