class_name Hud
extends CanvasLayer
## Everything drawn flat over the scene. It asks for things through signals and never changes the game itself.

signal pressed(what: String)

var thumbs := {}  ## Picture of each thing, by ID.
var _root := Control.new()
var _bar := HBoxContainer.new()
var _bag_button: Button
var _make_button: Button
var _home_button: Button
var _look_button: Button
var _settings_button: Button
var _centre_button: Button
var _toast := PanelContainer.new()
var _toast_text: Label
var _toast_left := 0.0
var _tag := PanelContainer.new()
var _tag_text: Label
var _panel: PanelContainer
var _shade := ColorRect.new()
var _pulse: Button
var _time := 0.0
var _safe := Vector2.ZERO  ## Top and bottom space kept clear of the notch and home bar.
var _on_shade := Callable()
var _fps := Paper.label("", 12, Paper.SOFT_INK)  ## Shown in test versions only.


func _ready() -> void:
	layer = 5
	_root.theme = Paper.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_toast_text = Paper.label("", 16)
	_toast_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_text)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_theme_stylebox_override("panel", Paper.box(Color(Paper.PAGE, 0.94), 18, 0, 13))
	_toast.modulate.a = 0.0
	_root.add_child(_toast)

	_tag_text = Paper.label("", 15)
	_tag_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tag.add_child(_tag_text)
	_tag.add_theme_stylebox_override("panel", Paper.box(Color(Paper.PAGE, 0.92), 12, 0, 7))
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.visible = false
	_root.add_child(_tag)

	_bag_button = Paper.button("Bag", pressed.emit.bind("bag"))
	_make_button = Paper.button("Make", pressed.emit.bind("make"))
	_home_button = Paper.button("Back to the crab", pressed.emit.bind("home"))
	_look_button = Paper.button("Look out", pressed.emit.bind("look"))
	_bar.add_theme_constant_override("separation", 10)
	for b: Button in [_bag_button, _make_button, _look_button, _home_button]:
		b.custom_minimum_size.y = 56
		b.add_theme_font_size_override("font_size", 18)
		_bar.add_child(b)
	_look_button.size_flags_stretch_ratio = 0.8
	_root.add_child(_bar)

	_settings_button = Paper.button("...", pressed.emit.bind("settings"))
	_settings_button.custom_minimum_size = Vector2(48, 44)
	_settings_button.modulate.a = 0.75
	_root.add_child(_settings_button)

	_fps.visible = ProjectSettings.get_setting("shellbound/test_version", false)
	_fps.autowrap_mode = TextServer.AUTOWRAP_OFF
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps.add_theme_stylebox_override("normal", Paper.box(Color(Paper.PAGE, 0.6), 8, 0, 4))
	_root.add_child(_fps)

	_centre_button = Paper.button("Centre", pressed.emit.bind("centre"))
	_centre_button.custom_minimum_size = Vector2(74, 44)
	_centre_button.visible = false
	_centre_button.modulate.a = 0.9
	_root.add_child(_centre_button)

	_shade.color = Color(0.1, 0.12, 0.2, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.visible = false
	_shade.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _on_shade.is_valid():
			_on_shade.call())
	_root.add_child(_shade)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	var size := _root.get_viewport_rect().size
	_safe = Vector2(8, 10)
	if OS.has_feature("ios"):
		var screen := Vector2(DisplayServer.window_get_size())
		var safe := DisplayServer.get_display_safe_area()
		_safe = Vector2(maxf(8, safe.position.y / screen.y * size.y), maxf(10, (screen.y - safe.end.y) / screen.y * size.y))
	var width := minf(size.x - 24.0, 460.0)
	_bar.position = Vector2((size.x - width) * 0.5, size.y - 56 - _safe.y - 4)
	_bar.size = Vector2(width, 56)
	_settings_button.position = Vector2(size.x - 60, _safe.y)
	_fps.position = Vector2(12, _safe.y + 6)
	_centre_button.position = Vector2(size.x - 86, _safe.y + 54)
	_place_toast()
	if _panel:
		_place_panel()


