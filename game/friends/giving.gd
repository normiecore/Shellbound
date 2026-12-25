class_name Giving
extends RefCounted
## Presents in a visit: handing one over, what happens when the line drops on the way, and unwrapping. friends/together.gd holds it.

var together: Together
var game: Node:
	get: return together.game


func _init(of: Together) -> void:
	together = of


## `mine` is out of the player's own satchel. Returns whether there was one to give.
func _give(to: String, gift: Dictionary, with: Dictionary, mine: bool) -> bool:
	var sent := Friends.send_off(game.sim, gift) if mine else {}
	if mine and sent.is_empty():
		return false
	gift.merge(Friends.story_of(sent.get("item", {})))  # Something made together keeps its names.
	var n := together.party._gift_n + 1  # Known beforehand, because the answer can come before present() returns.
	together._giving[n] = {"gift": gift, "mine": mine, "to": to, "why": with.get("why", ""), "sent": sent}
	together.party.present(to, gift, with)
	return true


## A guest pulls something up out of the satchel. It is wrapped and left where they stand.
func leave_gift(thing: Dictionary, index: int) -> void:
	var gift := {"kind": thing.kind, "id": thing.id}
	if not together.away.pal.is_empty() and Friends.can_be_given(game.content, gift) and Friends.held(game.sim, gift) > 0:
		together.neighbours.leave_gift(gift, index)
		return
	if together.party == null or not Friends.can_be_given(game.content, gift) or Friends.held(game.sim, gift) < 1:
		game.hud.cloth.refuse(index)
		return
	game.hud.cloth.open = false
	game.sound.effect("page", 1.2, 0.7)
	game.person.action = ""
	_give(together.party.host, gift, {"tile": [game.walker.tile.x, game.walker.tile.y], "why": "parcel"}, true)


## Something held out to somebody and let go over them. Returns whether it was taken for them.
func hand_to(job: Dictionary, points: Array) -> bool:
	if not together.hosting() or job.how not in ["gift", "dish"]:
		return false
	for point: Vector2 in points:
		var id := together.company.at(point, 46.0)
		if id != "":
			return _give(id, {"kind": job.how, "id": job.id}, {"why": "gift"}, true)
	return false


## The other phone has it, or never will.
func _answered(n: int, ok: bool) -> void:
	if not together._giving.has(n):
		return
	var given: Dictionary = together._giving[n]
	var is_too_new := together._too_new.erase(given.to)
	together._giving.erase(n)
	if not given.mine:
		if not ok and not is_too_new and together.party and not together.party.is_over():
			_owe(given.to, given.gift, given.why)
		return
	Friends.settle(game.sim, given.sent, ok)
	if ok:
		game.save()
	var thing := Friends.thing_name(game.content, given.gift)
	if not ok and is_too_new:
		together.say("too_new", {"host": _name_now(given.to)}, 5.0)
		return
	match given.why:
		"parcel":
			if ok:
				together.say("left_gift", {"host": _name_now(given.to)})
			else:
				together.say("no_room" if together.party and not together.party.is_over() else "gift_back", {"host": _name_now(given.to)}, 5.0)
		"gift":
			if ok:
				together.say("gave", {"name": _name_now(given.to), "thing": thing})
			else:
				together.say("gift_back", {"host": _name_now(given.to)}, 5.0)
		"pot":
			if ok:
				game.hud.say("In goes the %s." % thing, 2.5)
			else:
				together.say("pot_full" if together.party and not together.party.is_over() else "gift_back", {"host": _name_now(given.to), "thing": thing}, 5.0)


## A copy, a cushion or a bowl waits for them here. Nobody cheers over a blanket any more by then, so the cushion is just given.
func _owe(to: String, gift: Dictionary, why: String) -> void:
	together._owed.get_or_add(to, []).append([gift, {"why": "" if why == "sewn" else why}])


## They do have it, though we had given up on them. `home` is the one it was given from.
func _arrived_after_all(to: String, gift: Dictionary, with: Dictionary, home: Dictionary) -> void:
	if together._owed.has(to):
		together._owed[to] = together._owed[to].filter(func(owed: Array) -> bool: return not is_same(owed[0], gift))
	if with.get("why") not in ["parcel", "gift", "pot"] or not is_same(home, game.sim.state) or not Friends.let_go(game.sim, gift):
		return
	game.save()
	var text := together._start_name(Friends.say("gave", {"name": _name_now(to), "thing": Friends.thing_name(game.content, gift)}))
	if together._turning:
		together._waiting_text = (together._waiting_text + " " + text).strip_edges()
	elif together._waiting_text != "" and game.hud.toast_text() == together._waiting_text:
		game.hud.say(together._waiting_text + " " + text, 6.0)
	else:
		game.hud.say(text, 4.0)


