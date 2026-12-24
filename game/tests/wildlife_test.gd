extends SceneTree
## Checks the animals and the rules for who turns up, without drawing anything. Run with:
## godot --headless --path game -s res://tests/wildlife_test.gd

const DAY := 86400.0
const START := 1_798_000_000.0
const PLACES := ["long_sand", "river_mouth", "green_pool", "grass_shoulder", "sounding_caves", "washing_cove", "iceberg", "home"]
const LIGHTS := ["dawn", "day", "dusk", "night"]
const LOTS := {"bough": 3, "post": 3, "ledge": 3, "rock": 3, "log": 3, "pool": 3, "flowers": 3, "reeds": 3, "mud": 3, "perch": 3, "bowl": 1, "basin": 1}
var failures := 0
var content := Content.new()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAILED: " + what)


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	for test: String in ["data", "drawn", "who_comes", "ground_brings", "nobody_leaves", "old_home", "a_month"]:
		var before := failures
		call("test_" + test)
		print(("ok      " if failures == before else "FAILED  ") + test)
	quit(1 if failures else 0)


func opening() -> Sim:
	var sim := Sim.new(content, 5)
	sim.start_new(START)
	return sim


func test_data() -> void:
	check(Wildlife.all().size() >= 71, "there are 71 animals")
	for id: String in Wildlife.all():
		var a: Dictionary = Wildlife.all()[id]
		check(ResourceLoader.exists("res://look/models/animals/%s.gd" % id), "%s has a model" % id)
		check((a.where.size() > 0 or a.has("passes")) and a.lines.size() >= 2 and a.meet != "" and a.gentle != "" and a.fact != "", "%s has a place to be and things to be said about it" % id)
		check(Wildlife.OFTEN.has(a.often), "%s: how often is known" % id)
		var kinds: Array = Animal.code(id).KINDS
		check(kinds.map(func(k: Dictionary) -> String: return k.id) == a.kinds.map(func(k: Dictionary) -> String: return k.id), "%s: its colourings are in the same order as in the model" % id)
		for where: Dictionary in a.where:
			check(Shore.LAYOUTS.has(where.place) or where.place in PLACES + ["sea", "sky"], "%s: %s is a place" % [id, where.place])
		for line: String in a.lines + [a.meet, a.gentle, a.fact] + (a.awake.lines + [a.awake.meet, a.awake.gentle] if a.has("awake") else []):
			check(line.length() < 130 and not "—" in line, "%s: a line that fits: %s" % [id, line])


func test_drawn() -> void:
	for id: String in Wildlife.all():
		var d := Skins.of(id)
		check(not d.is_empty() and d.get("from", "") == Skins.signature(id), "%s is stored as it is drawn now (tools/animal_skins.gd)" % id)
		if d.is_empty():
			continue
		check(d.kinds.size() == Wildlife.all()[id].kinds.size(), "%s: every colouring is stored" % id)
		var faced: bool = Animal.code(id).ABOUT.has("face")  # Those who may be somebody. There are few of them at a time.
		var most := 4000 if faced else 3000
		for shape: Dictionary in d.shapes:
			check(shape.held[Mesh.ARRAY_INDEX].size() / 3 <= most, "%s: at most %d triangles, not %d" % [id, most, shape.held[Mesh.ARRAY_INDEX].size() / 3])
			check(shape.joints.size() <= (Animal.MOST_WITH_FACE if faced else Figure.MOST) + 1, "%s: too many joints, %d" % [id, shape.joints.size() - 1])
			check(shape.joints.any(func(j: Array) -> bool: return j[0] == "lid_l") == faced, "%s has a face if its ABOUT says so" % id)
			if faced:  # Far off nobody sees a lid.
				check(not shape.simpler.is_empty() and shape.simpler.values()[-1].size() / 3 <= 1700, "%s: light from a distance, not %s" % [id, shape.simpler.values().map(func(t: PackedInt32Array) -> int: return t.size() / 3)])


