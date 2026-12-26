extends "res://tests/together_test.gd"
## Exchanging things in person, by touching the screens: Ben asks Ann, both look through each other's satchels, ask, put
## things down and change their minds, and things change hands once both are happy. Then Ben and Cat, who are both guests,
## and the line going at the worst moment.
##   godot --headless --path game -s res://tests/swap_play_test.gd
## Takes the same extras as together_test.gd.


var house := 0  ## The uid of Ann's cottage.


func _initialize() -> void:
	await set_up(["ann", "ben", "cat"])
	await play([come, asking, not_now, putting_down, a_change_of_mind, small_phone, changes_hands, two_guests, indoors, answer_lost, phone_put_away, same_moment, never_arrived])
	finish("Swap play test")


func come() -> void:
	var ann: Sim = phones.ann.sim
	for item: Dictionary in ann.state.home.items.duplicate():
		if not Groundwork.is_drawn(item):
			ann.put_away(item)
	ann.state.home.plants = []
	ann.state.bag.stored_items.append({"id": "cottage", "from_place": "long_sand", "skin": null})
	house = int(ann.place_stored("cottage", Vector2i(1, 1), 0, phones.ann.main.clock.now()).get("uid", -1))
	check(house > 0 and Rooms.number_of(ann, ann.by_uid(house)) > 0, "Ann has a cottage")
	phones.ann.main.home.refresh()
	await gather(["ben", "cat"])
	for p: Phone in phones.values():
		Kitchen.ensure(p.sim)
		MakeSpace.ensure(p.sim)
	fill_bag("ann", {"mango": 5}, {"mango": 2}, {"driftwood": 57, "stone": 12, "glass": 6}, ["rug", "lantern", "deep_bell"])
	fill_bag("ben", {"fig": 3, "ginger": 4}, {"fig": 1, "taro": 3, "banksia": 2, "pigface": 1}, {"driftwood": 31, "fibre": 9, "clay": 14}, ["bench", "lantern", "clay_vase"])
	fill_bag("cat", {}, {"taro": 1}, {"shell": 2}, ["bench"])


func fill_bag(who: String, gifts: Dictionary, seeds: Dictionary, materials: Dictionary, things: Array) -> void:
	var bag: Dictionary = phones[who].sim.state.bag
	bag.gifts = gifts
	bag.seeds = seeds
	bag.materials = materials
	bag.keepsakes = ["k_glass_float"]
	bag.potted = []
	bag.stored_items = things.map(func(id: String) -> Dictionary: return {"id": id, "from_place": "long_sand", "skin": null}.merged({"look": Pottery.tidy({"rings": Pottery.form("pot"), "glaze": "white"})} if id == "clay_vase" else {}))


func part(who: String) -> Swapping:
	return phones[who].main.together.swapping


func page(who: String) -> SwapPage:
	return part(who).page


func both(a: String, b: String) -> bool:
	return [a, b].all(func(who: String) -> bool: return part(who).swap != null and part(who).swap.has_their_bag() and is_instance_valid(page(who)))


## Every single thing there is of one kind in all the satchels. A swap makes none and loses none.
func all_of(kind: String, id: String) -> int:
	var n := 0
	for p: Phone in phones.values():
		n += Presents.held(p.sim, {"kind": kind, "id": id})
	return n


func everything() -> Dictionary:
	var out := {}
	for each: Array in [["gift", "mango"], ["gift", "fig"], ["gift", "ginger"], ["seed", "taro"], ["material", "driftwood"], ["material", "glass"], ["material", "clay"], ["stored", "bench"], ["stored", "lantern"], ["stored", "rug"], ["stored", "clay_vase"], ["keepsake", "k_glass_float"]]:
		out[each[1]] = all_of(each[0], each[1])
	return out


func start(who: String, other: String) -> void:
	await open_satchel(who)
	var cloth: Cloth = phones[who].main.hud.cloth
	var i := cloth.pages.find_custom(func(p: Dictionary) -> bool: return p.id == "swap")
	check(i >= 0, "%s can swap" % who)
	await picture(who, "satchel")
	await tap_at(who, cloth.middle_of_page(i))
	await wait(0.5)
	if phones[who].main.together.others().size() > 1:
		await press(who, phones[who].main.together.called(other))


func accept(who: String, other: String) -> void:
	var says := Friends.say_in("swap", "answer", {"name": phones[who].main.together.called(other)})
	await calm(who)
	await until(func() -> bool: return phones[who].main.together.answers.words() == says, "%s is asked" % who)
	await picture(who, "invited")
	phones[who].main.together.answers._pill.do.call()


