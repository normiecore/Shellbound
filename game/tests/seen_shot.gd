extends "res://tests/shot.gd"
## Can everything a quest asks for be seen? Takes each on its beach as the guide first asks for it, from where somebody
## lands and from a few steps off, at several hours, so that shade falls on it from more than one side.
##   godot ... -s res://tests/seen_shot.gd -- OUT CASE...    prints "SEEN case view hour x y" with where to look

const HOURS := [9.0, 12.5, 16.0, 18.8, 22.5]
const TOLD := ["told:hut", "told:boathouse", "told:bath", "told:below", "told:shell"]
## case: [place, spot (or a pickup, tide or shell), marks not yet there, secrets not yet found, choices not yet made, state under "quiet"]
const CASES := {
	"ring": ["long_sand", "secret", ["hut_open", "hut", "told:hut"], ["s_teapot"]],
	"prints0": ["long_sand", "prints_0", ["hut_open", "hut", "told:hut"], [], [], {"prints": {"at": 0}}],
	"prints1": ["long_sand", "prints_1", ["hut_open", "hut", "told:hut"], [], [], {"prints": {"at": 1}}],
	"prints2": ["long_sand", "prints_2", ["hut_open", "hut", "told:hut"], [], [], {"prints": {"at": 2}}],
	"prints3": ["long_sand", "prints_3", ["hut_open", "hut", "told:hut"], [], [], {"prints": {"at": 3}}],
	"hut": ["long_sand", "hut", ["hut", "told:hut"], [], [], {"prints": {"at": 4, "open": true}}],
	"dunes": ["long_sand", "way_in", []],
	"bartle": ["river_mouth", "bartle", []],
	"lamps": ["river_mouth", "lamp_1", ["boathouse_open", "boathouse", "told:boathouse"]],
	"lamp3": ["river_mouth", "lamp_3", ["boathouse_open", "boathouse", "told:boathouse"]],
	"boathouse": ["river_mouth", "ferry_door", ["boathouse", "told:boathouse"]],
	"path": ["river_mouth", "path", []],
	"fern": ["green_pool", "secret", ["pool_low", "bath", "told:bath"], ["s_steps"]],
	"frog1": ["green_pool", "frog_1", ["pool_low", "bath", "told:bath"]],
	"frog2": ["green_pool", "frog_2", ["pool_low", "bath", "told:bath"]],
	"frog3": ["green_pool", "frog_3", ["pool_low", "bath", "told:bath"]],
	"frog4": ["green_pool", "frog_4", ["pool_low", "bath", "told:bath"]],
	"bath": ["green_pool", "steps", ["bath", "told:bath"], [], [], {"frogs": {"low": true}}],
	"gap": ["grass_shoulder", "secret", ["shell_open", "old_house", "told:shell"], ["s_old_shell"], ["c_garden"]],
	"vane1": ["grass_shoulder", "vane_1", ["shell_open", "old_house", "told:shell"]],
	"vane2": ["grass_shoulder", "vane_2", ["shell_open", "old_house", "told:shell"]],
	"vane3": ["grass_shoulder", "vane_3", ["shell_open", "old_house", "told:shell"]],
	"old_house": ["grass_shoulder", "front_door", ["old_house", "told:shell"], [], [], {"vanes": {"right": [true, true, true], "open": true}}],
	"burrow": ["grass_shoulder", "burrow_door", []],
	"stones": ["sounding_caves", "stone_2", ["below", "told:below"], ["s_marks"]],
	"below": ["sounding_caves", "marks", ["below", "told:below"]],
	"ines": ["sounding_caves", "ines", []],
	"boulder": ["sounding_caves", "boulder", [], [], ["c_stone"]],
	"flag": ["sounding_caves", "stop", ["flag"]],
	"nell": ["washing_cove", "nell", []],
	"boat": ["washing_cove", "nest", [], [], ["c_boat"]],
	"socks": ["washing_cove", "socks", []],
	"washing": ["washing_cove", "line", ["cupboard_open", "cup_found", "told:cup"]],
	"cupboard": ["washing_cove", "cupboard", ["cup_found", "told:cup"]],
	"dig1": ["burrows", "dig_1", []],
	"dig2": ["burrows", "dig_2", []],
	"dig3": ["burrows", "dig_3", []],
	"taro": ["green_pool", "patch_flower", []],
	"bedroom0": ["burrows", "bedroom", []],
}
const DOORS := {"green_pool": "river_mouth", "burrows": "grass_shoulder", "dunes": "long_sand", "middle": "long_sand"}


var _in := ""  ## The place that is being looked at.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.save_file = SaveFile.new("user://seen.json")
	main.save_file.erase()
	root.add_child(main)
	for id: String in args.slice(1):
		while main.mode == main.Mode.LOADING:
			await process_frame
		_draws(main, false)
		await _go(main, id)
		await _look(main, id, args[0])
	quit()


func _draws(main: Node, on: bool) -> void:
	main.look.stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func _case(id: String) -> Array:
	if CASES.has(id):
		return CASES[id]
	var parts := id.split("@")  # tide:boot@long_sand, shell@river_mouth, lying@washing_cove, patch_flower@dunes
	return [parts[1], parts[0], []]


