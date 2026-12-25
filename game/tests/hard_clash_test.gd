extends "res://tests/together_test.gd"
## Four games at one home, and several people reaching for the same thing at the same moment: the last seat, one hand,
## one pot, one tile, the last present in the satchel. Nothing may be lost or doubled, and all four screens must agree.
##   godot --headless --path game -s res://tests/hard_clash_test.gd
## ONLY=arrive,seats does just those parts. `arrive` has to be one of them.

const GUESTS := ["ben", "cat", "dee"]


func _initialize() -> void:
	await set_up(["ann", "ben", "cat", "dee"])
	await play([arrive, last_one, no_room, watering, seats, moved_seat, feast, one_hand, circle, shared_pot, late_pot, last_step, on_a_tile, petting, pages])
	finish("Hard clash test")


func together(who: String) -> Together:
	return phones[who].main.together


# --- Getting there ------------------------------------------------------------------------------------------------


## Everybody is at Ann's, which has been cleared so that there is room.
func arrive() -> void:
	var ann: Sim = phones.ann.sim
	for item: Dictionary in ann.state.home.items.duplicate():
		ann.put_away(item)
	phones.ann.main.home.refresh()
	await gather(GUESTS)
	await stand_apart()


## Each at their own corner, with nobody holding on to anybody.
func stand_apart() -> void:
	var near := {"ann": Vector2i(2, 2), "ben": Vector2i(5, 2), "cat": Vector2i(2, 5), "dee": Vector2i(5, 5)}
	for who: String in near:
		send(who, near[who])
	await settle()


func send(who: String, tile: Vector2i) -> void:
	var main: Node = phones[who].main
	main.walker.go([main.free_tile_near(tile)] as Array[Vector2i], false)


## Nobody is walking or hopping, and word of it has gone round.
func settle() -> void:
	await until(func() -> bool: return phones.values().all(func(p: Phone) -> bool: return not p.main.walker.is_walking() and p.main.walker._hop.is_empty()), "everybody stands still")
	await wait(0.8)


## How many of something there are on all four phones, on their way and in parcels.
func all_of(kind: String, id: String) -> int:
	var n := 0
	for p: Phone in phones.values():
		n += Friends.held(p.sim, {"kind": kind, "id": id})
		for item: Dictionary in p.sim.state.home.items:
			n += int(item.get("gift", {}).get("id", "") == id)
	return n


func parcels() -> Array:
	return phones.ann.sim.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == Friends.PARCEL)


func clear_parcels() -> void:
	for item: Dictionary in parcels():
		Friends.open_parcel(phones.ann.sim, item)
	phones.ann.main.home.refresh()


# --- Presents -----------------------------------------------------------------------------------------------------


## The only one there is, given twice, or given and eaten, before the first answer is back.
func last_one() -> void:
	for p: Phone in phones.values():
		p.sim.state.bag.gifts.erase("ginger")
		p.sim.state.kitchen.dishes.erase("pot_luck")
	var ann: Sim = phones.ann.sim
	var before := all_of("gift", "ginger")
	ann.state.bag.gifts["ginger"] = 1
	for to: String in ["ben", "cat"]:
		together("ann").hand_to({"how": "gift", "id": "ginger"}, [at_person("ann", to)])
	await wait(1.5)
	check(all_of("gift", "ginger") == before + 1, "one ginger held out to two people is still one, not %d" % (all_of("gift", "ginger") - before))
	ann.state.kitchen.dishes["pot_luck"] = 1
	var bowls := all_of("dish", "pot_luck")
	together("ann").hand_to({"how": "dish", "id": "pot_luck"}, [at_person("ann", "ben")])
	phones.ann.main.give_dish("pot_luck")  # And the crab has it at once.
	await wait(1.5)
	check(all_of("dish", "pot_luck") == bowls, "a bowl given away is not there for the crab as well")
	for who: String in GUESTS:  # They take what they have been given, one after another.
		while together(who).giving.page.is_up():
			together(who).giving.page._take()
			await wait(0.3)
	check(all_of("gift", "ginger") == before + 1 and all_of("dish", "pot_luck") == bowls, "and taking it out of the parcel changes nothing")
	phones.ben.sim.state.kitchen.dishes["pot_luck"] = 1
	bowls = all_of("dish", "pot_luck")
	together("ben").leave_gift({"kind": "dish", "id": "pot_luck"}, 0)
	phones.ben.main.cooking.eat("pot_luck")
	var ate := int(phones.ben.main.cooking._bites > 0.0)
	await wait(1.5)
	check(all_of("dish", "pot_luck") + ate == bowls, "nor for Ben to eat after he has left it")
	# The game is closed for good while one is on its way.
	phones.ben.sim.state.bag.gifts["ginger"] = 1
	wire.lag = 3.0
	together("ben").leave_gift({"kind": "gift", "id": "ginger"}, 0)
	await wait(0.2)
	var kept := SaveFile.decode(SaveFile.encode(phones.ben.sim.state))
	var again := Sim.new(phones.ben.main.content)
	again.resume(kept, phones.ben.main.clock.now())
	Friends.bring_all_back(again)
	check(int(again.state.bag.gifts.get("ginger", 0)) == 1, "one on its way is still the giver's if the game is closed")
	wire.lag = 0.1
	await until(func() -> bool: return together("ben")._giving.is_empty(), "the ginger arrives")
	check(int(phones.ben.sim.state.bag.gifts.get("ginger", 0)) == 0 and phones.ben.sim.state.friends.get("on_way", []).is_empty(), "and has left Ben's satchel")
	clear_parcels()