func _name_now(id: String) -> String:
	return together.called(id) if together.party and together.party.people.has(id) else str(together._last_names.get(id, together._parting_names.get(id, "your friend")))


## Something somebody hands over. Returns whether there was somewhere to put it. Called once for each present.
func _take(from: String, gift: Dictionary, with: Dictionary) -> bool:
	var why := str(with.get("why", ""))
	if why == "bowl" and Friends._is(gift.get("kind"), "dish") and Friends.is_too_new(game.content, gift):
		gift = {"kind": "dish", "id": "pot_luck"}  # Nobody who put something in the pot goes without.
	if not Friends.can_be_given(game.content, gift):
		if Friends.is_too_new(game.content, gift):
			together.party.tell("too_new", {}, from)  # Said before the answer, so they know why.
		return false
	var thing := Friends.thing_name(game.content, gift)
	if not together.hosting():
		if from != together.party.host or not Friends.is_given_by_hosts(gift):
			return false
		Friends.receive(game.sim, gift)
		game.hud.bump()
		match why:
			"copy": game.hud.say(Friends.say("build_copy"), 5.0)
			"sewn": pass  # The blanket says it.
			"bowl": together.say("pot_done", {"dish": Kitchen.about(gift.id).name}, 5.0)
			_: together.say("given", {"name": together.called(from), "thing": thing})
		return true
	if why == "pot":
		return together._into_pot(from, gift)
	var at := together.company.tile_of(from) if together.company.people.has(from) else Vector2i(4, 4)
	var parcel := Friends.leave_parcel(game.sim, gift, at, together._card(from).name, game.clock.now(), _in_use())
	if parcel.is_empty():
		return false
	together.guests.did(from, "parcel")
	game.hands.look_again()
	game.home.refresh()
	game.home.pop(int(parcel.uid), 0.25)
	if game.shore == null:
		game.hands.thud(Friends.PARCEL, 0.8)
	together.say("parcel_from", {"name": together.called(from)}, 4.5)
	return true


## Tiles where somebody stands or something is being built.
func _in_use() -> Dictionary:
	var out := together.company.tiles().merged({together.company.tile_of("me"): "me"})
	for tile in together._site_cells() if not together.site.is_empty() else []:
		out[tile] = "site"
	return out


## The host opens one, today or any other day.
func open_parcel(item: Dictionary) -> void:
	game.walker.go([Sim.tile_of(item)] as Array[Vector2i], true, func() -> void: unwrap(item))


func unwrap(item: Dictionary) -> void:
	var node: Node3D = game.home.things.get(int(item.uid))
	var at: Vector3 = node.global_position + Vector3(0, 0.4, 0) if node else game.person.global_position
	var gift := Friends.open_parcel(game.sim, item)
	if gift.is_empty():
		if item in game.sim.state.home.items:
			together.say("parcel_later")
		return
	game.home.refresh()
	game.crabs.sparkle(at)
	game.crabs.tune([0, 4, 7, 12], 0.09, 0.4)
	game.sound.effect("gift", 1.0, 0.8)
	game.buzz(0.4)
	var mesh := _mesh_of(gift)
	if mesh:
		var flying := Node3D.new()
		game.add_child(flying)
		game.look.put_mesh(mesh, flying)
		flying.global_position = at
		flying.scale = Vector3.ONE * (0.6 if gift.kind == "stored" else 1.0)
		game.into_satchel(flying, flying.queue_free)
	together.say("parcel_open", {"thing": together._start_name(Friends.thing_name(game.content, gift)), "name": Friends.name_of(str(item.get("from", "")))}, 5.0)


func _mesh_of(gift: Dictionary) -> Mesh:
	match gift.kind:
		"gift": return PlantModels.gift(gift.id)
		"seed": return PlantModels.body(gift.id, 0)
		"dish": return FoodModels.bowl(gift.id)
		"stored": return ObjectModels.get_mesh(gift.id)
	return null
