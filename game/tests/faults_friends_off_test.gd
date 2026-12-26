extends "res://tests/faults.gd"
## Visits to friends who are out are switched off until they have worked between two real iPhones. Visits together are on,
## and can be switched off again in project.godot. Then a player sees nothing of either: no row, card, button or word,
## wherever they look and whatever they touch.

const ONLY_WITH_FRIENDS: Array[String] = [Visits.HALF, "patchwork", "patchwork_cushion", "parcel", GuestBook.BOOK, "sandcastle", "driftwood_arch", "lantern_string", "feast_table",
	"small_sandcastle", "small_driftwood_arch", "small_lantern_string", "small_feast_table"]

var _seen := {}  ## Every word that was on the screen, and when it was first there.


func _look() -> void:
	for node in main.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and node.text != "" and node.is_visible_in_tree():
			_seen.get_or_add(node.text, main.satchel.mode if main.hud.cloth.open else "mode %d" % main.mode)
	if main.hud.cloth.open:
		for t: Dictionary in main.hud.cloth.things + main.hud.cloth.pages:
			_seen.get_or_add(t.get("name", ""), main.satchel.mode)
			_seen.get_or_add(t.get("under", ""), main.satchel.mode)


## What the game says of friends, as patterns, so that "Wave to {name}" is known whoever it is.
func _friends_words() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/friends.json"))
	var out := ["Friends", "Friends who are away", "Say goodnight", "Open my home", "Play with friends"]
	for part: String in ["words", "answers", "showing", "portrait", "settle", "sewing", "touches", "guest_book"]:
		for key: String in data[part]:
			if data[part][key] is String and data[part][key].length() > 3 and not key.ends_with("from"):  # "{what} from {place}." could be anything.
				out.append(data[part][key])
	return out.map(func(words: String) -> RegEx:
		var holes := RegEx.create_from_string("\\\\?\\{\\w+\\\\?\\}")
		var plain := RegEx.create_from_string("([.?()*+\\[\\]|^$])").sub(holes.sub(words, "\u0001", true), "\\$1", true)
		return RegEx.create_from_string("^" + plain.replace("\u0001", ".+") + "$"))


func case_nothing_of_friends() -> void:
	check(Friends.on() and Visits.on(), "friends can come over, and visit while the player is out")
	Friends.switched_on = false
	Visits.switched_on = false
	var s := Homes.full(sim.content)
	s.home.items = s.home.items.filter(func(t: Dictionary) -> bool: return t.id not in ONLY_WITH_FRIENDS)
	s.bag.stored_items = s.bag.stored_items.filter(func(t: Dictionary) -> bool: return t.id not in ONLY_WITH_FRIENDS)
	await open_home(s)
	process_frame.connect(_look)
	for mode: String in ["", "sewing", "cooking", "shelf"]:
		main.satchel.open(mode)
		await wait(0.5)
		main.hud.close()
		main.hud.cloth.open = false
		await wait(0.3)
	for pocket: Dictionary in main.satchel._pockets():
		main.satchel.pocket = pocket.id
		main.satchel.open("making")
		check(main.hud.cloth.things.size() > 0, "something is in " + pocket.id)
		await wait(0.3)
		main.hud.cloth.open = false
		await wait(0.2)
	main.open_settings()
	await wait(0.5)
	check(_seen.has("Settings") or _seen.keys().any(func(t: String) -> bool: return "Sound" in t), "the settings were looked at")
	main.hud.close()
	for t: Dictionary in sim.state.home.items.duplicate():
		if sim.by_uid(int(t.uid)).is_empty():
			continue
		main.uses.touch(t, Vector2(195, 400))
		await wait(0.4)
		main.hud.close()
		main.hud.cloth.open = false
	process_frame.disconnect(_look)
	var theirs := _friends_words()
	for text: String in _seen:
		check(not theirs.any(func(r: RegEx) -> bool: return r.search(text) != null), "\"%s\" is only for friends (in %s)" % [text, _seen[text]])
	for id in ONLY_WITH_FRIENDS:
		check(not _seen.has(sim.content.name_of(id)), "%s can't be had alone" % id)
	check(_seen.size() > 40, "it looked about: %d" % _seen.size())
	check(main.together.party == null and not sim.state.friends.has("away"), "and nothing of them is kept")
