extends "res://tests/home_base.gd"
## Nipper asks what the player is called, once, and uses it. It can be typed, left for later, and changed in Settings.
## godot --headless --path game --fixed-fps 160 -s res://tests/player_name_test.gd


func play() -> void:
	sim.state.friends.name = ""
	sim.state.steps_seen.erase("asked_you")
	for step: String in ["nipper", "made", "planted"]:
		sim.mark_seen(step)
	main.nipper.body.visible = true
	main.nipper._hush = 99.0
	await until(func() -> bool:
		main.nipper._hush = maxf(main.nipper._hush, 99.0)
		return main.hud.toast_text() == main.words.nipper.you_hint, "he wonders")
	check(not main.hud.is_open(), "and nothing opens by itself")
	await picture("wonders")
	main.nipper.ask()
	check(main.hud.is_open(), "a touch on him, and he asks")
	await wait(0.6)
	await picture("asks")
	await press("Not now")
	check(not main.hud.is_open() and Friends.me(sim) == "", "it can wait")
	for n in 5:
		main.nipper._hush = 99.0
		await wait(1.0)
		check(not main.hud.is_open(), "and he doesn't ask again")
	main.nipper._wonders = true  # He has said it, and they go to Settings and not to him.
	main._on_settings("you")
	await wait(0.6)
	var first := "Zoë"
	var field: LineEdit = main.hud._sheet.find_children("*", "LineEdit", true, false)[0]
	for blank: String in ["<>[]", "\u200b"]:
		field.text = blank
		field.text_changed.emit(blank)
		await press("Use this name")
		check(Friends.me(sim) == "" and main.hud.is_open(), "one with nothing to read in it isn't taken")
		check(main.hud._sheet.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return main.words.nipper.you_unread in l.text), "and he asks for another")
		await wait(0.6)
		field = main.hud._sheet.find_children("*", "LineEdit", true, false)[0]
	field.text = "  {Zoë}\n "
	field.text_changed.emit(field.text)
	field.grab_focus()
	await tap_at(Vector2(195, 120))
	await wait(0.6)
	check(main.hud.is_open() and is_instance_valid(field) and not field.has_focus(), "a touch on the world only puts the keyboard away while a name is typed")
	await press("Use this name")
	check(Friends.me(sim) == first, "it is theirs: " + first)
	await wait(1.0)
	await picture("chosen")
	var told: String = main.hud.toast_text()
	main.nipper.ask()
	check(not main.hud.is_open(), "a touch on him after that means what now, and he doesn't ask what he knows")
	check(first in told, "and he says it: " + told)
	main._on_settings("you")
	await wait(0.6)
	await picture("again")
	await tap_at(Vector2(195, 120))
	await wait(0.6)
	check(not main.hud.is_open(), "with nothing typed it closes the page")
	check(Friends.me(sim) == first, "only looking changes nothing")
	check(sim.state.friends.name == "", "friends see nothing before the player was told")
	check(not SaveFile.encode(Friends.for_friends(sim.state)).contains(first), "and it isn't in the home as friends get it")
	check(Friends.tidy_call("a".repeat(40)).length() == 16 and Friends.tidy_call(3) == "" and Friends.tidy_call(" \n") == "", "nothing odd gets through")
	main._on_settings("you")
	await wait(0.6)
	await press(main.hud._sheet.find_children("*", "Button", true, false)[0].text)
	check(Friends.me(sim) in Friends.offered().map(func(n: Array) -> String: return n[1]), "one of the names shown will do too")
	Friends.call_me(sim, first)
	check(main.nipper._by_name("There you are! ").format({"you": first}) == "There you are, %s! " % first, "he greets them by it")
	main.open_settings()
	await press("More")
	await wait(0.6)
	check(main.hud._sheet.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "What you're called"), "it is in Settings, under More")
	await picture("settings")