## Three people leave something at once where there is room for one more.
func no_room() -> void:
	var ann: Sim = phones.ann.sim
	while parcels().size() < Friends.MOST_PARCELS - 1:
		Friends.leave_parcel(ann, {"kind": "gift", "id": "taro"}, Vector2i(6, 6), "n_wren", 0.0)
	phones.ann.main.home.refresh()
	for who: String in GUESTS:
		phones[who].sim.state.bag.gifts["pigface"] = 1
	var before := all_of("gift", "pigface")
	for who: String in GUESTS:
		together(who).leave_gift({"kind": "gift", "id": "pigface"}, 0)
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return together(who)._giving.is_empty()), "all three are answered")
	check(parcels().size() == Friends.MOST_PARCELS and all_of("gift", "pigface") == before, "one is left and two are kept")
	var told := GUESTS.filter(func(who: String) -> bool: return phones[who].main.hud.toast_text().contains("no room"))
	check(told.size() == 2, "and the two are told: %s" % [told])
	clear_parcels()
	# On an empty home they stand at different places, and nobody stands in one.
	for who: String in GUESTS:
		send(who, Vector2i(4, 3))
	await settle()
	for who: String in GUESTS:
		phones[who].sim.state.bag.gifts["pigface"] = 1
		together(who).leave_gift({"kind": "gift", "id": "pigface"}, 0)
	await until(func() -> bool: return parcels().size() == 3 and GUESTS.all(func(who: String) -> bool: return together(who)._giving.is_empty()), "three parcels stand there")
	var tiles := {}
	for item: Dictionary in parcels():
		tiles[Sim.tile_of(item)] = true
	check(tiles.size() == 3, "each on its own tile")
	# Ann opens them while the next is being left.
	var had := all_of("gift", "pigface")
	phones.ben.sim.state.bag.gifts["pigface"] = 1
	together("ben").leave_gift({"kind": "gift", "id": "pigface"}, 0)
	for item: Dictionary in parcels():
		together("ann").unwrap(item)
		together("ann").unwrap(item)
		together("ann").giving.page._take()
		together("ann").giving.take_out(item, [0])
	await until(func() -> bool: return parcels().size() == 1 and together("ben")._giving.is_empty(), "the next one arrives")
	check(all_of("gift", "pigface") == had + 1, "and every parcel was opened once")
	clear_parcels()
	await wait(1.0)


# --- One plant, one crab ------------------------------------------------------------------------------------------


