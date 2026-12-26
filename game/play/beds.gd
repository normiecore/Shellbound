class_name BedPlay
extends Node
## The hollows in the dunes: planting in them, looking after what grows there, and seeing the place come back.
## The rules are in core/revive.gd, and world/dunes.gd draws it.

const PLACE := "dunes"
const AGAIN := 8.0  ## Seconds in which a second touch on a plant that wants nothing asks whether to dig it up.

var game: Node
var _spot := ""  ## The hollow that the satchel was opened for.
var _asked := ""
var _asked_at := -99.0
var _look := 0.0


func _init(main: Node) -> void:
	game = main


func _is_here() -> bool:
	return game.shore != null and game.ashore.part().place == PLACE


## Whether the player is by an empty hollow that this would grow in.
func has_room(id: String) -> bool:
	return _is_here() and Revive.suits(game.sim, PLACE, id) and Dunes.PLOTS.any(func(spot: String) -> bool: return not Revive.planted(game.sim, PLACE).has(spot))


## The one a touch is on and how far it is from it, or ["", INF].
func _under(at: Vector2) -> Array:
	var best := ["", game.REACH * 1.1]
	if _is_here():
		for spot: String in Dunes.PLOTS:
			var away: float = game.screen_gap(_middle(spot), at)
			if away < best[1]:
				best = [spot, away]
	return best if best[0] != "" else ["", INF]


func gap(at: Vector2) -> float:
	return _under(at)[1]


func _middle(spot: String) -> Vector3:
	var there: Shore = game.ashore.part()
	var high := 0.1
	var p: Dictionary = Revive.planted(game.sim, PLACE).get(spot, {})
	if game.content.plants.has(p.get("id", "")):
		high = minf(PlantModels.height(p.id, Revive.stage(game.sim, p, game.clock.now())) * 0.5, 0.7)
	return there.to_global(there.at(there.spot(spot)) + Vector3(0, high, 0))


func tap(at: Vector2) -> bool:
	var found: String = _under(at)[0]
	if found == "":
		return false
	game.sound.play("tap")
	game.walker.go([game.ashore.part().spot(found)] as Array[Vector2i], true, _use.bind(found))
	return true


func _use(spot: String) -> void:
	if not _is_here():
		return
	var sim: Sim = game.sim
	var now: float = game.clock.now()
	var words: Dictionary = game.words.beds
	var p: Dictionary = Revive.planted(sim, PLACE).get(spot, {})
	if p.is_empty():
		_spot = spot
		if _things().is_empty():
			var any: bool = not sim.state.bag.seeds.is_empty() or not sim.state.bag.potted.is_empty()
			game.hud.say(words.windy if any else words.none, 6.0)
			return
		game.satchel.open("bed")
		game.hud.say(words.choose, 4.0)
	elif not game.content.plants.has(p.id):  # From a newer build.
		game.hud.say(words.growing, 5.0)
	elif Revive.has_gift(sim, PLACE, spot, now):
		_pick(spot)
	elif Revive.can_water(sim, PLACE, spot, now):
		_water(spot)
	elif _asked == spot and game.time() - _asked_at < AGAIN:
		_asked = ""
		game.hud.open_choice(words.dig % game.content.name_of(p.id).to_lower(), [[words.dig_yes, _dig.bind(spot)], [words.dig_no, game.hud.close]])
	else:
		_asked = spot
		_asked_at = game.time()
		var up := Revive.stage(sim, p, now) == 2
		game.hud.say(of_a_plant(p.id, up, Revive.waits(sim, PLACE, spot, now), words.picked if up else words.growing), 6.0)
		game.sound.effect("plant", 1.0, 0.5)


## What a plant in a bed has to say, here and in the fields: its name, when there will be more of it, and how it is getting on.
func of_a_plant(id: String, up: bool, seconds: float, how: String) -> String:
	var when := Guide.in_words(seconds / 3600.0, game.clock.local_hour())
	return (game.words.beds.more if up else game.words.beds.bigger).format({"plant": game.content.name_of(id), "gift": game.content.plants[id].gift, "when": when}) + " " + how


## What could go in, for the satchel laid out for it: [[kind, id]].
func _things() -> Array:
	var bag: Dictionary = game.sim.state.bag
	var out := []
	for id: String in game.content.plants:
		if not Revive.suits(game.sim, PLACE, id):
			continue
		if int(bag.seeds.get(id, 0)) > 0:
			out.append(["seed", id])
		if MakeSpace.potted(game.sim, id) > 0:
			out.append(["potted", id])
	return out


func fill(_cloth: Cloth) -> void:
	for each: Array in _things():
		if each[0] == "seed":
			game.satchel.add_seed(each[1])
		else:
			game.satchel.add_potted(each[1])


func act(thing: Dictionary) -> void:
	game.hud.cloth.open = false
	game.hud.hush()
	if not _is_here() or not Revive.put_in(game.sim, PLACE, _spot, thing.kind, thing.id, game.clock.now()):
		return
	busy_with("sow", "scoop")
	_after()


## A moment of digging, watering or picking, and its sound.
func busy_with(what: String, heard: String) -> void:
	game.person.action = what
	if game.sound.has(heard):
		game.sound.effect(heard, 1.0, 0.8)
	await get_tree().create_timer(0.9).timeout
	if game.person.action == what:
		game.person.action = ""


func _water(spot: String) -> void:
	if Revive.water(game.sim, PLACE, spot, game.clock.now()):
		busy_with("water", "water")
		_after()


func _pick(spot: String) -> void:
	var from := _middle(spot)
	var got := Revive.pick(game.sim, PLACE, spot, game.clock.now())
	busy_with("pick", "pick")
	var flying := Node3D.new()
	game.add_child(flying)
	game.look.put_mesh(PlantModels.gift(got.gift), flying)
	flying.global_position = from
	game.into_satchel(flying, flying.queue_free)
	var gift: String = game.content.plants[got.gift].gift
	game.hud.got("%s%s%s" % [Sayings.capital(gift), game.words.links.twice if int(got.n) > 1 else "", ", and a seed" if got.seed else ""])
	_after()


func _dig(spot: String) -> void:
	game.hud.close()
	var id := Revive.dig_up(game.sim, PLACE, spot, game.clock.now())
	if id == "":
		return
	busy_with("sow", "scoop")
	game.hud.bump()
	_after()


func _after() -> void:
	game.shore.inland.show_revive(game.sim, game.clock.now(), true)
	game.save()


## The rules look after it wherever the player is. Here it is seen, and said the first time.
func step(dt: float) -> void:
	_look -= dt
	if _look > 0.0 or not _is_here():
		return
	_look = 1.0
	game.shore.inland.show_revive(game.sim, game.clock.now(), true)
	if Swamp.is_up(game.sim) and not game.sim.seen("swamp"):
		game.sim.mark_seen("swamp")
		game.nipper.later_here(game.words.beds.swamp)
	var at := Revive.step(game.sim, PLACE)
	if at > 0 and not game.sim.seen("revived:%d" % at):
		for i in range(1, at + 1):
			game.sim.mark_seen("revived:%d" % i)
		game.nipper.later_here(game.words.beds.steps[at - 1])
