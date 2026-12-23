class_name TidePage
extends CrabBook
## What the tide has brought so far, and the letters. It never says what has not come yet: all of it comes round again.
## Laid out like the crab book, whose pictures and buttons it uses.

const PICTURES := {"dolphins": "dolphin", "flying_fish": "fish", "paper_boats": "boat", "jellyfish": "bell", "falling_stars": "star", "rainbow": "bow", "butterflies": "butterfly"}
const LIFTS := {"dolphins": 0.42, "flying_fish": 0.42, "paper_boats": 0.22, "rainbow": 0.10, "starfish": 0.34, "footprints": 0.34, "kite": 0.16, "sea_glass": 0.30, "hatchlings": 0.28, "bottle": 0.16,
	"boot": 0.06, "crate": 0.10, "butterflies": 0.10, "shell_hat": 0.12}  ## Flat things and things that fly don't stand on the ground of their picture.


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _said() -> Dictionary:
	return play.game.words.tides


func _heading(here: String) -> void:
	var tabs := HBoxContainer.new()
	var all := [["kinds", "The tide", show_kinds]]
	if int(Tides.of(play.game.sim).letters) > 0:
		all.append(["mine", _said().letters_title, show_mine])
	for t: Array in all:
		var b := _answer(t[1], t[2], 23 if Paper.text < 1.3 else 20)
		if t[0] == here:
			b.add_theme_color_override("font_color", CREAM)
			b.add_theme_color_override("font_hover_color", CREAM)
		else:
			b.modulate.a = 0.62
		tabs.add_child(b)
	_column.add_child(tabs)


func _tide_job(id: String) -> Array:
	if id == "pelican":
		return ["pelican", 0.62, 0.0]
	var which: String = PICTURES.get(id, id)
	return [TideModels.other(which) if PICTURES.has(id) else TideModels.find(id), 0.94 / TideModels.width(which), LIFTS.get(id, 0.0)]


func _model(job: Variant, view: SubViewport) -> Node3D:
	if not job[0] is String:
		var thing := super(job, view)
		(thing.get_child(0) as Node3D).position.y = job[2]
		if job[0] in [TideModels.other("dolphin"), TideModels.other("fish")]:  # From the side.
			(thing.get_child(0) as Node3D).rotation.y = 1.5
		return thing
	var node := Node3D.new()
	view.add_child(node)
	var bird := TideModels.pelican(_look)
	bird.get_node("ground").free()
	node.add_child(bird)
	bird.scale = Vector3.ONE * job[1]
	bird.rotation.y = 0.9
	return node


func show_kinds() -> void:
	_clear()
	_heading("kinds")
	var ids := Tides.met(play.game.sim)
	var list := _scroll()
	list.add_child(_words(_said().book[0 if not ids.is_empty() else 1], 18, Color(CREAM, 0.85)))
	var pictures := _paint(ids.map(_tide_job))
	for i in ids.size():
		list.add_child(_line_of(ids[i], pictures[i]))
	_column.add_child(_answer("Close", play.close_book))


func _line_of(id: String, texture: Texture2D) -> Control:
	var b := _answer("", show_one.bind(id))
	b.custom_minimum_size = Vector2(0, 50 + 26 * Paper.text)
	var inside := HBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 10)
	b.add_child(inside)
	var p := _picture(texture, 74)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var l := _words(Tides.all()[id].name, 20, CREAM, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(l)
	return b


func show_one(id: String) -> void:
	_clear()
	var body := _body()
	var t := Tides.of(play.game.sim)
	var times := int(t.times.get(id, 1))
	body.add_child(_large(_tide_job(id), 280))
	body.add_child(_words(Tides.all()[id].name, 30))
	if id not in ["crate", "boot"]:  # What was in those was only for that day.
		body.add_child(_words(_said()[id].first[0], 19))
	var count: String = "" if times < 2 else (" and once more, on %s" if times == 2 else " and " + str(times - 1) + " times more, the last on %s") % _date(t.last_utc[id])
	body.add_child(_words("Came on %s%s." % [_date(t.seen_utc[id]), count], 16, Color(CREAM, 0.8)))
	_fill()
	_column.add_child(_answer("Back", show_kinds))


## The letters, in the order they came.
func show_mine() -> void:
	_clear()
	_heading("mine")
	var list := _scroll()
	var letters: Array = _said().letters
	for i in mini(int(Tides.of(play.game.sim).letters), letters.size()):
		var l := _words(letters[i], 20, CREAM, false)
		if i > 0:
			var gap := Control.new()
			gap.custom_minimum_size.y = 8
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			list.add_child(gap)
		list.add_child(l)
		var answer := Tides.answer_to(play.game.sim, i)
		if not answer.is_empty():
			var crab := {"crab": play.game.crab_name()}
			list.add_child(_words("You wrote: " + answer[0].format(crab), 17, Color(CREAM, 0.8), false))
			if i + 1 < int(Tides.of(play.game.sim).letters):  # The answer has come.
				list.add_child(_words(answer[1].format(crab) + " P.", 20, CREAM, false))
	_column.add_child(_answer("Close", play.close_book))
