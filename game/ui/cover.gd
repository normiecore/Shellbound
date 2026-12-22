class_name Cover
extends CanvasLayer
## The picture shown while the game starts. The phone shows the same one before the game is running, so the three
## (phone, Godot, game) look like one picture that fades into the first scene.

var _picture := TextureRect.new()
var _up := true


func _init() -> void:
	layer = 20
	_picture.texture = load("res://cover/cover.png")
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)


func lift() -> void:
	_up = false


func put_back() -> void:
	_up = true
	visible = true
	_picture.modulate.a = 1.0


func _process(dt: float) -> void:
	if _up or not visible:
		return
	_picture.modulate.a = move_toward(_picture.modulate.a, 0.0, minf(dt, 0.05) * 1.1)  # The first frames can be long ones.
	visible = _picture.modulate.a > 0.0
