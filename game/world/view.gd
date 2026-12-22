class_name View
extends Camera3D
## The camera. Each way of looking has its own angle; moving between them is always a slow glide.

## yaw is measured from the way the crab (or the landing) faces. `lift` aims above the middle, to let more sky in.
const SHOTS := {
	"home": {"yaw": -0.56, "pitch": 0.57, "distance": 26.0, "fov": 45.0, "lift": 1.7},
	"wake": {"yaw": -0.40, "pitch": 0.72, "distance": 15.0, "fov": 40.0, "lift": 0.8},
	"crab": {"yaw": -0.42, "pitch": 0.20, "distance": 27.0, "fov": 40.0, "lift": -2.0},
	"look": {"yaw": -0.72, "pitch": 0.13, "distance": 66.0, "fov": 44.0, "lift": 6.0},
	"whale": {"yaw": -0.56, "pitch": 0.10, "distance": 34.0, "fov": 58.0, "lift": 11.0},
	"shore": {"yaw": PI + 0.22, "pitch": 0.42, "distance": 23.0, "fov": 44.0, "lift": 3.2},
}

var shot := "home"
var orbit := Vector2.ZERO  ## Drag, in radians. Only used when looking out.
var focus_distance := 27.0
var _yaw := 0.0
var _now := {}
var _focus := Vector3.ZERO
var _fresh := true


func cut() -> void:
	_fresh = true


## `base_yaw` is which way the crab or landing faces, `focus` the point to keep in view.
func follow(dt: float, base_yaw: float, focus: Vector3) -> void:
	var want: Dictionary = SHOTS[shot]
	if _fresh:
		_now = want.duplicate()
	var k := 1.0 if _fresh else 1.0 - exp(-dt * 2.2)
	for key: String in want:
		_now[key] = lerp_angle(_now[key], want[key], k) if key == "yaw" else lerpf(_now[key], want[key], k)
	_yaw = base_yaw if _fresh else lerp_angle(_yaw, base_yaw, 1.0 - exp(-dt * 3.0))
	_focus = focus if _fresh else _focus.lerp(focus, 1.0 - exp(-dt * 4.0))
	_fresh = false
	if shot != "look":
		orbit = orbit.lerp(Vector2.ZERO, k)
	# On a wide window, step back a little less so things stay a sensible size.
	fov = _now.fov
	focus_distance = _now.distance
	var yaw: float = _yaw + _now.yaw + orbit.x
	var pitch := clampf(_now.pitch + orbit.y, 0.03, 1.2)
	position = _focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * focus_distance
	position.y = maxf(position.y, 1.2)
	look_at(_focus + Vector3(0, _now.lift, 0))


func settled() -> bool:
	return not _now.is_empty() and absf(_now.distance - SHOTS[shot].distance) < 0.5