func watering() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	var main: Node = phones.ann.main
	var plant: Dictionary = ann.state.home.plants[0]
	plant.merge({"stage": 1, "cared_this_stage": false, "gift_ready_utc": null, "stage_ready_utc": main.clock.now() + 36000.0}, true)
	main.home.refresh()
	var uid := int(plant.uid)
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return away(who).sim.can_care(away(who).sim.by_uid(uid))), "it wants water on every phone")
	for who: String in GUESTS:
		away(who)._water(away(who).sim.by_uid(uid))
	main._tend(plant)
	await until(func() -> bool: return not ann.can_care(plant), "somebody waters it")
	var ready: float = plant.stage_ready_utc
	await wait(3.0)
	check(int(plant.stage) == 1 and plant.stage_ready_utc == ready, "and four waterings count once")
	# Ann picks it up as Ben is on his way with the water, and puts it down somewhere else.
	plant.cared_this_stage = false
	main.home.refresh()
	await until(func() -> bool: return away("ben").sim.can_care(away("ben").sim.by_uid(uid)), "it wants water again")
	send("ben", Vector2i(0, 0))
	await settle()
	away("ben")._water(away("ben").sim.by_uid(uid))
	main.hands.finger = Vector2(195, 500)
	main.hands.lift({"id": plant.id, "how": "move", "thing": plant, "plant": true, "turn": 0, "uid": uid}, main.home.things[uid])
	await until(func() -> bool: return not ann.can_care(plant), "Ben waters it while Ann holds it")
	await wait(0.5)
	check(main.hands.busy() and is_instance_valid(main.hands.carrying.node), "and she still has hold of it")
	main.hands.cancel()
	plant.cared_this_stage = false
	main.home.refresh()
	await until(func() -> bool: return away("ben").sim.can_care(away("ben").sim.by_uid(uid)), "and again")
	send("ben", Vector2i(0, 0))
	await settle()
	away("ben")._water(away("ben").sim.by_uid(uid))
	var beds: Array = main.hands._places_for({"id": plant.id, "plant": true, "turn": 0, "uid": uid}).filter(func(t: Vector2i) -> bool: return (t - Sim.tile_of(plant)).length() > 2.5)
	check(not beds.is_empty(), "there is another bed for it")
	if beds.is_empty():
		return
	var to: Vector2i = beds[-1]
	ann.move_thing(plant, to, 0)
	main.home.refresh()
	await until(func() -> bool: return not ann.can_care(plant), "it is watered all the same")
	var gap: Vector2i = phones.ben.main.walker.tile - to
	check(maxi(absi(gap.x), absi(gap.y)) == 1, "by somebody standing next to it, not %s away" % gap)


func petting() -> void:
	var group: SmallCrabs = phones.ann.main.crabs.at_home
	var mine := group.find_pal(1)
	check(mine != null, "Ann's crab is out")
	if mine == null:
		return
	for who: String in ["ben", "cat"]:
		away(who)._pet(away(who).pals.find_pal(1))
	phones.ann.main.crabs.pet(mine)
	await wait(0.5)
	check(mine.joy > 0.0 and int(phones.ann.sim.crabs.mine()[0].shared) >= 4, "a crab petted by three people is happy, and still Ann's")
	await until(func() -> bool: return away("dee").pals.find_pal(1).joy > 0.0, "Dee sees that it is happy")


# --- Seats --------------------------------------------------------------------------------------------------------


func is_sitting(who: String) -> bool:
	return phones[who].main.person.action in Company.SITS


## No two people in one place, on any of the screens.
func nobody_on_a_knee(what: String) -> void:
	for on: String in phones:
		var where := {}
		for who: String in phones:
			var body: PersonModel = phones[on].main.person if who == on else company(on).people[who].person
			for other: String in where:
				check((where[other] as Vector3).distance_to(body.position) > 0.5, "%s: on %s's screen %s is where %s is" % [what, on, who, other])
			where[who] = body.position


## Each screen shows everybody where they are and doing what they do on their own phone.
func same_on_all(what: String) -> void:
	for on: String in phones:
		for who: String in phones:
			if on == who:
				continue
			var body: PersonModel = company(on).people[who].person
			var own: PersonModel = phones[who].main.person
			check(body.position.distance_to(own.position) < 0.25 and body.action == own.action, "%s: %s's screen has %s at %s doing \"%s\", who is at %s doing \"%s\"" % [what, on, who, body.position, body.action, own.position, own.action])


func seats() -> void:
	await stand_apart()
	var arbour := put("arbour")
	if arbour.is_empty():
		return
	var uid := int(arbour.uid)
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return away(who).home.things.has(uid)), "everybody sees the arbour")
	await stand_apart()
	for who: String in GUESTS:
		phones[who].main.uses.sit(away(who).sim.by_uid(uid))
	await wait(6.0)
	await settle()
	check(GUESTS.filter(is_sitting).size() == 1, "three reach for one seat and one has it: %s" % [GUESTS.filter(is_sitting)])
	nobody_on_a_knee("one seat")
	same_on_all("one seat")
	phones.ann.sim.put_away(arbour)
	phones.ann.main.home.refresh()
	await wait(1.5)
	await settle()
	var on_air := GUESTS.filter(func(who: String) -> bool:  # Whoever was squeezed off it may be sitting on the grass.
		var main: Node = phones[who].main
		return is_sitting(who) and main.person.position.y > main.here_home().tile_middle(main.walker.tile).y + Settle.ON_GRASS.y + 0.02)
	check(on_air.is_empty(), "nobody sits on what Ann has put away: %s" % [on_air])
	nobody_on_a_knee("no seat")
	same_on_all("no seat")