func _place_toast() -> void:
	var size := _root.get_viewport_rect().size
	var width := minf(size.x - 40.0, 420.0)
	_toast.custom_minimum_size.x = width
	_toast.size = Vector2(width, 0)
	_toast.reset_size()
	_toast.position = Vector2((size.x - width) * 0.5, size.y - _safe.y - 74 - _toast.size.y)


func _process(dt: float) -> void:
	_time += dt
	if _fps.visible and Engine.get_process_frames() % 30 == 0:
		_fps.text = "%d fps" % Engine.get_frames_per_second()
		_fps.reset_size()
	_toast_left -= dt
	_toast.modulate.a = move_toward(_toast.modulate.a, 1.0 if _toast_left > 0.0 and _panel == null else 0.0, dt * 4.0)
	for b: Button in [_bag_button, _make_button]:
		b.modulate = Color.WHITE.lerp(Color(1.0, 0.86, 0.5), 0.5 + 0.5 * sin(_time * 4.0)) if b == _pulse else Color.WHITE


# --- Always there ---------------------------------------------------------------------------------------------


func show_bar(mode: String) -> void:
	_bar.visible = mode != "none" and _panel == null
	_bag_button.visible = mode in ["home", "shore"]
	_make_button.visible = mode == "home"
	_look_button.visible = mode in ["home", "look"]
	_look_button.text = "Look out" if mode == "home" else "Back to the garden"
	_home_button.visible = mode == "shore"
	_settings_button.visible = mode != "none"
	_bar_mode = mode
	_layout()


var _bar_mode := "none"
var _placing_open := false


func show_centre(on: bool) -> void:
	_centre_button.visible = on and (_panel == null or _placing_open)


func pulse(what: String) -> void:
	_pulse = {"bag": _bag_button, "make": _make_button}.get(what)


func say(text: String, seconds := 0.0) -> void:
	_toast_text.text = text
	_toast_left = seconds if seconds > 0.0 else 2.4 + text.length() * 0.045
	_place_toast()


func toast_text() -> String:
	return _toast_text.text if _toast_left > 0.0 else ""


## A small label pinned to something in the scene.
func tag(text: String, at: Vector2) -> void:
	_tag.visible = text != "" and _panel == null
	if not _tag.visible:
		return
	if _tag_text.text != text:
		_tag_text.text = text
		_tag.reset_size()
	var limit := _root.get_viewport_rect().size
	_tag.position = (at - Vector2(_tag.size.x * 0.5, _tag.size.y)).clamp(Vector2(8, 8), limit - _tag.size - Vector2(8, 90))


func tag_has(at: Vector2) -> bool:
	return _tag.visible and _tag.get_global_rect().grow(6).has_point(at)


# --- Panels ---------------------------------------------------------------------------------------------------


func is_open() -> bool:
	return _panel != null


func close() -> void:
	_placing_open = false
	if _panel:
		_panel.queue_free()
		_panel = null
	_shade.visible = false
	_on_shade = Callable()
	show_bar(_bar_mode)


## Opens a sheet at the bottom of the screen. Tapping outside runs `outside`; without one, the scene stays usable.
func _open(parts: Array, outside := Callable()) -> void:
	close()
	_panel = PanelContainer.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	for part: Control in parts:
		column.add_child(part)
	_panel.add_child(column)
	_on_shade = outside
	_shade.visible = outside.is_valid()
	_root.add_child(_panel)
	_place_panel()
	_place_panel.call_deferred()
	_bar.visible = false
	_tag.visible = false


func _place_panel() -> void:
	if _panel == null:
		return
	var size := _root.get_viewport_rect().size
	var width := minf(size.x - 16.0, 480.0)
	_panel.custom_minimum_size.x = width
	_panel.reset_size()
	_panel.position = Vector2((size.x - width) * 0.5, size.y - _panel.size.y - _safe.y)


