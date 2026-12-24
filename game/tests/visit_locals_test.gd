extends "res://tests/together_test.gd"
## Whoever lives at Ann's, as Ben finds them when he visits: animals she has raised and those with a name, somebody sitting on
## the crab, somebody at her table, and what they all wear. They have a few words for him, and nobody's story moves by it. He
## walks into her room, up her stairs and out again, and the roof opens over him. Then the same in a kept copy of her home.
##   godot --headless --path game -s res://tests/visit_locals_test.gd
## Takes the same extras as together_test.gd.

const ROOM := [Vector2i(3, 0), Vector2i(4, 0), Vector2i(3, 1), Vector2i(4, 1)]
const TELLS := ["neighbours", "kin", "folk", "favours", "wildlife", "sayings", "creatures", "people", "seen", "choices", "tales", "links"]  ## Where a story is kept.

var copy := {}


func _initialize() -> void:
	words_hold()
	await set_up(["ann", "ben"])
	furnish()
	await play([come_over, who_is_there, what_they_wear, no_names, talk_to_them, one_goes, a_room, upstairs, walls_change, home_again, remembered, kept_copy, nonsense])
	finish("Visit locals test")


## Nobody has met anybody yet.
func home_for(who: String) -> Dictionary:
	var state := super(who)
	state.neighbours = {}
	return state


func words_hold() -> void:
	check(Locals.fault() == "", Locals.fault())
	var young: Dictionary = Kin.USUAL.merged({"uid": 9, "id": "tree_frog", "from": "born", "creature": "tree_frog", "parents": [2], "age": "little", "name": "Private Tadpole"}, true)
	var seen: Array = Friends.tidy_kin({"mine": [young]}).mine
	check(seen.size() == 1 and seen[0].from == "born" and seen[0].age == "little" and seen[0].name == "", "whoever hatched there is seen, without the name it was given: %s" % [seen])


func furnish() -> void:
	var ann: Sim = phones.ann.sim
	var now: float = phones.ann.main.clock.now()
	var h := ann.state
	h.home.items = h.home.items.filter(func(i: Dictionary) -> bool: return i.id == "lantern")
	h.home.plants = h.home.plants.filter(func(p: Dictionary) -> bool: return p.tile == [2, 3])
	h.bag.materials = {"driftwood": 200, "stone": 200, "fibre": 200}
	House.forget()
	for tile: Vector2i in ROOM:
		check(House.change(ann, "wall_timber+shingle", tile, now) == "", "a room stands at %s" % tile)
	for tile: Vector2i in ROOM:
		check(House.change(ann, "wall_timber+shingle", House.up(tile), now) == "", "and a floor above it")
	h.home.items.append({"id": "table", "uid": 900, "tile": [0, 2], "turn": 0, "from_place": "long_sand", "skin": null, "placed_utc": now, "placed_at": "long_sand", "memory": null})
	h.home.next_uid = 2000
	for id: String in ["crablets", "gull", "penguin", "tree_frog"]:
		h.creatures[id] = {"step": "settled", "since_utc": now - 90000.0, "home_uid": null}
	var pocket: Dictionary = Kin.USUAL.duplicate(true)
	pocket.merge({"uid": 1, "name": "Pocket", "who": "little_one", "age": "young", "kind": "ginger", "moments": [{"what": "came", "t": now, "thing": ""}]}, true)
	var frog: Dictionary = Kin.USUAL.duplicate(true)
	frog.merge({"uid": 2, "id": "tree_frog", "name": "Private Frog", "from": "settled", "creature": "tree_frog"}, true)
	var wombat: Dictionary = Kin.USUAL.duplicate(true)
	wombat.merge({"uid": 3, "id": "wombat", "name": "Private Wombat"}, true)
	h.kin = {"mine": [pocket, frog, wombat], "next_uid": 4, "news": [], "came": true}
	for each: Array in [["animal:1", "straw_hat"], ["named:pim", "straw_hat"], ["crab:1", "bow"], ["animal:3", "bow"]]:
		Wardrobe.arrive_in(ann, each[0], each[1])
	Folk.of(ann).aboard = [{"id": "r_hetty", "who": "baker", "walks": int(h.crab.walks), "visit": int(Folk.of(ann).visit)}, {"id": "r_p", "who": "p", "walks": int(h.crab.walks), "visit": int(Folk.of(ann).visit)}]
	Folk.of(ann).caller = {"who": "olive", "visit": int(Folk.of(ann).visit)}
	ann.mark_seen("water")
	ann.dirty = true
	phones.ann.main.home.refresh()
	phones.ann.main.home.show_animals()


func locals() -> LocalsAway:
	return away("ben").locals


func pocket_there(who: LocalsAway) -> Critters.One:
	for one in who.kin.ones:
		if int(one.own.uid) == 1:
			return one
	return null


