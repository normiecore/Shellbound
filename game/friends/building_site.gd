class_name BuildingSite
extends Node3D
## Something being built by several people, as far as it has got. The rules are in core/friends.gd.

var site := {}
var _look: Look
var _pieces: Array[MeshInstance3D] = []
var _shown := 0


func build(look: Look, of: Dictionary) -> void:
	_look = look
	site = of
	for piece: Dictionary in ObjectModels.pieces(site.id):
		var node := look.put_mesh(piece.mesh, self)
		node.visible = false
		_pieces.append(node)
	Contact.under(self, Vector2(0.7, 0.5), 0.5)
	# A few sticks lie ready, so there is something to see and touch before anybody starts.
	for i in 3:
		var stick := look.put_mesh(Scenery.pickup("driftwood").mesh(), self, Vector3(-0.35 + 0.35 * i, 0.0, 0.12 * (i % 2)))
		stick.rotation.y = 0.5 * i
		stick.name = "stick%d" % i
	show_done(int(site.done), false)


## How the next piece goes in, which says what hands do.
func how() -> String:
	var at := mini(_shown, _pieces.size() - 1)
	return ObjectModels.pieces(site.id)[at].how if at >= 0 else "lay"


## Pieces are shared out over the steps, so the last step always finishes it.
func show_done(done: int, falling := true) -> void:
	site.done = done
	var want := ceili(_pieces.size() * done / float(site.need))
	for i in range(_shown, want):
		var node := _pieces[i]
		node.visible = true
		if falling:
			node.position = Vector3(0, 0.55, 0)
			node.scale = Vector3.ONE * 0.92
			var t := node.create_tween()
			t.tween_interval(0.07 * (i - _shown))
			t.tween_property(node, "position", Vector3.ZERO, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(node, "scale", Vector3.ONE, 0.24)
	_shown = maxi(_shown, want)
	if done > 0:
		for node in get_children():
			if String(node.name).begins_with("stick"):
				node.visible = false
