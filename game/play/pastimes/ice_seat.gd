extends Pastime
## Sitting beside the seal on the iceberg at night, warm, and looking up. The view goes low and wide, out over the sea, for
## as long as anybody likes. A touch has the ice sing a note back, higher towards the top of the sky.

const NOTES := [0, 2, 4, 7, 9, 12, 14, 16]

var _sat := 0.0


func step(dt: float) -> void:
	if on:
		if game.shore == null or not game.chill.on_ice():
			leave()
		return
	var sits: bool = game.shore != null and game.mode == game.Mode.SHORE and game.person.action == "floor" and game.chill.on_ice() and game.chill.shines()
	_sat = _sat + dt if sits and not game.hud.is_open() and not game.crabs.busy() else 0.0
	if _sat > 5.0 and may_begin(game.shore):
		_sat = -INF  # Once for each time they sit down.
		start()


func began() -> void:
	var yaw: float = game.shore.rotation.y
	look_from = {"at": func() -> Vector3: return game.person.global_position + Vector3(0, 0.9, 0), "yaw": wrapf(PI + 0.35, -PI, PI), "pitch": -0.02, "distance": 5.6, "fov": 58.0, "lift": 1.7, "clear": true}
	game.person.look_at_point(game.person.global_position + Vector3(sin(yaw), 0.9, cos(yaw)) * 6.0, 4.0)


func ended() -> void:
	if game.person.action == "floor":
		game.person.action = ""
	_sat = 0.0


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		var up: float = 1.0 - event.position.y / game.get_viewport().get_visible_rect().size.y
		game.sound.effect("note", 0.5 * pow(2.0, NOTES[clampi(int(up * NOTES.size()), 0, NOTES.size() - 1)] / 12.0), 0.4)
		game.chill.flare()
