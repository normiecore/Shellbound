extends RefCounted
## Things to sit and lie on. See FurnitureModels for what these constants mean.

const HEIGHT := {"log_stool": 0.48, "floor_cushion": 0.30}
const SEATS := {
	"log_stool": [[Vector3(0, 0.23, 0.10), 0.0, "sit"]],
	"floor_cushion": [[Vector3(0, 0.00, 0.02), 0.0, "floor"]],
}
const UNDER := {"log_stool": [0.44, 0.44, 0.82], "floor_cushion": [0.52, 0.50, 0.75]}
const PAINT := {"floor_cushion": HomeKit.CORAL}
const MATTER := {"log_stool": "wood", "floor_cushion": "cloth"}


## A round sawn off a washed-up trunk, bark on the outside and rings on top.
static func _log_stool(m: MeshKit) -> void:
	var bark := Color("7f624c")
	var cut := Color("e0c79c")
	m.part(1, "set")
	m.surf(26, 12, func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var ridge := 1.0 + 0.030 * sin(a * 7.0 + 1.0) + 0.018 * sin(a * 13.0)
		if v < 0.62:  # The bark, a little wider at its foot.
			var t := v / 0.62
			var r := (0.325 - 0.040 * t + 0.03 * pow(1.0 - t, 4.0)) * ridge
			return Vector3(cos(a) * r, 0.44 * t, sin(a) * r)
		var k := 1.0 - (v - 0.62) / 0.38
		return Vector3(cos(a) * 0.285 * k * lerpf(1.0, ridge, k), 0.44 + 0.022 * (1.0 - pow(k, 6.0)), sin(a) * 0.285 * k * lerpf(1.0, ridge, k)),
		func(u: float, v: float, p: Vector3) -> Color:
			if v < 0.60:
				return m.vary(bark.lerp(Color("5f4838"), 0.5 + 0.5 * sin(u * TAU * 13.0)), 0.03)
			var ring := 0.5 + 0.5 * sin(Vector2(p.x - 0.02, p.z).length() * 95.0)
			return cut.lerp(Color("c39b67"), 0.55 * ring), true)
	m.part(2, "hang")  # Where a branch was, and some moss on the damp side.
	m.ball(Vector3(-0.29, 0.20, 0.12), Vector3(0.05, 0.06, 0.06), Color("c9a77a"), 8, 5)
	for i in 5:
		m.ball(Vector3(0.24 + 0.05 * sin(i * 2.0), 0.05 + 0.035 * i, 0.17 - 0.05 * i), Vector3(0.055, 0.03, 0.055), m.vary(Color("7f9a5a"), 0.05), 7, 4, 0.12)


## A big stuffed cushion for the ground, piped round the edge and buttoned in the middle.
static func _floor_cushion(m: MeshKit) -> void:
	m.part(1, "shape")
	HomeKit.cushion(m, Vector3.ZERO, Vector3(0.82, 0.24, 0.78), HomeKit.CORAL, HomeKit.CREAM)
	m.part(2, "hang")
	m.ball(Vector3(0, 0.228, 0), Vector3(0.045, 0.022, 0.045), HomeKit.CREAM, 9, 5)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:  # A tassel at each corner.
		var at := Vector3(s.x * 0.345, 0.11, s.y * 0.325)
		m.ball(at, 0.028, HomeKit.GOLD, 7, 5)
		m.tube([at, at + Vector3(s.x * 0.05, -0.045, s.y * 0.05), at + Vector3(s.x * 0.07, -0.095, s.y * 0.07)], [0.016, 0.024, 0.030], HomeKit.GOLD, 7, 3)
