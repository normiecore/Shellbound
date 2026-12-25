class_name NeighbourBook
extends CrabBook
## Everybody the player has met, under the place where they usually are, and a page for each with the last thing they told.
## What there is comes from core/known.gd. Laid out like the crab book, whose pictures and buttons it uses.

const SIDE := 74.0


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _said() -> Dictionary:
	return play.game.words.known


# --- Pictures -----------------------------------------------------------------------------------------------------


func _job_of(one: Dictionary) -> Dictionary:
	return {"kind": one.kind, "id": one.id}


func _set_out(holder: Node3D, job: Variant) -> void:
	if not job is Dictionary:
		super(holder, job)
	elif job.kind == "folk":
		var p := FolkModels.make(_look, job.id)
		holder.add_child(p)
		p.step(0.1, false)
		_fit(p, AABB(Vector3(-0.4, -0.05, -0.3), Vector3(0.8, 2.05, 0.6)))
	elif job.id in Residents.LINE:
		var c := CreatureModels.crablet(_look, job.id)
		holder.add_child(c)
		_fit(c, AABB(Vector3(-0.28, 0, -0.2), Vector3(0.56, 0.45, 0.4)))
	else:
		var id: String = job.id if Animal.exists(job.id) else Named.about(job.id).animal
		if Animal.exists(id):
			var a := Animal.make(_look, id)
			a.play("rest")
			a.step(0.6)
			holder.add_child(a)
			_fit(a, a.box_now())


## Standing in the middle of the picture, as large as fits.
func _fit(who: Node3D, box: AABB) -> void:
	var by := 0.98 / maxf(box.size.length() * 0.80, 0.01)
	who.basis = Basis(Vector3.UP, 0.35).scaled(Vector3.ONE * by)
	who.position = Vector3(0, 0.40, 0) - who.basis * box.get_center()


# --- Everybody ----------------------------------------------------------------------------------------------------


func show_kinds() -> void:
	_clear()
	var list := _scroll()
	if play.game.satchel.shelf().size() < 2:  # Otherwise it stands along the top, among the books.
		list.add_child(_words(_said().title, 28))
	var everybody := Known.all(play.game.sim)
	var pictures := _paint(everybody.map(_job_of))
	for place: String in _order(everybody):
		var first := true
		for i in everybody.size():
			if everybody[i].place != place:
				continue
			if first:
				list.add_child(_words(_title(place), 18, THREAD, false))
				first = false
			list.add_child(_row(everybody[i], pictures[i]))
	_column.add_child(_answer("Close", play.close_book))


## Where we are comes first, then who is with us, then along the coast.
func _order(everybody: Array) -> Array:
	var out := [_here(), Known.ABOARD, Known.HOME] if _here() != "" else [Known.ABOARD, Known.HOME]
	for place: String in play.game.content.places.keys() + everybody.map(func(o: Dictionary) -> String: return o.place):
		if place not in out and place != "":
			out.append(place)
	return out + [""]


func _here() -> String:
	var sim: Sim = play.game.sim
	return "" if sim.is_walking() else (sim.here() if sim.ashore else str(sim.state.crab.place))


func _title(place: String) -> String:
	match place:
		"": return _said().about
		Known.HOME: return _said().home
		Known.ABOARD: return _said().aboard
	var called: String = play.game.content.name_of(place)
	return play.game.words.mind.here.format({"place": called}) if place == _here() else called


func _row(one: Dictionary, texture: Texture2D) -> Control:
	var whole := MarginContainer.new()
	whole.mouse_filter = Control.MOUSE_FILTER_PASS
	var b := _answer("", show_one.bind(one))
	b.set_meta("says", one.name)
	whole.add_child(b)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	whole.add_child(row)
	var p := _picture(texture, SIDE)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(p)
	var both := VBoxContainer.new()
	both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.alignment = BoxContainer.ALIGNMENT_CENTER
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	both.add_theme_constant_override("separation", -2)
	both.add_child(_words(one.name, 21, CREAM, false))
	if one.asks != "":
		both.add_child(_words(one.asks, 16, Cloth.SOFT, false))
	row.add_child(both)
	for c: Control in [p] + both.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return whole


# --- One of them --------------------------------------------------------------------------------------------------


func show_one(one: Dictionary) -> void:
	_clear()
	var body := _body()
	body.add_child(_large(_job_of(one), 240))
	body.add_child(_words(one.name, 30))
	body.add_child(_words(_title(one.place), 17, THREAD))
	if not one.said.is_empty():
		body.add_child(_words(_said().last if one.at > 0.0 else _said().first, 16, Color(CREAM, 0.72)))
	var speaker: String = one.name
	for text: String in one.said:
		var line := Known.line(play.game.sim, one, text.format({"crab": play.game.crab_name()}))
		if line.who == "":
			body.add_child(_words(line.words, 17, Color(CREAM, 0.80)))
			continue
		body.add_child(_words(line.words if line.who == speaker else "%s: %s" % [line.who, line.words], 19))
		speaker = line.who
	if one.asks != "":
		body.add_child(_words(_said().asks.format({"what": one.asks}), 17, THREAD))
	_fill()
	if play.game.content.places.has(one.place):
		var way: Dictionary = play.game.hopes.way_to({"pin": "", "place": one.place, "steps": []})
		if way.answer != "" and not (play.game.sim.ashore and one.place == _here()):
			var go := _answer(way.answer, way.go)
			Tray.dress(go, true)
			_column.add_child(go)
	_column.add_child(_answer("Back", show_kinds))