func index_of(who: String, side: int, id: String, kind := "") -> int:
	var swap := part(who).swap
	return (swap.mine if side == 0 else swap.theirs).find_custom(func(l: Dictionary) -> bool: return l.get("id", "") == id and (kind == "" or l.kind == kind))


func open_bag(who: String, side: int) -> void:
	if page(who)._mine_open != (side == 0):
		await tap_at(who, page(who)._sides[side].get_global_rect().position + Vector2(30, 26))
		await wait(0.2)
	check(page(who)._mine_open == (side == 0), "%s looks through the other satchel" % who)


func touch_card(who: String, side: int, id: String, kind := "") -> void:
	await open_bag(who, side)
	var i := index_of(who, side, id, kind)
	check(i >= 0, "%s sees %s" % [who, id])
	if i < 0:
		return
	var card: Control = page(who)._cards[side][i]
	page(who)._bag.slide.ensure_control_visible(card)
	await process_frame
	await process_frame
	await tap_at(who, card.get_global_rect().get_center())
	await wait(0.4)


func asking() -> void:
	await start("ben", "ann")
	check(part("ben").is_on() and part("ben").swap == null, "Ben waits, and sees nobody's things yet")
	await picture("ben", "asked")
	await fits("ben", "asking")
	check(not part("ann").is_on(), "nothing opens for Ann by itself")
	await accept("ann", "ben")
	await until(func() -> bool: return both("ann", "ben"), "both have the page and see each other's things")
	check(index_of("ben", 1, "deep_bell") < 0, "what can't be given isn't shown")
	check(index_of("ben", 1, "mango") >= 0 and index_of("ann", 1, "clay_vase") >= 0, "and what can be is")
	for text: String in wire.log:
		if "\"swap\"" in text:
			check(not "Private" in text and not "Secret" in text, "no names go with it")
	await picture("ben", "both")
	await fits("ben", "swapping")


func not_now() -> void:
	await start("cat", "ann")
	await until(func() -> bool: return not part("cat").is_on(), "Ann is busy, and Cat hears so")
	check(phones.cat.main.hud.toast_text() == Friends.say_in("swap", "not_now", {"name": "Fern"}), phones.cat.main.hud.toast_text())
	check(both("ann", "ben"), "which disturbs nobody")


func putting_down() -> void:
	check(page("ben")._main.disabled, "there is nothing to be happy with yet")
	await touch_card("ben", 1, "mango", "seed")
	await until(func() -> bool: return part("ann").swap.asked.size() == 1, "Ann hears that he'd like her mango seed")
	await wait(0.3)
	check("mango tree seed" in page("ann")._says.text.to_lower(), "in words: " + page("ann")._says.text)
	await picture("ben", "asks")
	await picture("ann", "asked_for")
	var wish: Control = page("ann")._wells[0].get_child(0)
	await tap_at("ann", wish.get_global_rect().get_center())
	await until(func() -> bool: return part("ben").swap.get_back.size() == 1, "one touch puts it down")
	await touch_card("ben", 0, "clay_vase")
	await tap_at("ben", page("ben")._rows[0].middle_of("material"))
	await wait(0.3)
	check(not page("ben")._cards[0][index_of("ben", 0, "clay_vase")].visible and part("ben").swap.give.size() == 1, "one kind at a time, and what is given stays given")
	await picture("ben", "one_kind")
	await touch_card("ben", 0, "driftwood")
	for i in 3:
		await press("ben", "+")
	check(part("ben").swap.give[index_of("ben", 0, "driftwood")] == 4, "four pieces of wood")
	await picture("ben", "amount")
	await fits("ben", "how much")
	page("ben")._rows[0].choose(Shelves.ALL)
	page("ben")._rows[0].chosen.emit()
	await pulled_up()
	# Carried there by a finger.
	await open_bag("ben", 0)
	var card: Control = page("ben")._cards[0][index_of("ben", 0, "fig", "seed")]
	page("ben")._bag.slide.ensure_control_visible(card)
	await process_frame
	await process_frame
	var from := card.get_global_rect().get_center()
	touch("ben", from, true)
	await wait(0.6)
	slide("ben", from, from + Vector2(-20, -120))
	await process_frame
	var to: Vector2 = page("ben")._wells[0].get_global_rect().get_center()
	slide("ben", from + Vector2(-20, -120), to)
	await picture("ben", "carrying")
	touch("ben", to, false)
	await wait(0.4)
	check(part("ben").swap.give.has(index_of("ben", 0, "fig", "seed")), "what is carried up there lies there")
	check(part("ben").swap.give.size() == 3, "once, and nothing else with it")
	await until(func() -> bool: return part("ann").swap.get_back.size() == 3, "Ann sees all three")
	await picture("ann", "three")