func moved_seat() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	var bench := put("bench")
	if bench.is_empty():
		return
	var uid := int(bench.uid)
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return away(who).home.things.has(uid)), "everybody sees the bench")
	# Ann sits in the middle, as somebody alone does, and Ben and Cat come and sit with her.
	phones.ann.main.uses.sit(bench)
	await until(func() -> bool: return is_sitting("ann"), "Ann sits down")
	await wait(0.5)
	phones.ben.main.uses.sit(away("ben").sim.by_uid(uid))
	phones.cat.main.uses.sit(away("cat").sim.by_uid(uid))
	await wait(5.0)
	await settle()
	check(is_sitting("ann") and int(is_sitting("ben")) + int(is_sitting("cat")) == 1, "she keeps her seat and there is room for one more")
	nobody_on_a_knee("bench")
	same_on_all("bench")
	# Then she carries it off, with somebody still on it.
	var to: Variant = null
	for x in range(6, -1, -1):
		for y in range(6, -1, -1):
			if to == null and ann.can_place("bench", Vector2i(x, y), 0, uid) and (Vector2i(x, y) - Sim.tile_of(bench)).length() > 2.5:
				to = Vector2i(x, y)
	check(to != null, "there is somewhere else for the bench")
	if to == null:
		return
	send("dee", Vector2i(0, 0))
	send("ann", Vector2i(3, 3))
	await settle()
	phones.dee.main.uses.sit(away("dee").sim.by_uid(uid))  # And Dee is on his way to it.
	ann.move_thing(bench, to, 0)
	phones.ann.main.home.refresh()
	await wait(4.0)
	await settle()
	for who: String in ["ben", "cat"]:
		check(not is_sitting(who), who + " isn't left sitting in the air")
	var dee: Node = phones.dee.main
	check(is_sitting("dee") and dee.person.position.distance_to(away("dee").home.things[uid].position) < 1.0, "Dee follows it to where it is now")
	var beside: Vector2i = dee.walker.tile - to
	check(beside.length() < 3.0, "on her feet, not through the air from %s" % beside)
	same_on_all("moved bench")
	ann.put_away(bench)
	phones.ann.main.home.refresh()


## A table for six, and four people with a bowl each.
func feast() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	var tile: Variant = Friends.room_for(ann, "feast_table", Vector2i(3, 3))
	check(tile != null, "there is room for a feast")
	if tile == null:
		return
	var table := Friends.finish(ann, Friends.new_site("feast_table", tile), ["n_fern", "n_wren"], 1766400000.0)
	phones.ann.main.home.refresh()
	var uid := int(table.uid)
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return away(who).home.things.has(uid)), "everybody sees the table")
	for who: String in phones:
		phones[who].sim.state.kitchen.dishes = {"pot_luck": 1}
		phones[who].main.uses.sit(phones[who].main.here_sim().by_uid(uid))
	await wait(5.0)
	await settle()
	check(phones.keys().all(is_sitting), "all four sit down to it: %s" % [phones.keys().filter(is_sitting)])
	nobody_on_a_knee("feast")
	same_on_all("feast")
	for who: String in phones:
		phones[who].main.cooking.eat("pot_luck")
	await wait(1.2)
	for on: String in phones:
		for who: String in phones:
			check(on == who or company(on).people[who].person.eating > 0.0, "%s sees %s eat" % [on, who])
	await wait(3.0)
	for on: String in phones:
		check(Kitchen.bowls(phones[on].sim, "pot_luck") == 0 and Kitchen.is_fed(phones[on].sim, phones[on].main.clock.now()), on + " has eaten one bowl")
		check(company(on).people.values().all(func(g: Company.Guest) -> bool: return g.person.eating == 0.0), "and sees that everybody has finished")
	ann.put_away(table)
	phones.ann.main.home.refresh()
	await wait(1.5)
	check(not phones.keys().any(is_sitting), "with the table gone everybody stands up")


# --- Hands --------------------------------------------------------------------------------------------------------


