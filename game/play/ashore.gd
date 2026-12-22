class_name Ashore
extends Node
## Going down to the beach and back. The crab turns, wades in, and lowers its small claw as a step. The beach is
## always there to see from the garden, so nothing has to be hidden while it happens.

const CLAW_X := 3.6  ## Where the claw comes down, measured from the crab's middle.
const CLAW_Z := 13.2
const HIGH := Vector3(-6.6, 7.3, 5.8)  ## The claw held up to the front of the garden, in metres, as the crab faces.
const STAND := Vector3(0, 0.62, 1.15)  ## Where the player stands on the claw, in the claw's own space.
const SEEN_FROM := 95.0  ## A beach is drawn when the crab is this near.

var game: Node
var shores := {}  ## Every beach in this build, made once.
var near := 0.0  ## 0 is where the crab rests, 1 is close in, facing the land.
var riding := false
var _run := 0  ## Goes up when a trip is cut short, so an old one knows to stop.
var _down := 0.0  ## How far the claw has come down, 0 to 1.
var _dressed := ""
var _left := 0  ## Things still lying about.
var _lying := 0.0  ## Seconds since one was picked up.


func _init(main: Node) -> void:
	game = main


func build() -> void:
	for id: String in game.content.places:
		var shore := Shore.new()
		game.add_child(shore)
		shore.build(game.look, id)
		shore.set_far(true)
		shores[id] = shore


func land() -> Shore:
	return shores[game.sim.state.crab.place]


## Puts out what is lying about and who is there. Called when the crab arrives and when the player steps off.
func dress() -> void:
	var place: String = game.sim.state.crab.place
	_dressed = place
	land().show_pickups(game.sim.pickups(place, game.clock.now()))
	land().show_life(game.sim)
	land().set_far(game.shore == null)


func step(dt: float) -> void:
	var at: Vector3 = game.crab.position
	for id: String in shores:
		shores[id].visible = Island.landing(id).origin.distance_to(at) < SEEN_FROM
	if not game.sim.is_walking() and _dressed != game.sim.state.crab.place:
		dress()
	if land().visible:
		var left := Guide.left_lying(game.sim, land().place) if game.shore else 0
		_lying = _lying + dt if left == _left else 0.0
		_left = left
		land().glimmer(game.time(), _lying if left > 0 else 0.0)
		land().animate(game.time(), dt, game.person.position if game.shore else Vector3(99, 0, 99))
	if riding:
		game.person.global_position = game.crab.on_claw(STAND)
		game.person.global_rotation = Vector3(0, game.crab.yaw(), 0)


## The crab's place and heading, part of the way in to the beach.
func pose(at_rest: Array) -> Array:
	if near <= 0.0:
		return at_rest
	var here := Island.landing(game.sim.state.crab.place)
	var step_at := land().at(land().spot("entry"))
	var close := here * Vector3(step_at.x - CLAW_X, 0, step_at.z + CLAW_Z)
	return [(at_rest[0] as Vector3).lerp(close, smoothstep(0.1, 1.0, near)), lerp_angle(at_rest[1], here.basis.get_euler().y + PI, smoothstep(0.0, 0.6, near))]


## Where the tip of the claw is held.
func claw_at() -> Vector3:
	var crab: CrabModel = game.crab
	var from := Transform3D(Basis(Vector3.UP, crab.yaw()), Vector3(crab.position.x, 0, crab.position.z)) * HIGH
	var to := land().transform * (land().at(land().spot("entry")) + Vector3(0, 0.45, 0))
	return from.lerp(to, _down)


func reset() -> void:
	_run += 1
	near = 0.0
	riding = false
	_down = 0.0
	game.crab.offer = 0.0
	game.crab.settling = 0.7
	_dressed = ""


# --- Down ---------------------------------------------------------------------------------------------------------


func can_go() -> bool:
	return not game.crab_is_moving() and game.shore == null


