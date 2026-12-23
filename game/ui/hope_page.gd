class_name HopePage
extends CrabBook
## Three things at most to look forward to. Touching one keeps it in mind and goes back to the garden.


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func show_kinds() -> void:
	_clear()
	var sim: Sim = play.game.sim
	var said: Dictionary = play.game.words.hopes
	_column.add_child(_words(said.title, 30))
	var list := _scroll()
	list.add_theme_constant_override("separation", 16)
	list.add_child(_words(said.about, 18, Color(CREAM, 0.85)))
	var offers := Hopes.offers(sim)
	var pictures := _paint(offers.map(_drawn))
	for i in offers.size():
		list.add_child(_line_of(offers[i], pictures[i]))
	if sim.state.hope != "":
		_column.add_child(_answer(said.let_go, func() -> void:
			Hopes.pick(sim, "")
			show_kinds()))
	_column.add_child(_answer("Close", play.close_book))


func _drawn(hope: String) -> Array:
	var id := Hopes.id_of(hope)
	match Hopes.kind_of(hope):
		"crab": return _job(id, "little", 0, "shell")
		"build":
			var size: Vector2i = play.game.content.size_of(id, 0)
			return [ObjectModels.get_mesh(id), 0.98 / maxf(maxf(size.x, size.y), ObjectModels.height(id))]
	return [CupModels.shelf_cup("#e0a52e", 0), 2.7]


func _line_of(hope: String, texture: Texture2D) -> Control:
	var said: Dictionary = play.game.words.hopes
	var kind := Hopes.kind_of(hope)
	var id := Hopes.id_of(hope)
	var chosen: bool = play.game.sim.state.hope == hope
	var line: String
	match kind:
		"crab": line = hint(play.rules.kinds[id])
		"build": line = said.build_line.format({"thing": play.game.content.name_of(id).to_lower()})
		"favour": line = Hopes.favour(play.game.sim, id).get("line", "")
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	var p := _picture(texture, 104, kind == "crab")
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(p)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for l: Label in [_words(said.chosen if chosen else said[kind], 17, THREAD, false), _words(line, 20, CREAM, false)]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(l)
	row.add_child(both)
	# The whole line can be touched, however tall its words make it.
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_PASS
	whole.add_child(_answer("", func() -> void:
		Hopes.pick(play.game.sim, hope)
		play.close_book()))
	whole.add_child(row)
	return whole
