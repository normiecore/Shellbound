class_name AnimalBook
extends CrabBook
## The animal book: everybody there is to meet, by where they live, with those not met yet as outlines and a hint. A page of
## its own for each says when it was met, what it does when it is left in peace, where to see it and which colourings came by.
## Laid out like the crab book, whose pictures and buttons it uses.

const TABS := [["land", "Land"], ["shore", "Shore"], ["sea", "Sea"], ["sky", "Sky"], ["small", "Small"]]
const TIMES := {"dawn": "at dawn", "day": "by day", "dusk": "at dusk", "night": "at night"}
const HOW_OFTEN := {"common": "Often about", "sometimes": "Now and then", "rare": "Rarely seen"}
const ACTS := ["habit", "rest", "gentle", "rest"]

static var tab := "land"

var _animal: Animal  ## The one on the large picture.
var _act := 0
var _act_left := 2.2
var _to_draw := []  ## [holder, id, colouring, view]: painted a few at a time, so that a page opens at once.


func _init(from: CrabPlay, safe: Vector2) -> void:
	super(from, "kinds", safe)


func _process(dt: float) -> void:
	super(dt)
	for n in 2:
		if not _to_draw.is_empty():
			_draw_next()
	if is_instance_valid(_animal):
		_act_left -= dt
		if _act_left <= 0.0:
			_show_act(_act + 1)
		_animal.step(dt)


func _clear() -> void:
	super()
	_to_draw.clear()
	_animal = null


func _heading(_here: String) -> void:
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 0)
	for t: Array in TABS:
		var b := _answer(t[1], func() -> void:
			tab = t[0]
			show_kinds(), 21 if Paper.text < 1.2 else 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.x = 0
		if t[0] == tab:
			b.add_theme_color_override("font_color", CREAM)
			b.add_theme_color_override("font_hover_color", CREAM)
		else:
			b.modulate.a = 0.62
		tabs.add_child(b)
	_column.add_child(tabs)


# --- Pictures -----------------------------------------------------------------------------------------------------


func _draw_next() -> void:
	var next: Array = _to_draw.pop_front()
	if not is_instance_valid(next[0]):
		return
	_put_in(next[0], next[1], next[2])
	(next[3] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Stands one in its picture, with its middle where the middle of a crab would be. Long ones are turned to show their length.
func _put_in(holder: Node3D, id: String, kind: int) -> Animal:
	var a := Animal.make(_look, id, kind)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.clock = 1.0
	a._blink = 99.0
	a.play(_still(a))
	a.step(0.6)
	holder.add_child(a)
	var box := a.box_now()
	var size := box.size.length() * 0.80
	var by := 0.98 / maxf(size, 0.01)
	var turn := 1.0 if box.size.z > box.size.x * 2.0 and box.size.z > box.size.y * 1.3 else 0.35
	if box.size.y < maxf(box.size.x, box.size.z) * 0.35 and box.size.x > box.size.z * 0.8:  # Flat ones are looked at from above.
		a.basis = Basis(Vector3.RIGHT, 0.75) * Basis(Vector3.UP, turn)
	else:
		a.basis = Basis(Vector3.UP, turn)
	a.basis = a.basis.scaled_local(Vector3.ONE * by)
	a.position = Vector3(0, 0.40, 0) - a.basis * box.get_center()
	a._blink = 2.0
	return a


static func _still(a: Animal) -> String:
	if a.about.get("only_flies", false):
		return "fly"
	return "swim" if a.about.get("swims", false) or a.about.get("gait", "") == "swim" else "rest"


func _model(job: Variant, view: SubViewport) -> Node3D:
	if job == null or not job[0] is String:
		return super(job, view)
	var node := Node3D.new()
	view.add_child(node)
	if job.size() > 2 and job[2]:  # Straight away.
		_put_in(node, job[0], job[1])
	else:
		_to_draw.append([node, job[0], job[1], view])
	return node


func _show_act(n: int) -> void:
	_act = n % ACTS.size()
	var act: String = ACTS[_act]
	_animal.play(_still(_animal) if act == "rest" else act, true)
	_act_left = {"habit": 6.0, "gentle": 4.2, "rest": 2.6}[act]


# --- Everybody ----------------------------------------------------------------------------------------------------


func show_kinds() -> void:
	_clear()
	_heading("kinds")
	var ids := Wildlife.all().keys().filter(func(id: String) -> bool: return Wildlife.all()[id].tab == tab and Animal.code(id) != null)
	var pictures := _paint(ids.map(func(id: String) -> Array: return [id, _best_kind(id)]))
	var grid := GridContainer.new()
	grid.columns = _across()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 6)
	_scroll().add_child(grid)
	for i in ids.size():
		var met := Wildlife.has_met(play.game.sim, ids[i])
		grid.add_child(_cell(pictures[i], not met, Wildlife.all()[ids[i]].name if met else "", CREAM, show_kind.bind(ids[i])))
	_column.add_child(_answer("Close", play.close_book))


## The colouring to show it in: the rarest one that has been seen.
func _best_kind(id: String) -> int:
	var seen := Wildlife.kinds_met(play.game.sim, id)
	var kinds: Array = Wildlife.all()[id].kinds
	var best := 0
	for i in kinds.size():
		if seen.has(kinds[i].id) and (not seen.has(kinds[best].id) or float(kinds[i].share) < float(kinds[best].share)):
			best = i
	return best


# --- One of them --------------------------------------------------------------------------------------------------


func show_kind(id: String, kind := -1) -> void:
	_clear()
	var body := _body()
	var a: Dictionary = Wildlife.all()[id]
	var sim: Sim = play.game.sim
	var w := Wildlife.of(sim)
	var met := Wildlife.has_met(sim, id)
	kind = kind if kind >= 0 else _best_kind(id)
	var large := _large([id, kind, true], 250 if met else 290, not met)
	body.add_child(large)
	if not met:
		body.add_child(_words("Not met yet", 28))
		body.add_child(_words(HOW_OFTEN[a.often], 17, THREAD))
		body.add_child(_words(a.hint, 19))
		_fill()
		_column.add_child(_answer("Back", show_kinds))
		return
	_animal = _turning.get_child(0) as Animal
	_act = 3
	_act_left = 1.6
	large.mouse_filter = Control.MOUSE_FILTER_STOP
	large.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and is_instance_valid(_animal):
			play.game.sound.effect("tap", 1.0, 0.4)
			_show_act(_act + 1))
	body.add_child(_words(a.name, 30))
	var called: String = a.kinds[kind].name
	body.add_child(_words(called if a.kinds.size() > 1 else HOW_OFTEN[a.often], 17, THREAD))
	body.add_child(_words(a.fact, 18))
	body.add_child(_words(a.habit, 17, Color(CREAM, 0.88)))
	if w.gentle_utc.has(id):
		body.add_child(_words(a.gentle, 17, Color(CREAM, 0.88)))
	body.add_child(_words("%s. %s Met on %s." % [HOW_OFTEN[a.often], _where(a), _date(w.met_utc[id])], 16, Color(CREAM, 0.72)))
	if a.kinds.size() > 1:
		body.add_child(_kinds_row(id, kind))
	_fill()
	_column.add_child(_answer("Send a postcard", func() -> void:
		_postcard([id, kind, true], "", a.name if a.kinds.size() < 2 else "%s: %s" % [a.name, called.to_lower()])))
	_column.add_child(_answer("Back", show_kinds))


