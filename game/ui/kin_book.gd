class_name KinBook
extends AnimalBook
## The animal book, opened at those who live with you: each with its name, how it is at the age it is now, what it likes, what
## you made for it and what has happened, with the dates. The rules are in core/kin.gd and the words in data/kin.json.

const MINE := "home"
const LOOKS := {"little": 0.74, "young": 0.88, "grown": 1.0}  ## Beside a grown one, on its picture.

static var _said: Dictionary = Kin.data.page


func _init(from: CrabPlay, safe: Vector2, at := "") -> void:
	if at != "":
		tab = at
	super(from, safe)


func _all_tabs() -> Array:
	return [[MINE, _said.tab]] + TABS


func show_kinds() -> void:
	if tab != MINE:
		super()
		return
	_clear()
	_heading("kinds")
	var list := _scroll()
	var mine := Kin.mine(play.game.sim).filter(func(c: Dictionary) -> bool: return c.met)
	if mine.is_empty():
		list.add_child(_words(_said.nobody, 20))
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.from != "settled" and b.from == "settled" or (a.from == "settled") == (b.from == "settled") and int(a.uid) < int(b.uid))
	var pictures := _paint(mine.map(func(c: Dictionary) -> Array: return _job_of(c)))
	for i in mine.size():
		list.add_child(_line_of(mine[i], pictures[i]))
	_column.add_child(_answer("Close", play.close_book))


func _job_of(c: Dictionary) -> Array:
	return [c.id, Kin.colouring(c), c.age, Wardrobe.on(play.game.sim, Kin.key(c))]


func _set_out(holder: Node3D, job: Variant) -> void:
	if job is Array and job[0] is Mesh:  # Something made on the wheel.
		_look.put_mesh(job[0], holder).scale = Vector3.ONE * job[1]
		return
	var a := _put_in(holder, job[0], job[1])
	if job.size() > 2 and job[2] != "grown":
		a.young = KinPlay.YOUNG[job[2]]
		a.basis = a.basis.scaled_local(Vector3.ONE * lerpf(1.0, LOOKS[job[2]], 0.6))
		a.position *= lerpf(1.0, LOOKS[job[2]], 0.6)
		a.step(0.1)
	if job.size() > 3:
		Outfit.put_on(a, job[3])


func _line_of(c: Dictionary, texture: Texture2D) -> Control:
	var b := _answer("", show_one.bind(int(c.uid)))
	b.custom_minimum_size = Vector2(0, 88)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inside := HBoxContainer.new()
	inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 8)
	b.add_child(inside)
	var p := _picture(texture, 86)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(p)
	var l := _words(_name_of(c) + ("\n" + _what(c) if c.name != "" else ""), 19, CREAM, false)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l.resized.connect(func() -> void: b.custom_minimum_size.y = maxf(88.0, l.get_line_count() * l.get_line_height()))
	inside.add_child(l)
	return b


func _name_of(c: Dictionary) -> String:
	var n := Kin.called(c)
	return n.left(1).to_upper() + n.substr(1)


func _what(c: Dictionary) -> String:
	var called: String = Wildlife.all()[c.id].name
	return called if c.from == "settled" else "%s, %s" % [called, (Kin.data.ages[c.age] as String).to_lower()]


# --- One of them --------------------------------------------------------------------------------------------------


func show_one(uid: int) -> void:
	var c := Kin.by_uid(play.game.sim, uid)
	if c.is_empty():
		show_kinds()
		return
	_clear()
	var body := _scroll()
	var many := Kin.is_many(c)
	var large := _large(_job_of(c), 230)
	body.add_child(large)
	_animal = _turning.get_child(0) as Animal
	_act = 3
	_act_left = 1.6
	large.mouse_filter = Control.MOUSE_FILTER_PASS
	large.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and not e.pressed and is_instance_valid(_animal):
			play.game.sound.effect("tap", 1.0, 0.4)
			_show_act(_act + 1))
	body.add_child(_words(_name_of(c), 30))
	body.add_child(_words(_what(c), 17, THREAD))
	body.add_child(_words((_said.settled if c.from == "settled" else _said.alone).format({"date": _date(c.came_utc)}), 17, Color(CREAM, 0.85)))
	var wish := Kin.wish(play.game.sim, c)
	if _said.wants.has(wish):
		body.add_child(_words(_said.wants[wish], 18))
	if c.knows:
		body.add_child(_words(_said.favourite.format({"gift": Kin.thing_name(play.game.sim, c.favourite)}), 18))
	else:
		body.add_child(_words(_said.unknown_many if many else _said.unknown, 17, Color(CREAM, 0.85)))
	_add_clothes(body, Kin.key(c), c.id)
	if not c.made.is_empty():
		_add_made(body, c)
	_add_days(body, c)
	if not Kin.is_somebody(c):
		_column.add_child(_answer(_said.change_name if c.name != "" else (_said.give_name_many if many else _said.give_name), _ask_name.bind(c)))
	if play.game.shore == null and not play.game.together.away.on():
		_column.add_child(_dress_button(Kin.key(c)))
	_column.add_child(_answer(_said.postcard, func() -> void:
		_postcard(_job_of(c), c.name, _what(c))))
	_column.add_child(_answer(_said.back, show_kinds))


## The bowl and the nest, exactly as they were shaped.
func _add_made(body: Control, c: Dictionary) -> void:
	var what: Array = Kin.HOUSE.keys().filter(func(w: String) -> bool: return c.made.has(w))
	var jobs := what.map(func(w: String) -> Array:
		var mesh := PotteryModels.made(Kin.HOUSE[w], c.made[w])
		var box := mesh.get_aabb().size
		return [mesh, 0.72 / maxf(box.x, box.y)])
	body.add_child(_words(_said.made, 16, THREAD))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for p: Texture2D in _paint(jobs):
		row.add_child(_picture(p, 92))
	body.add_child(row)


func _add_days(body: Control, c: Dictionary) -> void:
	body.add_child(_words(_said.days, 16, THREAD))
	var days: Array = c.moments.duplicate()
	days.reverse()
	for m: Dictionary in days:
		if _said.moments.has(m.what):
			var line: String = _said.moments[m.what].format({"thing": Kin.thing_name(play.game.sim, m.thing)})
			body.add_child(_words("%s, %s" % [line, _date(m.t)], 16, Color(CREAM, 0.85)))


func _ask_name(c: Dictionary) -> void:
	visible = false
	play.game.kin.ask_name(c, func() -> void:
		visible = true
		show_one(int(c.uid)))