func _go(main: Node, id: String) -> void:
	var c := _case(id)
	var place: String = DOORS.get(c[0], c[0])
	var s: Dictionary = preload("res://tests/homes.gd").full(main.content)
	for step: String in ["below", "pool_low", "bath", "boathouse_open", "boathouse", "hut_open", "hut", "shell_open", "old_house", "flag"] + TOLD:
		s.steps_seen.append(step)
	s.steps_seen = s.steps_seen.filter(func(what: String) -> bool: return what not in c[2])
	for gone: String in c[3] if c.size() > 3 else []:
		s.secrets.erase(gone)
	for open: String in c[4] if c.size() > 4 else []:
		s.choices.erase(open)
	if c[0] == "burrows":
		s.neighbours.doris = Named.NEW.duplicate(true)
		s.neighbours.doris.told = {"met": main.clock.now(), "wants": main.clock.now()}
		s.neighbours.doris.did.dug = range(id.right(1).to_int() - 1).map(func(_i: int) -> float: return main.clock.now())
	var quiet: Dictionary = s.get_or_add("quiet", {})
	quiet.merge({"prints": {"at": 4, "open": true}, "vanes": {"right": [true, true, true], "open": true}} if id not in ["vane1", "vane2", "vane3"] else {"prints": {"at": 4, "open": true}}, true)
	quiet.merge(c[5] if c.size() > 5 else {}, true)
	var now: float = main.clock.now()
	s.crab.merge({"place": place, "next_place": main.content.neighbours(place)[0], "state": "resting", "leaves_utc": now + 48.0 * 3600.0}, true)
	main.save_file.write(s)
	main.swap_home(0.0)
	while main.mode == main.Mode.LOADING:
		await process_frame
	_draws(main, false)
	var sim: Sim = main.sim
	if c[1].begins_with("tide:"):
		sim.state.tides.merge({"now": c[1].substr(5), "place": place, "done": false}, true)
	if c[1] == "shell":
		sim.crabs.data.waiting[place] = {"kind": sim.crabs.kinds.keys().filter(func(k: String) -> bool: return place in sim.crabs.kinds[k].where)[0], "glaze": 0, "from_utc": now, "met": false, "shell": ""}
	sim.state.crab.merge({"place": place, "state": "resting"}, true)
	main.light_override = "day"
	main.cover.visible = false
	main.ashore.go_down()
	await _until(func() -> bool: return main.mode == main.Mode.SHORE)
	main.hud.hush()


func _middle(main: Node, what: String) -> Array:
	if what.begins_with("tide:"):
		return [main.tides.tile(), main.shore.global_transform * main.shore.at(main.tides.tile())]
	if what == "shell":
		return [main.crabs.waiting_tile(), main.shore.global_transform * main.shore.at(main.crabs.waiting_tile())]
	var part: Shore = main.ashore.part()
	for each: Shore in main.shore.parts():
		if Shore.SPOTS[each.place].has(what) and each.place == _in:
			part = each
	return [part.spot(what), main.shore.global_transform * (main.shore.at(part.spot(what)) + Vector3(0, 0.2, 0))]


func _look(main: Node, id: String, out: String) -> void:
	var c := _case(id)
	var inland: bool = DOORS.has(c[0])
	_in = c[0]
	if inland:
		var area: Shore = main.shore.inland if c[0] != "burrows" else null
		for each: Shore in main.shore.parts():
			if each.place == c[0]:
				area = each
		main.walker.enter(area.spot("entry") if area else Vector2i(7, -4), main.shore.at, main.shore.can_walk)
		await create_timer(1.0).timeout
	var to := _middle(main, c[1])
	for view: String in (["lands", "near"] if OS.has_environment("LANDS") else ["led"] if OS.has_environment("LED") else ["near"]):
		if view == "near":
			var best: Vector2i = main.walker.tile
			var least := INF  # Three steps off, on the land side if there is room, because the view looks out to sea.
			for x in range(-7, 8):
				for y in range(-7, 8):
					var t: Vector2i = to[0] + Vector2i(x, y)
					var gap := Vector2(absi(x), y).distance_to(Vector2(1.6, -2.2)) + (0.0 if x < 0 else 0.1)
					if gap < least and main.shore.can_walk(t):
						least = gap
						best = t
			main.walker.enter(best, main.shore.at, main.shore.can_walk)
			main.view.recentre()
			main.person.rotation.y = 0.0
			await create_timer(2.0).timeout
		if view == "led":  # As the guide shows it, to somebody coming from the landing.
			var path := Vector2(to[0]).direction_to(Vector2(main.walker.tile))
			var from: Vector2i = main.walker.tile
			for far in [4.0, 5.0, 3.0, 6.0, 2.0]:
				var t := Vector2i((Vector2(to[0]) + path * far).round())
				if main.shore.can_walk(t):
					from = t
					break
			main.walker.enter(from, main.shore.at, main.shore.can_walk)
			main.view.recentre()
			await create_timer(1.5).timeout
			main.ideas_on = true
			main.nipper.idea = {"id": "shell" if c[1] == "shell" else "pool", "at": "shell" if c[1] == "shell" else "tile", "tile": to[0], "uid": -1, "have": 0, "need": 0, "words": {}, "names": {}}
			main.nipper.show_it()
			await create_timer(2.5).timeout
		for hour: float in HOURS:
			main.light_override = GameClock.light_at(hour)
			for i in 20:
				main.hud.hush()
				_at_hour(main, hour)
				await process_frame
			_draws(main, true)
			for i in 4:
				_at_hour(main, hour)
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, id.replace(":", "-"), view, int(hour)])
			var at: Vector2 = main.view.unproject_position(to[1])
			if main.view.is_position_behind(to[1]):
				at = Vector2(-1, -1)
			print("SEEN %s %s %d %d %d" % [id.replace(":", "-"), view, int(hour), at.x, at.y])
			_draws(main, false)


## The light of that hour, while the clock stays where it is: a clock put on would send the crab on its way.
func _at_hour(main: Node, hour: float) -> void:
	main._sweep_from = hour
	main._sweep = 0.0