func come_over() -> void:
	await gather(["ben"])
	await until(func() -> bool: return locals().kin.ones.size() == 2 and locals().seated.size() == 1 and is_instance_valid(locals()._caller), "everybody who lives there is seen")


func who_is_there() -> void:
	var mine: Critters.One = phones.ann.main.kin._one_of(1)
	var theirs := pocket_there(locals())
	check(theirs.id == "quokka" and theirs.kind == mine.kind and is_equal_approx(theirs.as_big, KinPlay.SIZE.young), "the little one looks as it does at home")
	check(locals().seated.keys() == ["baker"], "Hetty sits on the crab, and whoever isn't to be told of doesn't: %s" % [locals().seated.keys()])
	check(locals()._caller_who == "olive" and locals()._caller_at == phones.ann.main.islanders.tea_at(), "Olive sits where Ann sees her")
	check(not phones.ben.main.open_at_home(locals()._caller_at), "and nobody walks into her")
	for i in 4:
		mine.range_ = phones.ann.main.kin.out._reach(mine, {})
		var to: Vector2i = mine.range_.keys()[(i * 5 + 3) % mine.range_.size()]
		phones.ann.main.kin.out._go(mine, to)
		await wait(4.0)
	mine.wait = 60.0
	mine.given = true
	await until(func() -> bool: return mine.path.is_empty() and theirs.path.is_empty() and theirs.flight.is_empty() and theirs.tile == mine.tile, "they see it in the same place: %s %s" % [mine.tile, theirs.tile])
	await picture("ann", "who_lives_here")
	await picture("ben", "who_lives_here")


func what_they_wear() -> void:
	var theirs: Sim = away("ben").sim
	check(Wardrobe.on(theirs, "animal:1").has("head") and pocket_there(locals()).node.get_meta("worn", {}).has("head"), "the little one has its hat on")
	var pim: Animal = away("ben").home.crablets().one("pim")
	check(pim.get_meta("worn", {}).has("head"), "and so has Pim")
	var crab: SmallCrabs.Pal = away("ben").pals.find_pal(1)
	check(crab != null and crab.dressed, "and the small crab its bow")
	var ann: Sim = phones.ann.sim
	for item: Dictionary in Wardrobe.items_on(ann, "animal:1"):
		Wardrobe._free(item)
	await until(func() -> bool: return pocket_there(locals()).node.get_meta("worn", {}).is_empty(), "and takes it off when Ann does")


func no_names() -> void:
	for text: String in wire.log:
		if "Private" in text or "r_p" in text:
			check(false, "never sent: " + text.left(100))
			return
	check(not JSON.stringify(away("ben").sim.state).contains("Private"), "no name that Ann typed")
	var kin: Array = Kin.mine(away("ben").sim)
	check(kin.size() >= 3 and kin[0].name == "Pocket" and kin[1].name == "" and kin[0].moments.is_empty(), "only the one that is the same in every home")


func stories(who: String) -> String:
	var out := {}
	for part: String in TELLS:
		out[part] = phones[who].sim.state.get(part)
	return JSON.stringify(out)


func close_talk() -> void:
	var main: Node = phones.ben.main
	for i in 8:
		if not main.close.is_on():
			break
		await tap_at("ben", Vector2(195, 150))
		await wait(0.5)
	check(not main.close.is_on() and not main.hud.is_open(), "the talk is over")


func talk_to_them() -> void:
	var before := [stories("ann"), stories("ben")]
	var main: Node = phones.ben.main
	var line := away("ben").home.crablets()
	for each: Array in [["pim", line.one("pim")], ["tuck", line.one("tuck")], ["baker", locals().seated.baker], ["olive", locals()._caller], ["little_one", pocket_there(locals()).node]]:
		var said := []
		var hear := func(l: String) -> void: said.append(l)
		main.close.said.connect(hear)
		locals().talk(each[0], each[1])
		check(main.close.is_on() and main.hud.has_bubble(), each[0] + " has something to say")
		await wait(0.6)
		if each[0] in ["pim", "baker"]:
			await picture("ben", "talks_" + each[0])
		check(said[0] == Locals.data.who[each[0]].hello[0], "%s says hello as to a stranger: %s" % [each[0], said])
		await close_talk()
		said.clear()
		locals().talk(each[0], each[1])
		await wait(0.3)
		check(said[0] in Locals.data.who[each[0]].chat, "and something else the next time: %s" % [said])
		await close_talk()
		main.close.said.disconnect(hear)
	check(main.view.shot == "home", "the view stays where it was")
	check([stories("ann"), stories("ben")] == before, "nobody's story has moved")
	check(Locals.seen(phones.ben.sim) == ["pim", "tuck", "baker", "olive", "little_one"], "Ben's phone knows whom he met: %s" % [Locals.seen(phones.ben.sim)])
	check(not Named.is_met(phones.ben.sim, "pim") and not Folk.is_known(phones.ben.sim, "olive"), "but they aren't met at home")
	# By touching the screen, where nobody stands in front.
	for i in 24:
		var at := on_screen("ben", locals().seated.baker.global_position + Vector3(0, Islanders.ALOFT, 0))
		if Rect2(30, 140, 330, 560).has_point(at) and company("ben").at(at) == "" and main.hands.thing_at(at).is_empty() and not main.together.button_has(at):
			break
		main.view.turn += 0.3
		await wait(0.4)
	await wait(1.0)
	await tap_at("ben", on_screen("ben", locals().seated.baker.global_position + Vector3(0, Islanders.ALOFT, 0)))
	await until(func() -> bool: return main.close.is_on(), "a touch on Hetty is answered: %s %s %s" % [on_screen("ben", locals().seated.baker.global_position + Vector3(0, Islanders.ALOFT, 0)), main.hud.toast_text(), main.hands.gap_to_thing])
	await close_talk()