## The tray comes up under a finger that pulls at what lies on it, rests on whole rows, and leaves both people in view.
func pulled_up() -> void:
	var p := page("ben")
	var bag := p._bag
	var given: int = part("ben").swap.give.size()
	await wait(0.6)
	var low := bag.slide.size.y
	var row := bag._row
	var first := clampi(roundi(low / row), 1, SwapPage.MOST_LOW)
	check(bag.can_pull() and is_equal_approx(low, row * first), "a row or two at first, and more to pull up: %s of %s" % [low, row])
	var from := p.get_viewport_rect().size * Vector2(0.4, 1.0) - Vector2(0.0, 200.0)
	touch("ben", from, true)
	await process_frame
	for i in 10:
		slide("ben", from - Vector2(0, i * 10.0), from - Vector2(0, (i + 1) * 10.0))
		await process_frame
	touch("ben", from - Vector2(0, 100.0), false)
	await wait(0.8)
	check(is_equal_approx(bag.slide.size.y, row * (first + 1)), "it rests on whole rows: %s of %s" % [bag.slide.size.y, row])
	check(part("ben").swap.give.size() == given, "and nothing under the finger was touched")
	await picture("ben", "pulled")
	for each: Control in [p._sides[0], p._sides[1], p._says if p._says.visible else p._amount, p._main]:
		check(Rect2(Vector2.ZERO, p.size).encloses(each.get_global_rect()) and not each.get_global_rect().intersects(bag.get_global_rect()), "%s stays in view" % each)
	for i in 1 if bag.is_full() else 2:
		await tap_at("ben", bag.puller_box().get_center())
		await wait(0.8)
	check(is_equal_approx(bag.slide.size.y, low), "the button takes it up, and down again: %s" % bag.slide.size.y)


func a_change_of_mind() -> void:
	await press("ben", "I'm happy with this")
	await until(func() -> bool: return part("ann").swap.are_they_happy(), "Ann sees that Ben is happy")
	await picture("ann", "he_is_happy")
	await touch_card("ann", 0, "glass")
	await until(func() -> bool: return not part("ben").swap.am_happy() and not part("ann").swap.are_they_happy(), "a change takes both answers back")
	check(page("ben")._main.disabled, "and Ben has a moment to look")
	await picture("ben", "changed")
	await wait(1.6)
	check(not page("ben")._main.disabled, "before he can say yes again")


## The smallest iPhone there is: everything has room, and there is still more than one row of things to see.
func small_phone() -> void:
	var p: Phone = phones.ben
	p.view.size = Vector2i(375, 667)
	await wait(0.3)
	page("ben").show_kinds()
	page("ben").their_bag_came()
	await wait(0.4)
	for b: Control in [page("ben")._main, page("ben")._ways, page("ben")._rows[0], page("ben")._bag.slide]:
		check(Rect2(0, 0, 375, 667).encloses(b.get_global_rect()), "%s is on the screen: %s" % [b, b.get_global_rect()])
	check(page("ben")._bag.slide.size.y > 60.0, "there is room to look through the things: %s" % page("ben")._bag.slide.size)
	await picture("ben", "small")
	p.view.size = SIZE
	await wait(0.3)
	page("ben").show_kinds()
	page("ben").their_bag_came()
	await wait(1.4)


func changes_hands() -> void:
	var before := everything()
	var glass := Presents.held(phones.ben.sim, {"kind": "material", "id": "glass"})
	await press("ann", "I'm happy with this")
	await until(func() -> bool: return part("ben").swap.are_they_happy(), "Ann is happy")
	check(everything() == before, "nothing has moved yet")
	await press("ben", "I'm happy with this")
	await until(func() -> bool: return not part("ann").is_on() and not part("ben").is_on(), "it is done, and both pages close")
	await wait(0.6)
	await picture("ben", "done")
	check(everything() == before, "nothing was lost, and nothing is there twice: %s, %s" % [before, everything()])
	var ann: Sim = phones.ann.sim
	var ben: Sim = phones.ben.sim
	check(Presents.held(ben, {"kind": "seed", "id": "mango"}) == 1 and Presents.held(ben, {"kind": "material", "id": "glass"}) == glass + 1, "Ben has his")
	check(ann.stored_count("clay_vase") == 1 and Presents.held(ann, {"kind": "seed", "id": "fig"}) == 1 and int(ann.state.bag.materials.driftwood) == 61, "and Ann hers")
	check(ann.state.bag.stored_items.any(func(i: Dictionary) -> bool: return i.id == "clay_vase" and i.get("look", {}).get("glaze", "") == "white"), "just as it was made")
	await until(func() -> bool: return ann.state.swaps.done.is_empty() and ben.state.swaps.waiting.is_empty(), "nobody needs to remember it")
	check(not ben.state.friends.has("on_way"), "and nothing is on its way")


