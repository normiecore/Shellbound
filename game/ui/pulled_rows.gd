class_name PulledRows
extends VBoxContainer
## Rows of things on a page or a sheet, which a finger pulls up as high as the player likes, as the satchel does: it comes to
## rest on whole rows (ui/pull.gd), and what doesn't fit slides inside. Along the top lie the kinds of things there are and
## the button that pulls it all the way up, or back down. Whoever holds it lies at the bottom and grows with it.

signal moved  ## It is another height.
signal taken  ## A finger that lay on something is pulling the rows now, so it is no touch any more.

const PULLER := Vector2(Pull.MARK, 34)
const REST := 0.15  ## Seconds after the last slide before the rows come to rest.

var pull := Pull.new()
var slide := ScrollContainer.new()
var still := false  ## No movement by itself (Settings).
var _head := HBoxContainer.new()
var _puller := Control.new()
var _row := 1.0
var _high := -1.0
var _down := 0.0  ## How far the rows were slid a moment ago, and how long they have been there.
var _quiet := 0.0
var _finger := -1
var _from := Vector2.ZERO
var _was := Vector2.ZERO
var _speed := 0.0
var _does := ""  ## What this finger does: "tray", "rows", "mark", or "" while that isn't plain.
var _on_rows := false


## `kinds` is one or more ChipRow, of which one shows at a time. `rows` holds the things.
func _init(kinds: Array, rows: Control) -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_theme_constant_override("separation", 6)
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	var gap := Control.new()  # Keeps the button at the end when there are no kinds.
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.size_flags_stretch_ratio = 0.001
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for each: Control in kinds + [gap, _puller]:
		_head.add_child(each)
	_puller.custom_minimum_size = PULLER
	_puller.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_puller.draw.connect(func() -> void: Pull.mark(_puller, Rect2(Vector2.ZERO, _puller.size), _does == "mark", is_full()))
	add_child(_head)
	slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	slide.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	slide.scroll_deadzone = 12
	slide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slide.add_child(rows)
	add_child(slide)


## `row` is the height of one with the gap under it, `count` how many there are, `low` how many show at first, and `highest`
## the room there is for them.
func fit(row: float, count: int, low: int, highest: float) -> void:
	_row = row
	pull.fit(-8.0, row, count, row * clampi(mini(low, count), 1, maxi(1, floori(highest / row))), highest)  # Under each row there is a gap already.
	_puller.visible = can_pull()
	_lay(0.0)


func can_pull() -> bool:
	return pull.full() > pull.high + Pull.STEP or pull.up


## All the way, so that the button brings it down.
func is_full() -> bool:
	return pull.up and pull.want > 0.9


## How much the button and the kinds take over the rows.
func head() -> float:
	return _head.get_combined_minimum_size().y + get_theme_constant("separation") if _puller.visible or _head.get_children().any(func(c: Control) -> bool: return c is ChipRow and c.visible) else 0.0


func puller_box() -> Rect2:
	return _puller.get_global_rect()


func _lay(dt: float) -> void:
	_head.visible = head() > 0.0
	if absf(pull.high - _high) < 0.01:
		return
	if still or _high < 0.0 or _does == "tray" or absf(pull.high - _high) < 0.5:
		_high = pull.high
	else:  # Another kind may have fewer rows. It gets there without a jump.
		_high = lerpf(_high, pull.high, 1.0 - exp(-dt * 24.0))
	slide.custom_minimum_size.y = _high
	_puller.queue_redraw()
	moved.emit()


func _process(dt: float) -> void:
	if _does != "tray":
		pull.step(dt, still)
	else:
		_speed *= exp(-dt * 6.0)  # A finger that rests before it lets go doesn't throw anything.
	_quiet = _quiet + dt if absf(slide.scroll_vertical - _down) < 1.0 and _finger < 0 else 0.0
	_down = slide.scroll_vertical
	if _quiet > REST and can_pull():
		var most := maxf(0.0, (slide.get_child(0) as Control).size.y - slide.size.y)
		slide.scroll_vertical = roundi(Pull.rest(_down, _row, most, dt, still))
		_down = slide.scroll_vertical
	_lay(dt)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger < 0:
			_press(event)
		elif not event.pressed and event.index == _finger:
			_let_go(event.position)
	elif event is InputEventScreenDrag and event.index == _finger:
		_drag(event.position)
	elif event is InputEventMouse and _does in ["tray", "mark"]:
		get_viewport().set_input_as_handled()


func _press(event: InputEventScreenTouch) -> void:
	_does = ""
	_on_rows = slide.get_global_rect().has_point(event.position)
	if _puller.is_visible_in_tree() and _puller.get_global_rect().grow(5.0).has_point(event.position):
		_does = "mark"
		_puller.queue_redraw()
		get_viewport().set_input_as_handled()
	elif not get_global_rect().grow_individual(0, 26, 0, 0).has_point(event.position):  # The rim over it can be pulled as well.
		return
	_finger = event.index
	_from = event.position
	_was = event.position
	_speed = 0.0


func _drag(at: Vector2) -> void:
	var by := at - _from
	if _does in ["", "mark"] and can_pull():
		# At its lowest, pulling at the things themselves brings it up, because there is more under them.
		var does := Pull.moves(pull.up, _on_rows and pull.up, by, slide.scroll_vertical, _does == "rows")
		if does == "tray":
			_does = "tray"
			_was = at
			_free(self)
			taken.emit()
		elif does != "" and _does == "":
			_does = does
	if _does == "tray":
		var up := _was.y - at.y
		pull.drag(up)
		_speed = lerpf(_speed, up / maxf(get_process_delta_time(), 0.004), 0.4)
		_was = at
		get_viewport().set_input_as_handled()


func _let_go(at: Vector2) -> void:
	if _does == "tray":
		pull.let_go(_speed)
		get_viewport().set_input_as_handled()
	elif _does == "mark":
		get_viewport().set_input_as_handled()
		if _puller.get_global_rect().grow(16.0).has_point(at):
			pull.go(not is_full())
	_finger = -1
	_puller.queue_redraw()
	_forget.call_deferred()  # The same touch comes once more, as a mouse.


func _forget() -> void:
	if _finger < 0:
		_does = ""


## The finger does something else now, such as carrying a thing away.
func leave() -> void:
	_finger = -1
	_does = ""


## Lets go of whatever was being pressed, without it having been touched.
func _free(of: Node) -> void:
	for each: Node in of.get_children():
		if each is BaseButton and each.is_pressed() and not each.disabled:
			each.disabled = true
			each.set_deferred("disabled", false)
		_free(each)