## Who leads whom, as one phone has it.
func hands_on(who: String) -> Dictionary:
	var out := {}
	var hands: Dictionary = company(who).hands
	for led: String in hands:
		out[who if led == "me" else led] = who if hands[led] == "me" else hands[led]
	return out


func check_hands(what: String, many: int) -> void:
	var ann := hands_on("ann")
	for who: String in GUESTS:
		check(hands_on(who) == ann, "%s: %s has %s and Ann has %s" % [what, who, hands_on(who), ann])
	check(ann.size() == many, "%s: %d are led, not %d: %s" % [what, many, ann.size(), ann])


func huddle() -> void:
	var near := {"ann": Vector2i(3, 3), "ben": Vector2i(4, 3), "cat": Vector2i(3, 4), "dee": Vector2i(4, 4)}
	for who: String in near:
		send(who, near[who])
	await settle()
	await wait(1.0)
	await settle()


## `who` holds out a hand, and it has been seen.
func offer(who: String, to: String) -> void:
	together(who)._touch(to)
	await wait(2.5)
	if not together(to)._offers.has(who):  # From further off, the first touch only walks up to them.
		together(who)._touch(to)
	await until(func() -> bool: return together(to)._offers.has(who), "%s holds out a hand to %s" % [who, to])
	await settle()


func let_all_go() -> void:
	for who: String in phones:
		for i in 4:
			together(who)._let_go()
	await wait(0.8)
	check_hands("everybody let go", 0)
	for who: String in phones:
		together(who)._offers.clear()


## Two people offer and take at the same moment.
func one_hand() -> void:
	await huddle()
	together("ben")._touch("cat")
	together("cat")._touch("ben")
	await until(func() -> bool: return together("ben")._offers.has("cat") and together("cat")._offers.has("ben"), "both hold out a hand")
	await settle()
	together("ben")._touch("cat")
	together("cat")._touch("ben")
	await wait(3.0)
	await settle()
	check_hands("both took it", 1)
	var pair := hands_on("ann")
	var led: String = pair.keys()[0] if pair.size() else "ben"
	var leader := "cat" if led == "ben" else "ben"
	send(leader, Vector2i(6, 0))
	await wait(0.5)
	await settle()
	await wait(1.0)
	await settle()
	var gap: Vector2i = phones[led].main.walker.tile - phones[leader].main.walker.tile
	check(maxi(absi(gap.x), absi(gap.y)) in [1, 2], "and whoever is led comes along")
	together(leader)._touch(led)
	await wait(1.0)
	check_hands("one let go", 0)


## A leads B, who leads C, who leads D. Then a ring, which can't go anywhere.
func circle() -> void:
	await huddle()
	await offer("cat", "dee")
	together("dee")._touch("cat")
	await until(func() -> bool: return hands_on("ann").size() == 1, "Dee takes Cat's hand")
	await offer("ben", "cat")
	together("cat")._touch("ben")
	await wait(1.5)
	await settle()
	check_hands("a chain", 2)
	send("ben", Vector2i(0, 6))
	await wait(1.0)
	await settle()
	await wait(1.0)
	await settle()
	for pair: Array in [["ben", "cat"], ["cat", "dee"]]:
		var gap: Vector2i = phones[pair[0]].main.walker.tile - phones[pair[1]].main.walker.tile
		check(maxi(absi(gap.x), absi(gap.y)) in [1, 2], "%s comes along with %s: %s" % [pair[1], pair[0], gap])
	# Dee, at the end, holds out a hand to Ben, at the front, who takes it.
	send("dee", Vector2i(1, 5))
	await let_all_go()
	await huddle()
	for pair: Array in [["ben", "cat"], ["cat", "dee"], ["dee", "ben"]]:
		await offer(pair[0], pair[1])
	for pair: Array in [["ben", "cat"], ["cat", "dee"], ["dee", "ben"]]:
		together(pair[1])._touch(pair[0])
	await wait(4.0)
	await settle()
	check_hands("a ring", 2)
	var still := {}
	for who: String in GUESTS:
		still[who] = phones[who].main.walker.tile
	await wait(3.0)
	check(GUESTS.all(func(who: String) -> bool: return still[who] == phones[who].main.walker.tile), "nobody is walked round and round")
	# A leader who lets go of one hand lets go of that one.
	await let_all_go()
	for led: String in ["cat", "dee"]:
		await offer("ben", led)
		together(led)._touch("ben")
		await wait(1.0)
	await settle()
	check_hands("one on each side", 2)
	together("ben")._touch("dee")
	await wait(1.0)
	check(hands_on("ben") == {"cat": "ben"}, "Ben lets go of whom he touched: %s" % [hands_on("ben")])
	check_hands("one side", 1)
	await let_all_go()


