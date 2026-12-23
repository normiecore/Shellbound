extends "res://tests/shot.gd"
## Pictures of the island's stories, framed like a page of a book. See `_scene` for the names.
## xvfb-run godot --path game --rendering-driver opengl3 -s res://tests/story_shot.gd -- OUT_FOLDER NAME...


func _set_up(main: Node, name: String) -> void:
	var s: Dictionary = _scene().get(name, {})
	Folk.of(main.sim).merge({"about": {}, "aboard": []}, true)
	await super(main, s.shot)
	main.sim.state.people.nell = {"talks": 9}
	for who: String in s.get("home", []):
		Favours.tell(main.sim, Folk.about(who).home, main.clock.now())
	for place: String in ["washing_cove"]:
		Folk.of(main.sim).about[place] = s.get("here", [])
	for id: String in s.get("aboard", []):
		Folk.board(main.sim, id)
	if s.has("bartle"):  # Home for a visit, before he moves.
		main.sim.state.choices.c_lamp = "dark"
		main.sim.state.visit.number = 5
		main.home.show_animals()
	if s.has("cup"):
		for id: String in Cups.all():
			Cups.give(main.sim, id, main.clock.now())
		main.cups.open_page(s.cup)
	if s.has("tea"):
		Folk.of(main.sim).caller = {"who": s.tea, "visit": int(Folk.of(main.sim).visit)}
	if main.shore:
		Passers.life(main.shore, main.sim)
	else:
		main.islanders.refresh()
	for what: String in s.get("view", {}):
		main.view.set(what, s.view[what])
	await create_timer(3.0).timeout
	main.hud.hush()
	main.hud._fps.visible = false
	if s.has("say"):
		main.hud.open_talk(s.say[0], [s.say[1]], main.hud.close)
	await create_timer(1.5).timeout


func _scene() -> Dictionary:
	var everybody := ["baker", "choir_low", "choir_high", "gardener", "postie", "bartle"]
	return {
		"lift": {"shot": "beach_who-baker_ashore_x8y12_dusk", "view": {"zoom": 0.8}, "say": ["Hetty the baker", "I can't walk it from here, not with this basket. I generally get the ferry."]},
		"wave": {"shot": "cove_move_ashore_x9y10_day", "view": {"zoom": 0.7, "turn": 0.0}, "say": ["Nell", "There used to be a gentleman on your crab. He'd wave."]},
		"wave2": {"shot": "cove_move_ashore_x9y10_day", "view": {"zoom": 0.62, "turn": 1.2, "tilt": -0.12}, "say": ["Nell", "There used to be a gentleman on your crab. He'd wave."]},
		"tea": {"shot": "day_x_day", "tea": "baker", "view": {"zoom": 0.5}},
		"edge": {"shot": "day_x_dusk", "aboard": ["r_hetty", "r_bartle"], "view": {"zoom": 0.62, "turn": -0.5, "tilt": -0.2}, "say": ["Bartle", "I used to do this, you know. Thirty years. It's mostly lamps and lifts."]},
		"three": {"shot": "day_x_day", "aboard": ["r_hetty", "r_low"], "bartle": true, "view": {"zoom": 0.62, "turn": 0.0, "tilt": -0.2}},
		"cup-whale": {"shot": "day_x_day", "cup": "whale"},
		"dresser": {"shot": "day_x_day", "cup": ""},
		"cup-baker": {"shot": "day_x_day", "cup": "baker"},
		"cup-choir": {"shot": "day_x_day", "cup": "choir"},
		"cup-mapmaker": {"shot": "day_x_day", "cup": "mapmaker"},
		"cup-postie": {"shot": "day_x_day", "cup": "postie"},
		"cup-nell": {"shot": "day_x_day", "cup": "nell"},
		"cup-bartle": {"shot": "day_x_day", "cup": "bartle"},
		"cup-p": {"shot": "day_x_day", "cup": "p"},
		"cup-ines": {"shot": "day_x_day", "cup": "ines"},
		"windows": {"shot": "cove_move_ashore_x9y10_night", "home": everybody, "here": ["choir_low", "choir_high"], "view": {"zoom": 0.95, "turn": 2.9}, "say": ["Nell", "There. Packed. I did say."]},
	}