## A face takes any mood and comes back, shuts its eyes to sleep, and looks at whoever is there.
func test_faces() -> void:
	var look := Look.new()
	root.add_child(look)
	for id: String in Wildlife.all():
		if not Animal.code(id).ABOUT.has("face"):
			continue
		var a := Animal.make(look, id)
		var held := func() -> Array: return ["lid_l", "lid_r", "low", "gaze_l", "gaze_r"].map(func(j: String) -> Transform3D: return a.bent(a.names[j]))
		var go := func(seconds: float) -> void:
			for i in int(seconds / 0.05):
				a._blink = 9.0
				a.step(0.05)
		a.near = Vector3(0, 0.6, 2.0)
		go.call(2.0)
		var usual: Array = held.call()
		for mood: String in Face.MOODS:
			a.mood = mood
			go.call(2.0)
			check(mood == "" or not held.call()[0].is_equal_approx(usual[0]), "%s looks %s" % [id, mood])
			check(held.call().all(func(t: Transform3D) -> bool: return t.is_finite()), "%s holds together when %s" % [id, mood])
		a.mood = "nothing of the kind"
		a.talking = 1.0
		go.call(3.0)
		check(a.talking == 0.0, "%s stops talking" % id)
		check(held.call()[0].basis.is_equal_approx(usual[0].basis), "%s goes back to its usual self" % id)
		var before: Transform3D = held.call()[3]
		a.near = Vector3(2.0, 0.6, 1.4)
		a.step(0.05)
		a.step(0.05)
		check(not before.is_equal_approx(held.call()[3]), "%s: its eyes follow you" % id)
		a.play("sleep")
		go.call(1.0)
		check(a.shut and absf(a.bent(a.names.lid_l).basis.get_rotation_quaternion().get_angle()) > 0.9, "%s shuts its eyes to sleep" % id)
		a.be_somebody(3)
		check(Face.NATURES.has(a.nature), "%s is somebody" % id)
		a.free()
	look.free()


## Those with a name are drawn like the kinds, but don't stand among the animals to be found.
func test_somebody() -> void:
	var look := Look.new()
	root.add_child(look)
	for file in DirAccess.get_files_at(Animal.FOLDER):
		var id := file.trim_suffix(".remap").trim_suffix(".gd")
		if "." in id or Wildlife.all().has(id):
			continue
		var d := Skins.of(id)
		check(d.get("from", "") == Skins.signature(id), "%s is stored as they are drawn now (tools/animal_skins.gd)" % id)
		if d.is_empty():
			continue
		for shape: Dictionary in d.shapes:
			check(shape.held[Mesh.ARRAY_INDEX].size() / 3 <= 4600, "%s: at most 4,600 triangles, not %d" % [id, shape.held[Mesh.ARRAY_INDEX].size() / 3])
			check(shape.joints.size() <= Animal.MOST_WITH_FACE + 1, "%s: too many joints, %d" % [id, shape.joints.size() - 1])
		var a := Animal.make(look, id)
		check(a.names.has("lid_l"), "%s has a face" % id)
		for what: String in ["rest", "go", "sleep", "wary"] + a.about.get("acts", []):
			check(a.can(what), "%s can %s" % [id, what])
			a.play(what)
			for i in 60:
				a.step(0.05, 0.02 if what == "go" else 0.0)
			var box := a.box_now()
			check(box.is_finite() and box.size.length() < 6.0 * float(a.about.size), "%s holds together: %s" % [id, what])
		a.free()
	look.free()


func test_who_comes() -> void:
	for place: String in PLACES:
		for light: String in LIGHTS:
			var sim := opening()
			for visit in 12:
				sim.state.visit.number = visit
				var here := Wildlife.about(sim, place, light, "clear", LOTS)
				check(here.size() <= Wildlife.HOW_MANY[place], "%s by %s: not a crowd" % [place, light])
				for each: Dictionary in here:
					check(Wildlife.all()[each.id].where.any(func(w: Dictionary) -> bool: return Wildlife.fits(w, place, light)), "%s belongs at %s by %s" % [each.id, place, light])
					check(each.kind < Wildlife.all()[each.id].kinds.size(), "%s: a colouring there is" % each.id)
	check(Wildlife.about(opening(), "long_sand", "day", "clear", {}).all(func(e: Dictionary) -> bool: return e.spot not in LOTS), "without a perch nobody perches")