# --- One pot ------------------------------------------------------------------------------------------------------


func lit_fire() -> Dictionary:
	var fire := put("fire_ring")
	fire.on = true
	phones.ann.main.home.refresh()
	return fire


func raw() -> int:
	return all_of("gift", "taro") + all_of("gift", "ginger")


## Three people, three things and room for them; then a fourth as the pot is on.
func shared_pot() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	for p: Phone in phones.values():
		p.sim.state.bag.gifts.erase("taro")
		p.sim.state.bag.gifts.erase("ginger")
		p.sim.state.kitchen.dishes = {}
	lit_fire()
	var cooking: Cooking = phones.ann.main.cooking
	for who: String in GUESTS:
		phones[who].sim.state.bag.gifts["taro"] = 1
	# Ann is choosing, with a finger on the last thing on her cloth, when all three put something in.
	ann.state.bag.gifts["ginger"] = 1
	var satchel: Satchel = phones.ann.main.satchel
	cooking._fire = int(lit_fire().uid)
	satchel.open("cooking")
	await until(func() -> bool: return phones.ann.main.hud.cloth.out > 0.95, "her cloth is out")
	satchel._pull = phones.ann.main.hud.cloth.things.size() - 1
	satchel._touching = true
	satchel._moved = false
	satchel._from = phones.ann.main.hud.cloth.position + Vector2(200, 40)
	for who: String in GUESTS:
		together(who).act({"kind": "food", "id": "taro"})
	await until(func() -> bool: return cooking.pot.size() == 3, "all three are in the pot")
	touch("ann", satchel._from, false)
	await wait(0.3)
	check(cooking.pot.size() == 3 and int(ann.state.bag.gifts.get("ginger", 0)) == 1, "what was under her finger has moved, so nothing happens: %s" % [cooking.pot])
	# Dee would like one more thing in it.
	phones.dee.sim.state.bag.gifts["taro"] = 1
	together("dee").act({"kind": "food", "id": "taro"})
	await until(func() -> bool: return together("dee")._giving.is_empty(), "Dee is answered")
	var told: String = phones.dee.main.hud.toast_text()
	check(int(phones.dee.sim.state.bag.gifts.get("taro", 0)) == 1, "it stays with her")
	check(not told.contains("only lit while"), "and she isn't told that Ann is out: " + told)
	if not cooking.busy():
		cooking.start()
	await until(func() -> bool: return phones.keys().all(func(who: String) -> bool: return Kitchen.bowls(phones[who].sim, "taro_chips") > 0 or not phones[who].sim.state.kitchen.dishes.is_empty()), "everybody has a bowl", 30.0)
	check(raw() == 2, "and only what went in is gone: %d" % raw())


## Something goes in just as the pot is served, the host gives away what is waiting in it, and the fire goes.
func late_pot() -> void:
	var ann: Sim = phones.ann.sim
	var main: Node = phones.ann.main
	var cooking: Cooking = main.cooking
	var fire := lit_fire()
	for p: Phone in phones.values():
		p.sim.state.bag.gifts.erase("taro")
		p.sim.state.bag.gifts.erase("ginger")
		p.sim.state.kitchen.dishes = {}
	phones.ben.sim.state.bag.gifts["taro"] = 2
	phones.cat.sim.state.bag.gifts["ginger"] = 1
	together("ben").act({"kind": "food", "id": "taro"})
	together("cat").act({"kind": "food", "id": "ginger"})
	await until(func() -> bool: return cooking.pot.size() == 2, "two things wait in the pot")
	main.give("ginger")  # Ann, who has forgotten where it came from, feeds the crab.
	main.satchel.open()
	together("ann")._pot_wait = 0.1
	await wait(1.0)
	check(main.hud.cloth.open, "her satchel isn't shut in her face when the pot goes on")
	main.hud.cloth.open = false
	await until(func() -> bool: return cooking.busy(), "the pot goes on with what is there")
	cooking._left = 0.3
	together("ben").act({"kind": "food", "id": "taro"})
	await until(func() -> bool: return phones.keys().all(func(who: String) -> bool: return not phones[who].sim.state.kitchen.dishes.is_empty()), "everybody has a bowl")
	await until(func() -> bool: return together("ben")._giving.is_empty(), "Ben is answered")
	check(raw() == 1, "his second taro is in one place: %d" % raw())
	# Ben is on his way to the fire as Ann puts it out.
	main.hud.cloth.open = false
	cooking.pot.clear()
	phones.ben.sim.state.bag.gifts["taro"] = 1
	send("ben", Vector2i(0, 0))
	await settle()
	together("ben").open_pot(away("ben").sim.by_uid(int(fire.uid)))
	fire.on = false
	main.home.refresh()
	await wait(3.0)
	await settle()
	check(not phones.ben.main.hud.cloth.open, "a fire that has gone out takes nothing")
	ann.put_away(fire)
	main.home.refresh()
	await wait(1.0)