func two_guests() -> void:
	var before := everything()
	await wait(4.0)
	await start("cat", "ben")
	await accept("ben", "cat")
	await until(func() -> bool: return both("cat", "ben"), "two guests can swap as well")
	await touch_card("cat", 0, "taro", "seed")
	await touch_card("ben", 0, "ginger")
	await wait(1.6)
	await press("ben", "I'm happy with this")
	await until(func() -> bool: return part("cat").swap.are_they_happy(), "Cat hears it")
	await press("cat", "I'm happy with this")
	await until(func() -> bool: return not part("cat").is_on() and not part("ben").is_on(), "and it is done")
	check(everything() == before and Presents.held(phones.cat.sim, {"kind": "gift", "id": "ginger"}) == 1, "fairly")


## The host is in her cottage: a swap with somebody who is out in the garden, and then with him in the room as well.
func indoors() -> void:
	var ann: Node = phones.ann.main
	var ben: Node = phones.ben.main
	await wait(4.0)
	ann.rooms.enter(ann.sim.by_uid(house))
	await until(func() -> bool: return ann.rooms.on() and ann.mode == ann.Mode.HOME and ann._page <= 0.05, "Ann is indoors")
	for with_ben: bool in [false, true]:
		if with_ben:
			ben.together.away.indoors.enter(ben.together.away.sim.by_uid(house))
			await until(func() -> bool: return ben.together.my_place() > 0 and ben.mode == ben.Mode.VISITING and ben._page <= 0.05, "Ben comes in")
		await wait(4.0)
		var before := everything()
		var stones := Presents.held(phones.ben.sim, {"kind": "material", "id": "stone"})
		await start("ben", "ann")
		await accept("ann", "ben")
		await until(func() -> bool: return both("ann", "ben"), "they look through each other's things")
		await touch_card("ann", 0, "stone")
		await touch_card("ben", 0, "clay")
		await wait(1.6)
		await press("ann", "I'm happy with this")
		await until(func() -> bool: return part("ben").swap.are_they_happy(), "Ann is happy")
		await press("ben", "I'm happy with this")
		await until(func() -> bool: return not part("ann").is_on() and not part("ben").is_on(), "it is done")
		check(everything() == before and Presents.held(phones.ben.sim, {"kind": "material", "id": "stone"}) == stones + 1, "fairly, with Ben %s" % ("in the room" if with_ben else "in the garden"))
		check(ann.rooms.on() and (ben.together.my_place() > 0) == with_ben and "terrace_1" in Rooms.whole(phones.ann.sim).home.terraces, "and everybody is where they were")
	ben.together.away.indoors.leave()
	ann.rooms.leave()
	await until(func() -> bool: return ann.together.my_place() == 0 and ben.together.my_place() == 0 and ann.mode == ann.Mode.HOME and ben.mode == ben.Mode.VISITING, "both come out")