## Its colourings, small. One that has been seen can be touched, to see it large.
func _kinds_row(id: String, now: int) -> Control:
	var kinds: Array = Wildlife.all()[id].kinds
	var seen := Wildlife.kinds_met(play.game.sim, id)
	var pictures := _paint(range(kinds.size()).map(func(i: int) -> Array: return [id, i]))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for i in kinds.size():
		var has := seen.has(kinds[i].id)
		var b := _answer("", show_kind.bind(id, i) if has else func() -> void: pass)
		b.custom_minimum_size = Vector2(0, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p := _picture(pictures[i], 62, not has)
		p.set_anchors_preset(Control.PRESET_FULL_RECT)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.modulate.a = 1.0 if i == now or not has else 0.7
		b.add_child(p)
		row.add_child(b)
	return row


## Where and when it is to be seen, in words: "Long Sand and River Mouth, by day and at dusk."
func _where(a: Dictionary) -> String:
	var places := []
	var lights := {}
	for where: Dictionary in a.where:
		var called := "at home" if where.place == "home" else _place(where.place)
		if called not in places:
			places.append(called)
		for light: String in where.get("light", TIMES.keys()):
			lights[light] = true
	if places.is_empty() and a.has("passes"):
		places.append("Out at sea" if a.passes.where == "sea" else "High over the coast")
		for light: String in a.passes.get("light", TIMES.keys()):
			lights[light] = true
	var times := TIMES.keys().filter(func(t: String) -> bool: return lights.has(t))
	var when: String = ", at any time" if times.size() > 3 else ", " + _list(times.map(func(t: String) -> String: return TIMES[t]))
	var text := _list(places) + when + "."
	return text.left(1).to_upper() + text.substr(1)


static func _list(of: Array) -> String:
	return of[0] if of.size() == 1 else ", ".join(of.slice(0, -1)) + " and " + str(of[-1])