# --- Building -----------------------------------------------------------------------------------------------------


func last_step() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	var t := together("ann")
	t.start_building("sandcastle")
	check(not t.site.is_empty(), "there is room to build")
	if t.site.is_empty():
		return
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return not together(who).site.is_empty()), "everybody sees the site")
	# Somebody leaves a parcel in the middle of it, and Ann thinks of putting a pot there.
	var middle := Vector2i(int(t.site.tile[0]), int(t.site.tile[1]))
	phones.ben.sim.state.bag.gifts["ginger"] = 1
	var beside: Vector2i = phones.ben.main.free_tile_near(middle)
	send("ben", beside)
	await settle()
	together("ben").leave_gift({"kind": "gift", "id": "ginger"}, 0)
	await until(func() -> bool: return parcels().size() == 1, "Ben's parcel is there")
	check(not t.is_building_on(Sim.tile_of(parcels()[0])), "and not on the building site")
	var fits: Array = phones.ann.main.hands._places_for({"id": "pot", "turn": 0, "plant": false, "uid": -1})
	check(not fits.any(t.is_building_on), "nothing can be set down in the middle of it")
	# Ann has done all but the last of it, and three friends put that in at once.
	for i in 10:
		t._help("me")
	check(int(t.site.done) == int(t.site.need) - 1, "one step is left")
	await wait(0.5)
	for who: String in GUESTS:
		together(who)._lend_a_hand()
	var wrong := [false]
	await until(func() -> bool:
		wrong[0] = wrong[0] or GUESTS.any(func(who: String) -> bool: return phones[who].main.hud.toast_text().contains("somebody else"))
		return t.site.is_empty(), "it is finished", 30.0)
	check(not wrong[0], "nobody who finishes it is told that it takes somebody else")
	await wait(1.5)
	var castles: Array = ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "sandcastle")
	check(castles.size() == 1 and ann.stored_count("sandcastle") == 0, "one castle stands there")
	var copies := 0
	for who: String in phones:
		check(phones[who].sim.stored_count("small_sandcastle") <= 1, who + " has at most one little one")
		copies += phones[who].sim.stored_count("small_sandcastle")
		check(together(who).site.is_empty() and phones[who].main.person.action == "", who + " has stopped building: " + phones[who].main.person.action)
	check(copies >= 2, "whoever helped has one")
	ann.put_away(castles[0])
	clear_parcels()


## Ann sets a thing down where Ben stands, and where Cat is just walking to.
func on_a_tile() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	var main: Node = phones.ann.main
	var ben: Vector2i = phones.ben.main.walker.tile
	send("cat", Vector2i(3, 6))
	var cat := company("cat").tile_of("me")
	for tile: Vector2i in [ben, cat]:
		ann.state.bag.stored_items.append({"id": "table", "from_place": "long_sand", "skin": null})
		check(not ann.place_stored("table", tile, 0, main.clock.now()).is_empty(), "a table lands on %s" % tile)
	main.home.refresh()
	await wait(4.0)
	await settle()
	for who: String in ["ben", "cat"]:
		check(phones[who].main.open_at_home(phones[who].main.walker.tile), "%s has stepped out from under it" % who)
	same_on_all("a table on a tile")
	# A parcel arrives where Ann is about to let go of a pot.
	main.hands.finger = Vector2(195, 480)
	ann.state.bag.stored_items.append({"id": "pot", "from_place": "long_sand", "skin": null})
	main.hands.take_out("stored", "pot")
	await wait(0.5)
	var tile: Vector2i = main.hands.carrying.tile
	Friends.receive(phones.dee.sim, {"kind": "gift", "id": "ginger"})
	send("dee", tile)
	await settle()
	together("dee").leave_gift({"kind": "gift", "id": "ginger"}, 0)
	await until(func() -> bool: return parcels().size() == 1, "Dee leaves a parcel")
	await wait(0.2)
	check(Sim.tile_of(parcels()[0]) not in main.hands.carrying.fits, "the pot in her hand knows where the parcel stands")
	main.hands.let_go()
	await wait(0.5)
	check(ann.state.home.items.filter(func(i: Dictionary) -> bool: return i.id == "pot").size() == 1, "and finds a place beside it")
	# Word of a cleared tile is slow to reach Dee. She still sees Ben where he goes.
	var table := ann.item_at(cat)
	var late: Sim = away("dee").sim
	var copy := late.by_uid(int(table.uid)).duplicate(true)
	ann.put_away(table)
	main.home.refresh()
	await wait(1.0)
	late.state.home.items.append(copy)
	away("dee").home.refresh()
	phones.ben.main.walker.go([cat] as Array[Vector2i], false)
	await wait(3.0)
	Mirror.apply(late.state, {"gone": [int(copy.uid)]})
	away("dee").home.refresh()
	await wait(2.0)
	await settle()
	check(company("dee").people.ben.walker.tile == cat, "Dee sees Ben come to where the table was")