## Ann's phone has done it, but her answer never comes, and Ben's line goes for good. Nobody is left with nothing, and it is put
## right as soon as they meet again.
func answer_lost() -> void:
	var before := everything()
	await wait(4.0)
	await start("ben", "ann")
	await accept("ann", "ben")
	await until(func() -> bool: return both("ann", "ben"), "they start another")
	await touch_card("ben", 0, "bench")
	await touch_card("ann", 0, "rug")
	await wait(1.6)
	await press("ann", "I'm happy with this")
	await until(func() -> bool: return part("ben").swap.are_they_happy(), "Ann is happy")
	var said := []
	phones.ann.main.together.party.post = func(to: String, sure: bool, text: String) -> void:
		if "\"done\"" in text:
			said.append(text)
			return
		phones.ann.main.together.door.send(to, sure, text)
	await press("ben", "I'm happy with this")
	await until(func() -> bool: return not said.is_empty(), "Ann's phone has done it")
	check(phones.ann.sim.stored_count("bench") == 1 and phones.ann.sim.stored_count("rug") == 0, "she has his bench")
	check(part("ben").is_changing_hands(), "and he waits")
	await picture("ben", "changing")
	phones.ben.main.together.go_home()
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.HOME, "Ben walks home")
	check(phones.ben.sim.stored_count("bench") == 1 and phones.ben.sim.stored_count("rug") == 0, "with his bench, so he has lost nothing")
	check(phones.ben.sim.state.swaps.waiting.size() == 1, "and a note of it")
	phones.ann.main.together.party.post = phones.ann.main.together.door.send
	await wait(3.0)
	phones.ben.main.together.visit(phones.ann.main.together.door.code)
	await until(func() -> bool: return phones.ben.main.mode == phones.ben.main.Mode.VISITING, "He comes back", 60.0)
	await until(func() -> bool: return phones.ben.sim.stored_count("rug") == 1, "and it is put right by itself", 30.0)
	check(phones.ben.sim.stored_count("bench") == 0 and everything() == before, "with nothing there twice")
	await until(func() -> bool: return phones.ann.sim.state.swaps.done.is_empty(), "and it can be forgotten")


## Ben answers a message in the middle of it. Ann isn't left waiting, and when he is back his page closes too.
func phone_put_away() -> void:
	var before := everything()
	await wait(4.0)
	await start("ben", "ann")
	await accept("ann", "ben")
	await until(func() -> bool: return both("ann", "ben"), "and another")
	await touch_card("ben", 0, "lantern")
	var ben: Node = phones.ben.main
	ben.together.slept()
	ben.process_mode = Node.PROCESS_MODE_DISABLED
	await until(func() -> bool: return not part("ann").is_on(), "Ann's page closes", 10.0)
	check(phones.ann.main.together.party.is_away("ben"), "because Ben is away, though he is still visiting")
	check(phones.ann.main.hud.toast_text().begins_with("Pip has gone"), "and she hears why: " + phones.ann.main.hud.toast_text())
	await wait(6.0)
	ben.process_mode = Node.PROCESS_MODE_INHERIT
	ben.together.woke()
	await until(func() -> bool: return not part("ben").is_on(), "his closes when he is back", 20.0)
	check(everything() == before, "and nothing has moved")


## Ann puts one more thing down in the very moment in which Ben says that he is happy. Hers counts, nothing moves, and neither
## is left alone with an open page.
func same_moment() -> void:
	var before := everything()
	await wait(4.0)
	await start("ben", "ann")
	await accept("ann", "ben")
	await until(func() -> bool: return both("ann", "ben"), "one where both are quick")
	await touch_card("ben", 0, "lantern")
	await touch_card("ann", 0, "glass")
	await wait(1.6)
	await press("ann", "I'm happy with this")
	await until(func() -> bool: return part("ben").swap.are_they_happy(), "Ann is happy")
	part("ben").swap.be_happy(true)
	part("ben").changed()
	part("ann").swap.set_give(phones.ann.sim, index_of("ann", 0, "stone"), 2)
	part("ann").changed()
	check(part("ben").is_changing_hands(), "his things are on their way")
	await until(func() -> bool: return not part("ben").is_on() and not part("ann").is_on(), "both pages close", 10.0)
	check(everything() == before, "and everything is where it was")
	check(phones.ben.sim.state.swaps.waiting.is_empty() and not phones.ben.sim.state.friends.has("on_way"), "with nothing left in doubt")


## Ben's last word never got there, so it didn't happen.
func never_arrived() -> void:
	var before := everything()
	await wait(4.0)
	await start("ben", "ann")
	await accept("ann", "ben")
	await until(func() -> bool: return both("ann", "ben"), "one more")
	await touch_card("ben", 0, "lantern")
	await wait(1.6)
	await press("ann", "I'm happy with this")
	await until(func() -> bool: return part("ben").swap.are_they_happy(), "Ann is happy")
	wire.cut["ben"] = true
	await press("ben", "I'm happy with this")
	check(part("ben").is_changing_hands() and phones.ben.sim.stored_count("lantern") == 0, "it is on its way")
	await until(func() -> bool: return not part("ben").is_on() and not part("ann").is_on(), "both give up after a while", 90.0)
	wire.cut.erase("ben")
	check(everything() == before and phones.ben.sim.stored_count("lantern") == 1, "and everything is where it was")
