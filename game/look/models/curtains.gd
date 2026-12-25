class_name Curtains
extends RefCounted
## Curtains for the windows in huts and cottages (world/room.gd): a rail that belongs to the wall, and two halves that are
## drawn from their outer edge towards the middle and pushed together to open them.

const OPEN := 0.27  ## How wide a half is when it is pushed aside.
const OVER := 0.12  ## How far they reach past the opening. Whatever hangs beside a window stays clear of that much.
const OUT := 0.135
const CLOTH := {"boards": Color("d9694a"), "shells": Color("f3e3c3"), "cabin": Color("2f7f86")}
const HEM := {"boards": Color("fff3dc"), "shells": Color("e08a6c"), "cabin": Color("e9b949")}
const RAIL := {"boards": Color("b87a48"), "shells": Color("e08a6c"), "cabin": HomeKit.BRASS}


static func rail(m: MeshKit, at: Vector3, size: Vector2, style: String) -> void:
	var y := at.y + size.y * 0.5 + 0.13
	var far := size.x * 0.5 + OVER
	var c: Color = RAIL[style]
	m.tube([Vector3(at.x - far, y, OUT), Vector3(at.x + far, y, OUT)], [0.018, 0.018], c, 8, 1)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(at.x + s * (far + 0.01), y, OUT), Vector3(0.036, 0.036, 0.036), c, 10, 7)
		m.box(Vector3(at.x + s * (far - 0.05), y, OUT * 0.5), Vector3(0.03, 0.03, OUT), c, Vector3.ZERO, 0.003)


## One half, hung from its outer edge at x = 0. It reaches to x = 1, or to x = -1 for the one on the right, and is made as
## wide as it is needed.
static func half(tall: float, style: String, left: bool) -> ArrayMesh:
	return RoomModels._keep("curtain %s %s %s" % [tall, style, left], func(m: MeshKit) -> void:
		var way := 1.0 if left else -1.0
		var cloth: Color = CLOTH[style]
		var hem: Color = HEM[style]
		m.stuff = "cloth"
		for part: Array in [[0.0, 0.11, hem], [0.11, 1.0, cloth]]:
			m.surf(48, 1 if part[1] < 1.0 else 4, func(u: float, v: float) -> Vector3:  # Round by the back again, so that it is seen from both sides.
				var across := 1.0 - absf(1.0 - u * 2.0)
				var up := lerpf(part[0], part[1], v)
				return Vector3(way * across, -tall * (1.0 - up), sin(across * TAU * 4.0) * lerpf(0.026, 0.016, up) + (0.006 if u < 0.5 else -0.006)),
				func(u: float, _v: float, _p: Vector3) -> Color:
					return (part[2] as Color).darkened(0.16 * (0.5 - 0.5 * sin((1.0 - absf(1.0 - u * 2.0)) * TAU * 4.0))), true)
		m.stuff = "")