## Every ground in the Build tray has somebody who comes for it at any hour, and nobody comes for ground that isn't there.
func test_ground_brings() -> void:
	var sim := opening()
	for ground: String in Groundwork.SURFACES:
		check(Wildlife._data.words.grounds.has(ground) and Wildlife._data.words.short.has(ground), "there are words for %s" % ground)
		for light: String in LIGHTS:
			var who := Wildlife.who_comes_for(sim, ground, light, "clear", [], 3)
			check(not who.is_empty() or ground == "grass" and light == "night", "somebody comes for %s by %s" % [ground, light])
			check(who.is_empty() or Wildlife.all()[who.id].often != "rare", "and not the rare one first")
	for visit in 60:
		sim.state.visit.number = visit
		for each: Dictionary in Wildlife.about(sim, "home", LIGHTS[visit % 4], "clear", LOTS, 4, func(what: String) -> bool: return what == "on:moss"):
			check(each.on in ["", "moss"], "%s doesn't come for %s that isn't there" % [each.id, each.on])
	sim.state.home.items.clear()
	for x in 4:
		sim.state.home.items.append({"id": "ground_sand", "uid": 900 + x, "tile": [x, 2], "turn": 0, "back": {}})
	check(Groundwork.patches(sim).keys() == ["sand"], "four squares together are a patch")
	sim.state.home.items.pop_at(1)
	Groundwork._known_of = []
	check(Groundwork.patches(sim).is_empty(), "and three are not")


func test_nobody_leaves() -> void:
	var sim := opening()
	Wildlife.meet(sim, "quokka", 0, START)
	Wildlife.befriend(sim, "quokka", START)
	Wildlife.meet(sim, "quokka", 1, START + 60.0)
	var kept := Sim.new(content, 5)
	kept.state = JSON.parse_string(JSON.stringify(sim.state))
	check(Wildlife.has_met(kept, "quokka") and Wildlife.is_friendly(kept, "quokka") and Wildlife.kinds_met(kept, "quokka").size() == 2, "who was met is still there after saving")
	check(Wildlife.has_met(kept, "quokka") and Wildlife.about(kept, "grass_shoulder", "day", "clear", LOTS) != null, "and a year away changes nothing")


func test_old_home() -> void:
	var sim := Sim.new(content, 5)
	sim.state = JSON.parse_string(FileAccess.get_file_as_string("res://tests/home_20261222.json"))
	sim.state.erase("wildlife")
	check(Wildlife.met(sim).is_empty(), "an older home has met nobody yet")
	check(not Wildlife.about(sim, "long_sand", "day", "clear", LOTS).is_empty(), "and somebody comes")
	Wildlife.meet(sim, "gull", 0, START)
	check(Wildlife.has_met(sim, "gull"), "and can be met")


## Two short visits a day, going round the places at whatever time it is.
func test_a_month() -> void:
	var sim := opening()
	var found := []
	var garden := content.plants.keys()  # Something new grows up at home every other day, the quick ones first.
	garden.sort_custom(func(a: String, b: String) -> bool: return content.plants[a].grow_hours < content.plants[b].grow_hours)
	for day in 30:
		if day % 2 == 0:
			sim._event("grown", garden[day / 2], START + day * DAY)
		for half in 2:
			sim.state.visit.number = day * 2 + half
			var place: String = PLACES[randi() % 6]
			var here := Wildlife.about(sim, place, LIGHTS[randi() % 4], "clear", LOTS)
			Wildlife.landed(sim, here)
			for each: Dictionary in here:
				if randf() < 0.6:
					Wildlife.meet(sim, each.id, each.kind, START + day * DAY)
		found.append(Wildlife.met(sim).size())
	print("Met after 1, 3, 7, 14 and 30 days: ", [0, 2, 6, 13, 29].map(func(d: int) -> int: return found[d]))
	check(found[2] >= 4, "several are met in the first days, though the beaches are quiet then")
	check(found[29] >= found[13] + 4, "and there is still somebody new after two weeks")