func go_down() -> void:
	if not can_go():
		game.hud.say("%s is still walking. You can go ashore when it stops." % game.sentence_name())
		return
	if not game.sim.go_ashore(game.clock.now()):
		return
	_run += 1
	var run := _run
	var crab: CrabModel = game.crab
	var person: PersonModel = game.person
	game.travel.leave()
	game.hud.close()
	game.hud.hush()
	game.set_mode(game.Mode.MOVING)
	dress()
	land().set_far(false)
	game.walker.go([game.free_tile_near(Vector2i(0, 5))] as Array[Vector2i], false, func() -> void: person.rotation.y = 0.0)
	crab.settling = 2.2
	crab.sit = 0.75
	_ease("near", 1.0, 2.7, Tween.TRANS_SINE)
	await _wait(0.5)
	if run != _run:
		return
	game.view.recentre()
	game.view.shot = "claw"
	await _wait(1.3)
	if run != _run:
		return
	_down = 0.0
	create_tween().tween_property(crab, "offer", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _wait(0.95)
	while run == _run and game.walker.is_walking():
		await get_tree().process_frame
	if run != _run:
		return
	await _hop(func() -> Vector3: return crab.on_claw(STAND), 0.34, 0.5)
	if run != _run:
		return
	riding = true
	game.sound.effect("step", 0.8, 1.0)
	await _wait(0.2)
	if run != _run:
		return
	# Down in a little over a second, slow to start and heavy at the end.
	_ease("_down", 1.0, 1.2, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	await _wait(1.14)
	if run != _run:
		return
	game.knock(0.9)
	game.buzz(0.8)
	game.sound.play("rumble")
	game.hands.puff(land().transform * (land().at(land().spot("entry")) + Vector3(0, 0, 0.6)), 1.3)
	await _wait(0.4)
	if run != _run:
		return
	riding = false
	var entry: Vector2i = land().spot("entry")
	var to: Vector3 = land().transform * land().at(entry)
	await _hop(func() -> Vector3: return to, 0.42, 0.45)
	if run != _run:
		return
	game.sound.play("step")
	game.shore = land()
	person.reparent(land())
	person.scale = Vector3.ONE * 0.95
	game.walker.enter(entry, land().at, land().can_walk)
	game.view.rebase(land().rotation.y)
	game.set_mode(game.Mode.SHORE)
	create_tween().tween_property(crab, "offer", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	crab.sit = 0.0
	crab.settling = 0.7
	_ease("near", 0.45, 3.0, Tween.TRANS_SINE)
	if int(game.sim.state.places[land().place].visits) == 1:
		game.hud.say(game.words.arrive[land().place])
	game.save()


# --- Up -----------------------------------------------------------------------------------------------------------


func go_up() -> void:
	if game.mode != game.Mode.SHORE:
		return
	_run += 1
	var run := _run
	var crab: CrabModel = game.crab
	var person: PersonModel = game.person
	game.hud.close()
	game.hud.hush()
	game.set_mode(game.Mode.MOVING)
	game.view.shot = "shore"
	game.sound.play("crab")
	crab.settling = 2.2
	crab.sit = 0.75
	_down = 1.0
	_ease("near", 1.0, 1.8, Tween.TRANS_SINE)
	game.walker.go([land().spot("entry")] as Array[Vector2i], false)
	await _wait(1.0)
	if run != _run:
		return
	create_tween().tween_property(crab, "offer", 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _wait(0.88)
	if run != _run:
		return
	game.knock(0.6)
	game.sound.play("rumble")
	while run == _run and game.walker.is_walking():
		await get_tree().process_frame
	if run != _run:
		return
	await _hop(func() -> Vector3: return crab.on_claw(STAND), 0.4, 0.5)
	if run != _run:
		return
	riding = true
	game.sound.effect("step", 0.8, 1.0)
	game.view.rebase(crab.yaw())
	game.view.recentre()
	game.view.shot = "claw"
	game.shore = null
	person.reparent(game.home)
	person.scale = Vector3.ONE * 0.95
	await _wait(0.25)
	if run != _run:
		return
	_ease("_down", 0.0, 1.3, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
	await _wait(1.35)
	if run != _run:
		return
	riding = false
	var tile: Vector2i = game.free_tile_near(Vector2i(0, 5))
	await _hop(func() -> Vector3: return game.home.to_global(game.home.tile_middle(tile)), 0.36, 0.5)
	if run != _run:
		return
	game.sound.play("step")
	game.walker.enter(tile, game.home.tile_middle, game.open_at_home)
	_home_again()
	game.set_mode(game.Mode.HOME)
	create_tween().tween_property(crab, "offer", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	crab.sit = 0.0
	_ease("near", 0.0, 3.4, Tween.TRANS_SINE)
	game.save()
	await _wait(3.4)
	if run == _run:
		crab.settling = 0.7


func _home_again() -> void:
	land().set_far(true)
	game.sim.come_home(game.clock.now())
	game.home.refresh()
	game.home.show_animals()


## Straight home without the walk, when hours have gone by with the phone away.
func leave_now() -> void:
	var out: bool = game.shore != null or game.mode == game.Mode.MOVING
	reset()
	if not out:
		return
	if game.person.get_parent() != game.home:
		game.person.reparent(game.home, false)
	game.shore = null
	game.walker.enter(game.free_tile_near(Vector2i(2, 4)), game.home.tile_middle, game.open_at_home)
	_home_again()


# --- Moving about -------------------------------------------------------------------------------------------------


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _ease(what: String, to: float, seconds: float, curve: Tween.TransitionType, way := Tween.EASE_IN_OUT) -> void:
	create_tween().tween_property(self, what, to, seconds).set_trans(curve).set_ease(way)


## A jump to somewhere that may itself be moving.
func _hop(to: Callable, seconds: float, high: float) -> void:
	var person: PersonModel = game.person
	var from := person.global_position
	var run := _run
	var t := 0.0
	while t < 1.0 and run == _run:
		await get_tree().process_frame
		t = minf(1.0, t + get_process_delta_time() / seconds)
		var goal: Vector3 = to.call()
		person.global_position = from.lerp(goal, smoothstep(0.0, 1.0, t)) + Vector3(0, sin(t * PI) * high, 0)
		var way := goal - from
		if Vector2(way.x, way.z).length() > 0.3:
			person.global_rotation = Vector3(0, atan2(way.x, way.z), 0)


# --- What is under a touch ----------------------------------------------------------------------------------------


## How far along a ray the crab's body is, or INF.
func crab_along(origin: Vector3, ray: Vector3, radius := 7.0) -> float:
	var middle: Vector3 = game.crab.position + Vector3(0, 5.0, 0)
	var along := (middle - origin).dot(ray)
	return along if along > 0.0 and (origin + ray * along).distance_to(middle) < radius else INF


## Whether a tap from the garden falls on the beach or the sand behind it.
func beach_under(origin: Vector3, ray: Vector3) -> bool:
	if not can_go() or ray.y > -0.01 or crab_along(origin, ray) < INF:
		return false
	var p := land().transform.affine_inverse() * (origin + ray * ((0.4 - origin.y) / ray.y))
	return absf(p.x) < 22.0 and p.z > -40.0 and p.z < 8.5


## The middle of the beach, for the name over it.
func beach_middle() -> Vector3:
	return land().transform * Vector3(0, 1.5, 2.0)


# --- On the beach -------------------------------------------------------------------------------------------------


func tap(at: Vector2, origin: Vector3, ray: Vector3) -> void:
	if game.crabs.tap_ashore(at):
		return
	var shore: Shore = game.shore
	var sim: Sim = game.sim
	var spots: Array = sim.state.places[shore.place].spots
	var best: float = game.REACH
	var pick := -1
	for i in spots.size():
		var gap: float = game.screen_gap(shore.pickup_nodes[i].global_position + Vector3(0, 0.15, 0), at)
		if not spots[i].taken and gap < best:
			best = gap
			pick = i
	# The nearest thing to the touch wins, so a shell lying beside someone doesn't get in the way of talking.
	var hidden: bool = shore.place == "long_sand" and "s_teapot" not in sim.state.secrets
	if pick >= 0:
		var others := INF
		for who: String in shore.people:
			others = minf(others, game.screen_gap(shore.people[who].global_position + Vector3(0, 0.8, 0), at))
		if hidden:
			others = minf(others, game.screen_gap(shore.transform * shore.at(shore.spot("secret")), at))
		if others < best:
			pick = -1
	if pick >= 0:
		game.walker.go([shore.pickup_tile(pick)] as Array[Vector2i], true, _take.bind(pick))
		return
	if game.nipper.touched_by(at):
		game.nipper.ask()
		return
	for who: String in shore.people:
		if game.screen_gap(shore.people[who].global_position + Vector3(0, 0.8, 0), at) < game.REACH * 1.2:
			game.walker.go([shore.spot(who)] as Array[Vector2i], true, func() -> void: talk_to_bartle([]))
			return
	for id: String in shore.animals:
		if game.screen_gap(shore.animals[id].global_position + Vector3(0, 0.3 if id != "hawk_moths" else 1.2, 0), at) < game.REACH * 1.2:
			var lines: Array = game.words.creatures_ashore[id]
			var looks := int(sim.state.places[shore.place].get("looks", 0))
			game.hud.say(lines[looks % lines.size()])
			sim.state.places[shore.place].looks = looks + 1
			game.sound.play("chirp")
			return
	if hidden and game.screen_gap(shore.transform * shore.at(shore.spot("secret")), at) < game.REACH:
		game.walker.go([shore.spot("secret")] as Array[Vector2i], true, _dig)
		return
	if game.chill.tap(at, origin, ray):
		return
	var hit := _tile_under(origin, ray)
	if crab_along(origin, ray) < hit[1]:
		go_up()
	elif hit[0] != null:
		game.sound.play("step")
		game.walker.go([hit[0]] as Array[Vector2i], not shore.can_walk(hit[0]))
	else:
		look_for_crab()


## A touch on the water brings the view round to where the crab is waiting.
func look_for_crab() -> void:
	game.turn_towards(game.crab.position)


## The tile a ray meets first and how far away it is.
func _tile_under(origin: Vector3, ray: Vector3) -> Array:
	var shore: Shore = game.shore
	var inv := shore.transform.affine_inverse()
	var o := inv * origin
	var d := inv.basis * ray
	var near_to := INF
	var found: Variant = null
	if d.y >= 0.0:
		return [null, INF]
	for y in Shore.SIZE:
		for x in Shore.SIZE:
			var h := Shore.tile_height(shore.place, Vector2i(x, y))
			if h < 0.0:
				continue
			var t := (h - o.y) / d.y
			var p := o + d * t
			if t < near_to and absf(p.x - x + 7.5) <= 0.5 and absf(p.z - y + 7.5) <= 0.5:
				near_to = t
				found = Vector2i(x, y)
	return [found, near_to]


func _take(index: int) -> void:
	game.person.action = "pick"
	await _wait(0.35)
	game.person.action = ""
	if game.shore == null:
		return
	var kind: String = game.sim.take(game.shore.place, index)
	if kind == "":
		return
	var node: Node3D = game.shore.pickup_nodes[index]
	game.into_satchel(node, node.hide)
	game.sound.play("pick")
	game.hud.say("%s seed." % game.content.name_of(kind.trim_prefix("seed:")) if kind.begins_with("seed:") else kind.capitalize() + ".", 1.6)


func _dig() -> void:
	game.person.action = "dig"
	game.sound.play("dig")
	await _wait(1.6)
	game.person.action = ""
	if game.shore and game.sim.find_secret("s_teapot", game.clock.now()):
		game.shore.show_life(game.sim)
		game.hud.open_talk("", game.words.teapot, func() -> void:
			game.hud.close()
			game.hud.bump()
			game.nipper.later(game.words.nipper.teapot))


func talk_to_bartle(at_home: Array) -> void:
	var hud: Hud = game.hud
	var words: Dictionary = game.words
	if not at_home.is_empty():
		hud.open_talk("Bartle", [at_home[int(game.sim.talk("bartle")) % at_home.size()]], hud.close)
		return
	var talks: int = game.sim.talk("bartle")
	var chosen: String = game.sim.state.choices.get("c_lamp", "")
	if talks == 1:
		hud.open_talk("Bartle", words.bartle[0], hud.close)
	elif chosen == "":
		hud.open_talk("Bartle", words.bartle[1], func() -> void:
			hud.open_choice("Light the river lamp for Bartle? It stays that way.", [
				["Light it", _choose_lamp.bind("lit")], ["Leave it dark", _choose_lamp.bind("dark")], ["Decide another day", hud.close]]))
	elif talks % 2:
		var more: Array = words.bartle_lit if chosen == "lit" else words.bartle_dark
		hud.open_talk("Bartle", [more[(talks / 2) % more.size()]], hud.close)
	else:
		hud.open_talk("Bartle", words.bartle[2 + (talks / 2) % (words.bartle.size() - 2)], hud.close)


func _choose_lamp(option: String) -> void:
	game.hud.close()
	game.sim.choose("c_lamp", option, game.clock.now())
	game.shore.show_life(game.sim)
	game.sound.play("grow")
	game.hud.say("The lamp catches on the second try. The landing turns gold." if option == "lit" else "You leave it. Out in the channel, something blue comes and goes.", 5.0)