func one_goes() -> void:
	Folk.of(phones.ann.sim).aboard.clear()
	Folk.of(phones.ann.sim).caller = {}
	phones.ann.sim.state.kin.mine = phones.ann.sim.state.kin.mine.filter(func(c: Dictionary) -> bool: return c.id != "wombat")
	await until(func() -> bool: return locals().seated.is_empty() and not is_instance_valid(locals()._caller) and locals().kin.ones.size() == 1, "whoever leaves is gone for the guest too")


func roof_shut(who: String) -> bool:
	return phones[who].main.here_home().houses._groups.values().filter(func(g: Dictionary) -> bool: return g.up).all(func(g: Dictionary) -> bool: return g.shown == HouseView.WHOLE)


func a_room() -> void:
	var main: Node = phones.ben.main
	check(House.map(away("ben").sim).size() == 8, "Ann's rooms stand at Ben's, too: %d" % House.map(away("ben").sim).size())
	await until(func() -> bool: return roof_shut("ben"), "with the roof on")
	await picture("ben", "roof_on")
	var into: Vector2i = ROOM.filter(func(t: Vector2i) -> bool: return main.open_at_home(t))[0]
	check(main._go_in(into), "a touch on the house goes in")
	await until(func() -> bool: return House.down(main.walker.tile) in ROOM, "Ben is in the room")
	await wait(1.0)
	check(not roof_shut("ben"), "the roof opens over him")
	check(roof_shut("ann"), "and stays on for Ann, who is outside")
	await picture("ben", "in_a_room")


func upstairs() -> void:
	var main: Node = phones.ben.main
	var foot: Variant = House.plan(away("ben").sim).stairs.keys().filter(func(t: Vector2i) -> bool: return not House.is_up(t))[0]
	check(main._climb(foot), "a touch on the stairs")
	await until(func() -> bool: return House.is_up(main.walker.tile) and not main.walker.is_walking(), "he goes up")
	await wait(1.0)
	await picture("ben", "upstairs")
	await until(func() -> bool: return House.is_up(company("ann").people.ben.walker.tile), "and Ann's phone has him up there")
	check(main._climb(House.up(foot)) or main._climb(foot), "and down")
	await until(func() -> bool: return not House.is_up(main.walker.tile) and not main.walker.is_walking(), "he comes down again")
	var out: Vector2i = main.free_tile_near(Vector2i(1, 4))
	main.walker.go([out] as Array[Vector2i], false)
	await until(func() -> bool: return main.walker.tile == out, "and out of the door")
	await wait(1.0)
	check(roof_shut("ben"), "the roof closes behind him")


func walls_change() -> void:
	var ann: Sim = phones.ann.sim
	for tile: Vector2i in ROOM:
		House.change(ann, "wall_stone+shingle", tile, phones.ann.main.clock.now())
	phones.ann.main.home.refresh()
	await until(func() -> bool: return House.at(away("ben").sim, ROOM[0]).wall == "stone" and House.plan(away("ben").sim).tiles[ROOM[0]].wall == "stone", "new walls are seen at once")


func home_again() -> void:
	copy = JSON.parse_string(Visits.copy_of(phones.ann.sim))
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben walks home")
	check(phones.ben.main.home.visible and locals().kin == null and locals().seated.is_empty(), "and leaves everybody there")
	await wait(1.0)