func _heading(text: String) -> Control:
	var shut := Paper.button("Close", func() -> void: pressed.emit("close"))
	shut.size_flags_horizontal = Control.SIZE_SHRINK_END
	shut.custom_minimum_size = Vector2(74, 44)
	return Paper.row([Paper.title(text), shut])


func _scroll(inside: Control, tallest := 0.52) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inside)
	var fit := func() -> void:
		s.custom_minimum_size.y = minf(inside.get_combined_minimum_size().y, _root.get_viewport_rect().size.y * tallest)
		_place_panel()
	inside.minimum_size_changed.connect(fit)
	fit.call_deferred()
	return s


func _card(id: String, name_text: String, under: String, enabled: bool, action: Callable) -> Button:
	var b := Paper.button("", action)
	b.custom_minimum_size = Vector2(0, 126)
	b.disabled = not enabled
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.texture = thumbs.get(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	for line: Array in [[name_text, 14, Paper.INK], [under, 13, Paper.SOFT_INK]]:
		var l := Paper.label(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(l)
	b.add_child(column)
	if not enabled:
		column.modulate.a = 0.5
	return b


func _grid(cards: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for c: Control in cards:
		g.add_child(c)
	return g


static func cost_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for m: String in cost:
		parts.append("%d %s" % [int(cost[m]), m])
	return "\n".join(parts)


func open_make(sim: Sim, choose: Callable) -> void:
	var have := PackedStringArray()
	for m: String in ["driftwood", "stone", "fibre"]:
		have.append("%d %s" % [int(sim.state.bag.materials.get(m, 0)), m])
	var ids: Array = sim.content.objects.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(sim.can_make(a)) > int(sim.can_make(b)))
	var cards := ids.map(func(id: String) -> Control:
		return _card(id, sim.content.objects[id].name, cost_text(sim.content.objects[id].cost), sim.can_make(id), choose.bind(id)))
	_open([_heading("Make"), Paper.label("You have " + ", ".join(have) + ".", 15, Paper.SOFT_INK), _scroll(_grid(cards))], pressed.emit.bind("close"))


func open_bag(sim: Sim, words: Dictionary, at_home: bool, choose: Callable) -> void:
	var bag: Dictionary = sim.state.bag
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var section := func(name_text: String, cards: Array) -> void:
		if not cards.is_empty():
			column.add_child(Paper.label(name_text, 15, Paper.SOFT_INK))
			column.add_child(_grid(cards))
	section.call("Seeds" if at_home else "Seeds. These only grow on the crab.", bag.seeds.keys().map(func(id: String) -> Control:
		return _card("seed:" + id, sim.content.name_of(id), "%d to plant" % int(bag.seeds[id]), at_home, choose.bind("seed", id))))
	var stored := {}
	for item: Dictionary in bag.stored_items:
		stored[item.id] = stored.get(item.id, 0) + 1
	section.call("Put away", stored.keys().map(func(id: String) -> Control:
		return _card(id, sim.content.name_of(id), "%d to place" % stored[id], at_home and sim.content.objects.has(id), choose.bind("stored", id))))
	section.call("Picked. The crab likes these.", bag.gifts.keys().map(func(id: String) -> Control:
		return _card("gift:" + id, sim.content.plants.get(id, {}).get("gift", "something").capitalize(), str(int(bag.gifts[id])), at_home, choose.bind("gift", id))))
	for id: String in bag.keepsakes:
		column.add_child(Paper.label(words.keepsakes.get(id, "Something you don't recognise."), 16))
	var have := PackedStringArray()
	for m: String in bag.materials:
		if int(bag.materials[m]) > 0:
			have.append("%d %s" % [int(bag.materials[m]), m])
	column.add_child(Paper.label("Nothing to build with yet." if have.is_empty() else "To build with: " + ", ".join(have) + ".", 15, Paper.SOFT_INK))
	_open([_heading("Bag"), _scroll(column)], pressed.emit.bind("close"))


func open_thing(name_text: String, about: String, history: String, actions: Array) -> void:
	var buttons := actions.map(func(a: Array) -> Control: return Paper.button(a[0], a[1], a.size() > 2))
	var parts := [_heading(name_text), Paper.label(about)]
	if history != "":
		parts.append(Paper.label(history, 15, Paper.SOFT_INK))
	if not buttons.is_empty():
		parts.append(Paper.row(buttons))
	_open(parts, pressed.emit.bind("close"))


func open_placing(text: String, confirm_text: String, fits: bool, can_turn: bool, act: Callable) -> void:
	var place := Paper.button(confirm_text, act.bind("place"), true)
	place.disabled = not fits
	place.size_flags_stretch_ratio = 1.6
	var buttons: Array = [Paper.button("Cancel", act.bind("cancel"))]
	if can_turn:
		buttons.append(Paper.button("Turn", act.bind("turn")))
	buttons.append(place)
	_open([Paper.label(text), Paper.row(buttons)])
	_placing_open = true


func open_crab(name_text: String, mood: String, options: Array) -> void:
	var parts := [_heading(name_text), Paper.label(mood)]
	var row: Array = []
	for o: Array in options:  # Two to a row when both are short enough to fit.
		var b := Paper.button(o[0], o[1], o.size() > 2)
		if not row.is_empty() and (row[0].text.length() > 17 or b.text.length() > 17):
			parts.append(Paper.row(row))
			row = []
		row.append(b)
		if row.size() == 2:
			parts.append(Paper.row(row))
			row = []
	if not row.is_empty():
		parts.append(Paper.row(row))
	_open(parts, pressed.emit.bind("close"))


## One line of talk at a time. Tap anywhere for the next.
func open_talk(who: String, lines: Array, done: Callable) -> void:
	var left := lines.duplicate()  # Changed in place, because the function below only gets a copy of plain values.
	var said := Paper.label(left.pop_front(), 18)
	said.custom_minimum_size.y = 74
	var next := func() -> void:
		if left.is_empty():
			done.call()
		else:
			said.text = left.pop_front()
	var more := Paper.button("Go on", next)
	more.size_flags_horizontal = Control.SIZE_SHRINK_END
	more.custom_minimum_size.x = 96
	_open([Paper.title(who, 21), said, more] if who != "" else [said, more], next)


func open_choice(question: String, options: Array) -> void:
	var parts := [Paper.label(question, 18)]
	for o: Array in options:
		parts.append(Paper.button(o[0], o[1]))
	_open(parts)


func open_naming(names: Array, chosen: Callable) -> void:
	var field := LineEdit.new()
	field.placeholder_text = "Or type a name"
	field.add_theme_color_override("font_placeholder_color", Paper.SOFT_INK)
	field.max_length = 16
	field.custom_minimum_size.y = 50
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pick := func() -> void:
		if field.text.strip_edges() != "":
			chosen.call(field.text.strip_edges())
	field.text_submitted.connect(func(_t: String) -> void: pick.call())
	var ok := Paper.button("Use it", pick, true)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.custom_minimum_size.x = 90
	var suggestions := GridContainer.new()
	suggestions.columns = 3
	suggestions.add_theme_constant_override("h_separation", 8)
	suggestions.add_theme_constant_override("v_separation", 8)
	for n: String in names:
		suggestions.add_child(Paper.button(n, chosen.bind(n)))
	_open([Paper.title("You are on a crab."), Paper.label("It is looking at you. What will you call it?"), suggestions,
		Paper.row([field, ok]), Paper.button("Later", chosen.bind(""))])


func open_settings(version: String, sound_on: bool, stats: String, act: Callable) -> void:
	_open([_heading("Shellbound"), Paper.label(version, 14, Paper.SOFT_INK), Paper.label(stats, 14, Paper.SOFT_INK),
		Paper.button("Sound: on" if sound_on else "Sound: off", act.bind("sound")),
		Paper.label("For testing. These change your saved home.", 14, Paper.SOFT_INK),
		Paper.row([Paper.button("Skip 8 hours", act.bind("skip")), Paper.button("Skip a day", act.bind("day"))]),
		Paper.button("Start again", act.bind("reset"))], pressed.emit.bind("close"))
