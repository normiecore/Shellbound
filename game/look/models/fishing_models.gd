class_name FishingModels
extends RefCounted
## What goes along to fish with: the rod off its foot, held in two hands, a small float and a small bucket. In metres.

const TIP := Vector3(0, 0.34, 1.95)  ## Of the rod, from where the front hand holds it. It points along +z.
const RIM := 0.165  ## How wide the bucket is at its water,
const DEEP := 0.20  ## and how high that stands.
const TALL := 0.27

static var _made := {}


static func _keep(id: String, draw: Callable) -> ArrayMesh:
	if not _made.has(id):
		var m := MeshKit.new(hash(id) % 1000)
		draw.call(m)
		_made[id] = m.mesh()
	return _made[id]


static func rod() -> ArrayMesh:
	return _keep("rod", func(m: MeshKit) -> void:
		var line := [Vector3(0, -0.10, -0.42), Vector3(0, 0, 0), Vector3(0, 0.15, 0.75), Vector3(0, 0.29, 1.45), TIP]
		m.tube(line, [0.027, 0.025, 0.019, 0.013, 0.008], func(u: float, v: float, _p: Vector3) -> Color:
			var ring := absf(fposmod(v * 9.0, 1.0) - 0.5)
			return SeaCupModels.BAMBOO.lerp(Color("8f9a55"), 0.35 + 0.35 * sin(v * 9.0 + u * 3.0)).lerp(Color("7a5a35"), smoothstep(0.42, 0.47, ring)), 8, 30)
		m.tube([Vector3(0, -0.075, -0.32), Vector3(0, 0.02, 0.10)], [0.034, 0.032], SeaCupModels.CORD, 8, 3)  # Cord wound round the grip.
		for z: float in [-0.32, 0.10]:
			m.ball(Vector3(0, 0.02 if z > 0.0 else -0.075, z), Vector3(0.037, 0.037, 0.016), SeaCupModels.BRICK, 8, 6)
		m.ball(TIP, Vector3.ONE * 0.016, SeaCupModels.BRICK, 7, 5))


