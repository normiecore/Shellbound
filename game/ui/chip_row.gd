class_name ChipRow
extends Control
## The kinds of things there are, over rows of things on a page, as they lie along the top of a full satchel (ui/cloth.gd).
## A touch shows one kind, a finger slides the row. It is only there when there is something to look through.

signal chosen

const FEW := 6  ## Up to this many things are seen at a glance.
const NEAR := 10.0

var chips := Chips.new()
var _from := -1
var _far := 0.0


func _init() -> void:
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = Chips.high()
	chips.on = Shelves.ALL


## Every line there is to look through. A kind that has gone gives way to all of them.
func lay(lines: Array) -> void:
	var there := Shelves.there(lines)
	visible = lines.size() > FEW and there.size() > 2
	chips.all = there if visible else []
	if not chips.all.any(func(c: Dictionary) -> bool: return c.id == chips.on):
		chips.on = Shelves.ALL
	queue_redraw()


## Whether a line is of the kind that is chosen.
func shows(line: Dictionary) -> bool:
	return chips.on == Shelves.ALL or Shelves.of(line.kind) == chips.on


func choose(id: String) -> void:
	chips.on = id
	chips.show()
	queue_redraw()


## Where one lies on the screen, once the row has slid to it. For tests.
func middle_of(id: String) -> Vector2:
	var was := chips.on
	choose(id)
	chips.on = was
	return get_global_rect().position + chips.box_of(chips.all.find_custom(func(c: Dictionary) -> bool: return c.id == id)).get_center()


func _draw() -> void:
	chips.box = Rect2(Vector2.ZERO, size)
	chips.draw(self, -1000.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_from = chips.at(event.position)
			_far = 0.0
			chips.held = _from
		else:
			if _from >= 0 and _far < NEAR and _from < chips.all.size():
				choose(chips.all[_from].id)
				chosen.emit()
			_from = -1
			chips.held = -1
		queue_redraw()
	elif event is InputEventScreenDrag:
		_far += absf(event.relative.x)
		if _far >= NEAR:
			chips.held = -1
		chips.by(-event.relative.x)
		queue_redraw()