func remembered() -> void:
	var ben: Sim = phones.ben.sim
	ben.state.creatures.crablets = {"step": "settled", "since_utc": 0.0, "home_uid": null}
	var chapter := Named.ready(ben, "pim", phones.ben.main.clock.now())
	var said: Array = Residents.lines(ben, "pim", chapter)
	check(said[0] == Locals.data.who.pim.back and said.size() > 2, "Pim remembers him: %s" % [said])
	check(Folk.next(ben, "olive").say[0] == Locals.data.who.olive.back, "and so does Olive")
	check(Folk.next(ben, "ines").say[0] != Locals.data.who.ines.back, "Ines hasn't seen him before")
	Named.tell(ben, "pim", phones.ben.main.clock.now())
	check(Locals.back(ben, "pim").is_empty(), "it is only said once")
	check(Locals.lines(ben, "pim", 0, "Fern")[0] in Locals.data.who.pim.chat, "somebody he knows from home knows him on a visit")
	phones.ben.main.save()
	check(SaveFile.new(phones.ben.path).read().friends.seen.size() == 5, "it is kept")
	ben.state.friends.seen = "RUDE"
	check(Locals.seen(ben).is_empty(), "and nonsense there is nobody")


func kept_copy() -> void:
	var ben: Node = phones.ben.main
	var read := Visits.read_copy(JSON.stringify(copy), phones.ben.sim, "ann")
	check(not read.is_empty(), "a kept copy can be read")
	var pal := {"uid": 5, "name": "n_fern", "acts": [], "code": "BBBBBBBBB"}
	ben.together.put_down()
	await ben._turn_page(func() -> void:
		ben.together.away.pal = pal
		ben.together.away.pals_told = read.crabs.duplicate(true)
		ben.together.away.open(read.state))
	ben.together._turning = false
	ben.set_mode(ben.Mode.VISITING)
	await until(func() -> bool: return locals().kin.ones.size() == 1 and away("ben").home.crablets() != null, "they are in the kept copy, too: %s" % [read.state.kin])
	await wait(2.0)
	check(away("ben").pals.pals.any(func(p: SmallCrabs.Pal) -> bool: return p.dressed), "and the crab has its bow on")
	await picture("ben", "kept_copy")
	locals().talk("little_one", locals().kin.ones[0].node)
	check(ben.close.is_on(), "and can be spoken to")
	await close_talk()
	check(ben.hud._goal_want == "" and not ben.build._button.visible, "nothing on the screen is about his own home")
	ben.together.away.go_down()
	await until(func() -> bool: return ben.shore != null and ben.mode == ben.Mode.VISITING, "Ben goes down to her beach")
	await wait(2.0)
	check(ben.whereabouts._all().all(func(s: NeighbourSpots) -> bool: return not s.is_visible_in_tree()), "nobody out of his own story is there")
	ben.together.away.go_up()
	await until(func() -> bool: return ben.shore == null and ben.mode == ben.Mode.VISITING, "and back up")


## Whatever another phone says, only what makes sense is shown.
func nonsense() -> void:
	for with: Dictionary in [{}, {"kin": 3, "tea": "x", "wild": {}}, {"kin": [[1, 2], [1, "a", null, []], ["x", 1e300, 2, 3], null], "tea": [1e300, null], "wild": [["quokka", 9e9, "ground", ""], ["RUDE", 0, "ground", ""], [1, 2, 3, 4], ["quokka", 0, {}, []]]}]:
		locals().hear(with)
		await wait(1.0)
	check(locals()._told.wild.is_empty(), "nobody comes who couldn't: %s" % [locals()._told.wild])
	var sim: Sim = phones.ben.sim
	var bad := Friends.tidy_kin({"mine": [{"uid": 1, "id": "quokka", "met": true, "lives": "home", "name": "RUDE", "who": "RUDE", "age": [], "kind": 4, "nature": "RUDE"}, 7, {"uid": -1, "id": "quokka"}, {"uid": 2, "id": "RUDE"}]})
	check(bad.mine.size() == 1 and not JSON.stringify(bad).contains("RUDE"), "an animal is put together afresh")
	check(Friends.tidy_folk({"aboard": [{"id": "RUDE"}, 3, {"id": "r_p"}, {"id": "r_dot", "who": "RUDE"}], "caller": {"who": "RUDE"}, "visit": {}}).aboard == [{"id": "r_dot", "who": "postie", "walks": 0, "visit": 0}], "and so is somebody on the crab")
	var worn := Friends._tidy_clothes([{"id": "straw_hat", "at": "friend", "who": "named:RUDE"}, {"id": "straw_hat", "at": "friend", "who": 4}, {"id": "straw_hat", "at": "basket"}, {"id": "straw_hat", "at": "friend", "who": "crab:1", "dye": "RUDE", "material": "RUDE"}])
	check(worn.size() == 1 and not JSON.stringify(worn).contains("RUDE"), "and what they wear")
	check(Friends.tidy_crab({"kind": "moss", "worn": {"head": {"id": "RUDE"}, "body": {"id": "raincoat"}, "neck": 3}}, sim).get("worn", {}).is_empty(), "and a crab's clothes")