# --- Pages --------------------------------------------------------------------------------------------------------


## Things go on happening while somebody reads a page or looks in their satchel.
func pages() -> void:
	await stand_apart()
	var ann: Sim = phones.ann.sim
	var main: Node = phones.ann.main
	clear_parcels()
	# Ann is asked whether she means goodnight, and a parcel comes.
	phones.ben.sim.state.bag.gifts["ginger"] = 1
	together("ann")._ask_goodnight()
	together("ben").leave_gift({"kind": "gift", "id": "ginger"}, 0)
	await until(func() -> bool: return parcels().size() == 1 and together("ben")._giving.is_empty(), "a parcel comes while she reads")
	check(main.hud.is_open() and main.mode == main.Mode.HOME, "and her page stays open")
	main.hud.close()
	# Ben looks for something for the pot, and the fire is carried off with the pot on it.
	var fire := lit_fire()
	for p: Phone in phones.values():
		p.sim.state.bag.gifts.erase("taro")
		p.sim.state.kitchen.dishes = {}
	phones.cat.sim.state.bag.gifts["taro"] = 1
	phones.ben.sim.state.bag.gifts["taro"] = 1
	together("cat").act({"kind": "food", "id": "taro"})
	await until(func() -> bool: return main.cooking.pot.size() == 1, "Cat's taro is in")
	await until(func() -> bool: return away("ben").home.things.has(int(fire.uid)), "Ben sees the fire")
	together("ben").open_pot(away("ben").sim.by_uid(int(fire.uid)))
	await until(func() -> bool: return phones.ben.main.hud.cloth.open, "Ben is choosing")
	main.cooking.start(false)
	ann.put_away(fire)
	main.home.refresh()
	together("ben").act({"kind": "food", "id": "taro"})
	await until(func() -> bool: return together("ben")._giving.is_empty(), "Ben is answered")
	check(int(phones.ben.sim.state.bag.gifts.get("taro", 0)) == 1, "with no fire his taro stays with him")
	await until(func() -> bool: return phones.values().all(func(p: Phone) -> bool: return not p.sim.state.kitchen.dishes.is_empty()), "what was on is served all the same", 30.0)
	# Ann says goodnight with a present still on its way, a page open at Ben's and Dee looking in her satchel.
	for who: String in GUESTS:
		phones[who].sim.state.bag.gifts["ginger"] = 1
	var before := all_of("gift", "ginger")
	wire.lag = 1.0
	together("ben").open_words()
	together("cat").leave_gift({"kind": "gift", "id": "ginger"}, 0)
	phones.dee.main.satchel.open()
	await wait(0.2)
	together("ann").goodnight()
	await until(func() -> bool: return GUESTS.all(func(who: String) -> bool: return phones[who].main.mode == phones[who].main.Mode.HOME), "everybody is back at home", 40.0)
	wire.lag = 0.1
	check(all_of("gift", "ginger") == before, "nothing was lost or doubled on the way: %d, not %d" % [all_of("gift", "ginger"), before])
	for who: String in GUESTS:
		check(not phones[who].main.hud.is_open() and not phones[who].main.hud.cloth.open, "no page of the visit is left open for " + who)
		check(phones[who].sim.state.friends.get("on_way", []).is_empty(), "and nothing is still on its way for " + who)