## It sits in the water at 0, half in and half out.
static func float_() -> ArrayMesh:
	return _keep("float", func(m: MeshKit) -> void:
		m.surf(14, 12, func(u: float, v: float) -> Vector3:
			var r := sin(v * PI) * (0.60 + 0.40 * v) * 0.075
			return Vector3(cos(u * TAU) * r, 0.10 - v * 0.17, sin(u * TAU) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return SeaCupModels.BRICK if v < 0.42 else (SeaCupModels.CREAM if v < 0.60 else SeaCupModels.GLAZE), true)
		m.tube([Vector3(0, 0.09, 0), Vector3(0, 0.19, 0)], [0.010, 0.007], SeaCupModels.CREAM, 6, 1))


## Glazed like the cup, with a cream rim, a clay foot and a rope to carry it by.
static func bucket() -> ArrayMesh:
	return _keep("bucket", func(m: MeshKit) -> void:
		var shape := [Vector2(0.0, 0.012), Vector2(0.125, 0.012), Vector2(0.135, 0.0), Vector2(0.143, 0.03), Vector2(0.168, 0.13), Vector2(0.186, 0.235), Vector2(0.196, 0.262), Vector2(0.188, TALL), Vector2(0.174, 0.258), Vector2(0.168, 0.20),
			Vector2(0.140, 0.05), Vector2(0.0, 0.035)]
		m.surf(30, 33, func(u: float, v: float) -> Vector3:
			var p := SeaCupModels._along(shape, v * 11.0)
			var by_hand := 1.0 + 0.010 * sin(u * TAU * 2.0 + 0.6)
			return Vector3(cos(u * TAU) * p.x * by_hand, p.y, sin(u * TAU) * p.x * by_hand),
			func(_u: float, v: float, p: Vector3) -> Color:
				if v < 0.275:
					return Color("dcc09a")
				return SeaCupModels.CREAM if v > 0.5 or p.y > 0.232 else SeaCupModels.GLAZE.lerp(Color("4f8791"), smoothstep(0.16, 0.03, p.y) * 0.5), true)
		for s: float in [-1.0, 1.0]:
			m.ball(Vector3(s * 0.196, 0.215, 0), Vector3(0.022, 0.026, 0.026), SeaCupModels.BRICK, 9, 7)
		m.tube([Vector3(-0.20, 0.22, 0), Vector3(-0.17, 0.35, 0.03), Vector3(0, 0.43, 0.05), Vector3(0.17, 0.35, 0.03), Vector3(0.20, 0.22, 0)], [0.012, 0.012, 0.012, 0.012, 0.012], SeaCupModels.CORD, 6, 16))


static func water() -> ArrayMesh:
	return _keep("water", func(m: MeshKit) -> void:
		m.surf(24, 4, func(u: float, v: float) -> Vector3: return Vector3(cos(u * TAU) * v * RIM, 0, sin(u * TAU) * v * RIM),
			func(_u: float, v: float, _p: Vector3) -> Color: return Color("2f8f98").lerp(Color("8fd3d0"), smoothstep(0.72, 1.0, v) * 0.7), true, false))


## For the satchel: the rod over the bucket.
static func together() -> ArrayMesh:
	return _keep("together", func(m: MeshKit) -> void:
		m.tube([Vector3(-0.62, 0.02, 0.10), Vector3(-0.1, 0.55, 0.12), Vector3(0.45, 1.02, 0.10), Vector3(0.72, 1.12, 0.10)], [0.040, 0.034, 0.024, 0.016], SeaCupModels.BAMBOO, 8, 16)
		m.tube([Vector3(-0.62, 0.02, 0.10), Vector3(-0.36, 0.29, 0.11)], [0.052, 0.050], SeaCupModels.CORD, 8, 2)
		m.tube([Vector3(0.72, 1.12, 0.10), Vector3(0.74, 0.62, 0.12)], [0.008, 0.008], SeaCupModels.CORD, 5, 1)
		m.ball(Vector3(0.74, 0.55, 0.12), Vector3(0.075, 0.085, 0.075), SeaCupModels.BRICK, 12, 9)
		m.surf(24, 8, func(u: float, v: float) -> Vector3:
			var r := lerpf(0.24, 0.33, v)
			return Vector3(0.18 + cos(u * TAU) * r, v * 0.44, -0.12 + sin(u * TAU) * r),
			func(_u: float, v: float, _p: Vector3) -> Color: return SeaCupModels.CREAM if v > 0.84 else (Color("dcc09a") if v < 0.1 else SeaCupModels.GLAZE), true)
		m.surf(24, 1, func(u: float, v: float) -> Vector3: return Vector3(0.18 + cos(u * TAU) * v * 0.30, 0.38, -0.12 + sin(u * TAU) * v * 0.30), Color("2f8f98"), true, false))


## The bucket with water in it and those who are in it, as a node. fill() puts them in, and stir() moves them.
class Bucket extends Node3D:
	var look: Look
	var folk: Array[Animal] = []
	var _t := 0.0

	func _init(with: Look) -> void:
		look = with
		look.put_mesh(FishingModels.bucket(), self)
		look.put_mesh(FishingModels.water(), self, Vector3(0, DEEP, 0), false)

	func fill(fish: Array) -> void:
		for one in folk:
			one.queue_free()
		folk.clear()
		for f: Dictionary in fish:
			if folk.size() < Fishing.ROOM and Fishing.is_fish(f.id):
				var one := Animal.make(look, f.id)
				one.play("go")
				one.scale = Vector3.ONE * clampf(float(f.cm) * 0.006, 0.13, 0.24) / FishKit.UNIT
				add_child(one)
				folk.append(one)
		stir(0.0)

	## Round and round, with their backs just out of the water, so that they can be seen from above.
	func stir(dt: float) -> void:
		_t += dt
		for i in folk.size():
			var a := _t * (0.55 + 0.08 * i) + i * TAU / folk.size()
			folk[i].position = Vector3(cos(a) * 0.088, DEEP + 0.004 * sin(_t * 1.3 + i), sin(a) * 0.088)
			folk[i].rotation.y = atan2(-sin(a), cos(a))
			folk[i].pace = 0.1
			folk[i].step(dt)
