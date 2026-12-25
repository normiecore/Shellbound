extends Pastime
## Sitting beside the seal on the iceberg at night, warm, and looking up. The view goes low and wide, out over the sea, for
## as long as anybody likes. A touch has the ice sing a note back, higher towards the top of the sky.

const NOTES := [0, 2, 4, 7, 9, 12, 14, 16]

var _sat := 0.0
var _turned := 0.0  ## Seconds since the view set off.


func step(dt: float) -> void:
	if on:
		if game.shore == null or not game.chill.on_ice():
			leave()
		_turned += dt
		if _turned < 7.0:
			game.view.pace = 0.6  # Half way round, and nobody asked for it: slowly, so that it makes no one dizzy.
		return
	var sits: bool = game.shore != null and game.mode == game.Mode.SHORE and game.person.action == "floor" and game.chill.on_ice() and game.chill.shines()
	_sat = _sat + dt if sits and not game.hud.is_open() and not game.crabs.busy() else 0.0
	if _sat > 5.0 and may_begin(game.shore):
		_sat = -INF  # Once for each time they sit down.
		start()


func began() -> void:
	_turned = 0.0
	var yaw: float = game.shore.rotation.y
	look_from = {"at": func() -> Vector3: return game.person.global_position + Vector3(0, 0.9, 0), "yaw": wrapf(PI - 0.3, -PI, PI), "pitch": -0.08, "distance": 4.6, "fov": 62.0, "lift": 1.9, "clear": true}
	game.person.look_at_point(game.person.global_position + Vector3(sin(yaw), 0.9, cos(yaw)) * 6.0, 4.0)


func ended() -> void:
	if game.person.action == "floor":
		game.walker.get_up()  # Their seat is lower than the ice they stand on.
	_sat = 0.0


func touched(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		var up: float = 1.0 - event.position.y / game.get_viewport().get_visible_rect().size.y
		game.sound.effect("note", 0.5 * pow(2.0, NOTES[clampi(int(up * NOTES.size()), 0, NOTES.size() - 1)] / 12.0), 0.4)
		game.chill.flare()
