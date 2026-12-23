class_name CupScenes
extends RefCounted
## What can be in the cup. Each is one small class below: what it is made of, how it lives, and how it answers a finger.
## None of them can be won, caught, startled away or finished. Measures are in tenths of a metre, from the middle of the
## water's surface, and every one of them faces +z.

## Who is found where and when. Sheltered water is by a beach. Open water is off the cliffs, and wherever the crab walks.
const ALL := {
	"shrimps": [Shrimps, "shelter", "dawn day dusk"],
	"fish": [Fish, "shelter", "dawn day"],
	"hermit": [Hermit, "shelter", "dawn day dusk"],
	"seahorse": [SeaHorse, "shelter", "dawn day dusk"],
	"octopus": [Octopus, "both", "day dusk night"],
	"sky": [OnlySky, "both", "dawn day dusk"],
	"school": [School, "open", "dawn day dusk"],
	"whale": [Whale, "open", "dawn day dusk"],
	"storm": [Storm, "open", "day dusk night"],
	"jelly": [Jelly, "both", "dawn dusk night"],
	"boat": [Boat, "both", "dusk night"],
	"moon": [Moon, "both", "night"],
	"plankton": [Plankton, "both", "night"],
	"turtle": [Turtle, "both", "dawn day dusk"],
	"dragon": [Dragon, "shelter", "dawn day dusk"],
	"nautilus": [Nautilus, "both", "dawn dusk night"],
	"village": [Village, "both", "dusk night"],
	"home": [TinyHome, "both", "dawn day dusk night"],
}
const SELDOM := ["octopus", "seahorse", "whale", "turtle", "dragon"]
const RARE := ["home", "nautilus", "village"]
## How often one of the seldom and one of the rare ones comes, for those who take their time and for those who were quick.
const SLOW := [0.17, 0.04]
const QUICK := [0.48, 0.13]
const DRY := 6  ## After this many everyday ones a seldom one comes by itself.
const OPEN := ["grass_shoulder", "sounding_caves", "sea"]
const ROOM := 1.55  ## How far from the middle anything swims.


static func kind(id: String) -> int:
	return 2 if id in RARE else int(id in SELDOM)


## Who can come here at this hour, of one kind: 0 everyday, 1 seldom, 2 rare.
static func about(place: String, light: String, of: int) -> Array:
	var here := "open" if place in OPEN else "shelter"
	return ALL.keys().filter(func(id: String) -> bool: return kind(id) == of and ALL[id][1] in [here, "both"] and light in (ALL[id][2] as String).split(" "))


## Which one is in it this time. `quick` is for a cup drawn up just as somebody pulled at it. Those who were seen
## longest ago are likeliest, and nobody comes twice running. The very first is always one of the seldom ones.
static func choose(place: String, light: String, seen: Array, quick := false) -> String:
	var odds: Array = QUICK if quick else SLOW
	var luck := randf()
	var of := 2 if luck < odds[1] else int(luck < odds[1] + odds[0])
	var lately := seen.slice(-DRY)
	if seen.is_empty() or lately.size() == DRY and lately.all(func(id: String) -> bool: return kind(id) == 0):
		of = maxi(of, 1) if seen.size() else 1
	var last: String = seen[-1] if seen.size() else ""
	var fit := about(place, light, of).filter(func(id: String) -> bool: return id != last)
	if fit.is_empty():
		fit = about(place, light, 0).filter(func(id: String) -> bool: return id != last)
	fit.shuffle()
	fit.sort_custom(func(a: String, b: String) -> bool: return seen.rfind(a) < seen.rfind(b))
	return fit.slice(0, maxi(1, ceili(fit.size() * 0.5))).pick_random()


static func make(id: String, cup: Node) -> Tiny:
	var one: Tiny = (ALL[id][0] as GDScript).new()
	one.cup = cup
	one.build()
	return one


## The height of the waves of a storm, from -1 to 1 or so. The same sum is in look/shaders/cup_water.gdshader.
static func swell(p: Vector2, now: float) -> float:
	var along := p.x * 0.42 + p.y * 0.91
	var across := p.x * 0.91 - p.y * 0.42
	var wave := 1.0 - absf(sin(along * 29.0 - now * 1.5 + 0.55 * sin(across * 24.0 + now * 0.6)))
	return (wave * 1.45 - 0.62 + 0.26 * sin(across * 33.0 + now * 1.9 + along * 9.0)) * smoothstep(0.19, 0.137, p.length())


class Tiny extends Node3D:
	var cup: Node  ## The pastime, for its look, its rings and its sounds.
	var finger := Vector3.INF  ## On the water, or INF.
	var pressed := false  ## Only in the frame in which it came down.
	var held := 0.0  ## Seconds it has been down.
	var time := 0.0
	var ends := 0.0

	func build() -> void:
		pass

	func live(_dt: float) -> void:
		pass

	func add(id: String, to: Node3D = self, at := Vector3.ZERO, shadow := false) -> MeshInstance3D:
		return cup.game.look.put_mesh(SeaCupModels.piece(id), to, at, shadow)

	func bed(id: String) -> void:
		cup.game.look.put_mesh(SeaCupModels.bed(id), self, Vector3.ZERO, false)

	func water(what: Dictionary) -> void:
		for key: String in what:
			cup.water.set_shader_parameter(key, what[key])

	func ring(at: Vector3, strength := 1.0) -> void:
		cup.ring(at, strength)

	func touching() -> bool:
		return finger != Vector3.INF

	func gap(at: Vector3) -> float:
		return Vector2(finger.x - at.x, finger.z - at.z).length() if touching() else 99.0

	static func flat(v: Vector3) -> Vector3:
		return Vector3(v.x, 0, v.z)

	static func inside(v: Vector3, room := ROOM) -> Vector3:
		var f := flat(v).limit_length(room)
		return Vector3(f.x, v.y, f.z)

	static func near(rate: float, dt: float) -> float:
		return 1.0 - exp(-rate * dt)

	## Turns a thing towards where it is going, never faster than it could swim round.
	static func face(node: Node3D, way: Vector3, rate: float, dt: float) -> void:
		if flat(way).length() > 0.001:
			node.rotation.y = lerp_angle(node.rotation.y, atan2(way.x, way.z), near(rate, dt))


# --- By the shore -----------------------------------------------------------------------------------------------------


## Two of them on the sand. They hop out of a finger's way, right out of the water, and then come to see what it was.
class Shrimps extends Tiny:
	var all: Array = []

	func build() -> void:
		bed("sand")
		water({"tint": Vector3(0.20, 0.62, 0.62), "cover": 0.13})
		for i in 2:
			var body := add("shrimp", self, Vector3(-0.35 + i * 0.75, -0.42, 0.15 - i * 0.35))
			body.scale = Vector3.ONE * (1.55 - 0.22 * i)
			body.rotation.y = 0.9 - i * 2.2
			all.append({"node": body, "from": body.position, "to": body.position, "t": 9.0, "wait": 1.0 + i, "goal": body.position})

	func live(dt: float) -> void:
		for i in 2:
			var s: Dictionary = all[i]
			var node: Node3D = s.node
			s.t += dt
			if s.t < 0.62:
				var k: float = s.t / 0.62
				var p: Vector3 = s.from.lerp(s.to, k)
				var up := sin(k * PI) * 0.95
				node.position = Vector3(p.x, -0.42 + up, p.z)
				node.rotation.x = lerpf(-0.75, 0.6, k)
				for edge: float in [0.18, 0.82]:  # Out through the surface and in again.
					if k >= edge and k - dt / 0.62 < edge:
						ring(node.position, 0.9)
						cup.wet(0.35, 1.5 + 0.2 * i)
				continue
			node.rotation.x = lerp_angle(node.rotation.x, 0.0, near(9.0, dt))
			var away := gap(node.position)
			if away < 0.55 and s.t > 0.95:
				var way := flat(node.position - finger).normalized()
				if way == Vector3.ZERO:
					way = Vector3(cos(time), 0, sin(time))
				way = way.rotated(Vector3.UP, randf_range(-0.7, 0.7))
				var to := inside(node.position + way * randf_range(0.8, 1.15), 1.05)
				if flat(to - node.position).length() < 0.6:  # Against the wall, so over the finger and past it.
					to = inside(node.position - way * 1.3, 1.05)
				var there: Vector3 = all[1 - i].to if all[1 - i].t < 0.62 else all[1 - i].node.position
				if flat(to - there).length() < 0.7:  # Not down on top of the other one.
					to = inside(there + flat(to - there).normalized().rotated(Vector3.UP, 0.5) * 0.95, 1.05)
				s.from = node.position
				s.to = to
				s.goal = to
				s.t = 0.0
				s.wait = randf_range(1.2, 2.5)
				node.rotation.y = atan2(way.x, way.z)
				continue
			s.wait -= dt
			if s.wait <= 0.0:
				s.wait = randf_range(1.8, 4.5)
				s.goal = inside(node.position + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), 1.0)
				var other: Node3D = all[1 - i].node
				if flat(s.goal - other.position).length() < 0.6:
					s.goal = inside(node.position + flat(node.position - other.position).normalized() * 0.4, 1.0)
			var goal: Vector3 = s.goal
			if touching() and held > 0.8:  # A finger that keeps still is worth a look, from a little way off.
				goal = inside(finger + flat(node.position - finger).normalized() * 0.78, 1.05)
			var step: Vector3 = goal - node.position
			step.y = 0.0
			var go := step.limit_length(0.42 * dt)
			node.position += go
			var apart := flat(node.position - all[1 - i].node.position)
			if apart.length() < 0.62:
				node.position = inside(node.position + apart.normalized() * 0.5 * dt, 1.05)
			node.position.y = -0.42 + 0.018 * sin(time * 11.0 + i) * minf(step.length() * 5.0, 1.0)
			face(node, finger - node.position if touching() else step, 4.0 if step.length() > 0.05 or touching() else 0.0, dt)


## Orange and curious. It follows a finger all round the cup and nibbles at it when it stops.
class Fish extends Tiny:
	var body := Node3D.new()
	var tail: Node3D
	var speed := Vector3.ZERO
	var bite := 0.0

	func build() -> void:
		bed("reef")
		water({"tint": Vector3(0.16, 0.55, 0.60), "cover": 0.16})
		add_child(body)
		add("fish", body)
		tail = add("fish_tail", body, Vector3(0, 0.0, -0.31))
		body.position = Vector3(0.6, -0.26, 0.3)
		body.scale = Vector3.ONE * 1.85

	func live(dt: float) -> void:
		var goal := Vector3(sin(time * 0.42) * 0.95, -0.30 + 0.08 * sin(time * 0.9), cos(time * 0.31 + 1.0) * 0.85)
		var pace := 0.75
		if touching():
			var back := flat(body.position - finger).normalized()
			bite += dt
			goal = finger + back * (0.42 - 0.12 * maxf(0.0, sin(bite * 7.0)) * float(held > 0.6))
			goal.y = -0.17
			pace = 2.6
			if held > 0.6 and gap(body.position) < 0.5 and fmod(bite, 0.9) < dt:
				ring(finger, 0.35)
				cup.wet(0.10, 2.2)
		var want := (inside(goal, 1.25) - body.position) * 2.4
		speed = speed.lerp(want.limit_length(pace), near(4.0, dt))
		body.position = inside(body.position + speed * dt, 1.3)
		face(body, finger - body.position if gap(body.position) < 0.6 else speed, 6.0, dt)
		var go := clampf(speed.length(), 0.25, 2.6)
		ends += dt * (5.0 + go * 7.0)
		tail.rotation.y = sin(ends) * (0.35 + 0.22 * minf(go, 1.0))
		body.get_child(0).rotation.y = -sin(ends + 0.4) * 0.10
		body.rotation.x = clampf(-speed.y * 0.6, -0.4, 0.4)


## The size of a pea. It looks up at whatever is looking down, and goes indoors when it is touched.
class Hermit extends Tiny:
	var body := Node3D.new()
	var crab: Node3D
	var shy := 0.0
	var out := 1.0
	var goal := Vector3(0.2, -0.60, 0.25)
	var wait := 2.0

	func build() -> void:
		bed("sand")
		water({"tint": Vector3(0.20, 0.62, 0.62), "cover": 0.12})
		add_child(body)
		body.position = Vector3(-0.3, -0.60, 0.1)
		body.scale = Vector3.ONE * 1.8
		add("pea_shell", body)
		crab = add("pea_crab", body)

	func live(dt: float) -> void:
		if gap(body.position) < 0.42:
			if shy <= 0.0:
				ring(finger, 0.5)
				cup.game.sound.effect("tap", 1.7, 0.35)
			shy = 1.6
		shy = maxf(0.0, shy - dt)
		out = move_toward(out, float(shy <= 0.0), dt * (5.0 if shy > 0.0 else 0.8))
		var k := smoothstep(0.0, 1.0, out)
		crab.position = Vector3(0, 0.02 + 0.02 * k, lerpf(-0.16, 0.13, k))
		crab.scale = Vector3.ONE * lerpf(0.72, 1.0, k)
		crab.visible = out > 0.02
		body.position.y = -0.60 - 0.02 * (1.0 - k)
		wait -= dt
		if wait <= 0.0:
			wait = randf_range(3.0, 6.0)
			goal = inside(Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.4, 0.8)), 0.85)
		var step := flat(goal - body.position)
		var walks := step.length() > 0.05 and out > 0.9 and not touching()
		if walks:
			body.position += step.normalized() * 0.22 * dt
			body.rotation.z = 0.05 * sin(time * 12.0)
			face(body, step, 2.5, dt)
		else:  # Up at you, or up at the finger.
			var to: Vector3 = (finger if touching() else cup.eye()) - body.position
			face(body, to, 3.0 * k, dt)
			body.rotation.z = lerpf(body.rotation.z, 0.0, near(6.0, dt))
		crab.rotation.x = lerpf(crab.rotation.x, -0.42 * k if not walks else 0.0, near(4.0, dt))
		crab.rotation.z = 0.10 * sin(time * 0.8) * k


## It has hold of a weed with its tail, and looks round it to see who that is.
class SeaHorse extends Tiny:
	var weed: Node3D
	var body := Node3D.new()
	var turn := 0.5
	var hide_ := 0.0
	var up := 0.0

	func build() -> void:
		bed("reef")
		water({"tint": Vector3(0.16, 0.55, 0.58), "cover": 0.12})
		weed = add("weed", self, Vector3(0.05, 0.42, -0.30))
		add_child(body)
		var horse := add("seahorse", body, Vector3(0, 0.30, -0.27))
		horse.scale = Vector3.ONE * 1.75
		body.position = Vector3(0.05, -0.32, -0.30)

	func live(dt: float) -> void:
		var close := gap(body.position)
		hide_ = move_toward(hide_, 1.0 if close < 0.75 else 0.0, dt * (1.6 if close < 0.75 else 0.5))
		var at_you: Vector3 = cup.eye()
		var yaw := atan2(at_you.x, at_you.z)
		if touching():
			yaw = atan2(finger.x - body.position.x, finger.z - body.position.z)
		var k := smoothstep(0.0, 1.0, hide_)
		turn = lerp_angle(turn, yaw + 0.55 * sin(time * 0.35) * (1.0 - k) + 2.5 * k, near(2.0, dt))
		up = lerpf(up, 0.10 * sin(time * 0.6) - 0.22 * k, near(2.0, dt))
		body.rotation = Vector3(-0.10 + 0.05 * sin(time * 1.1), turn, 0.09 * sin(time * 0.7))
		body.position.y = -0.24 + up
		weed.rotation = Vector3(0.05 * sin(time * 0.8), 0, 0.07 * sin(time * 0.7 + 0.5))
		if touching() and held < dt * 1.5:
			ring(finger, 0.7)


## Holding on to the wall of the cup, and before long no different from it.
class Octopus extends Tiny:
	var body := Node3D.new()
	var skin: ShaderMaterial
	var paint := 0.0  ## 0 is its own colour, 1 is the colour of the cup.
	var to := 0.0
	var wait := 5.0
	var spot := Vector3.ZERO
	var breath := 0.0

	func build() -> void:
		bed("clear")
		water({"tint": Vector3(0.14, 0.50, 0.55), "cover": 0.12})
		add_child(body)
		skin = cup.octopus_skin()
		var flesh := MeshInstance3D.new()
		flesh.mesh = SeaCupModels.piece("octopus")
		flesh.material_override = skin
		flesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(flesh)
		cup.game.look.put_mesh(SeaCupModels.octopus_eyes(), body, Vector3.ZERO, false)
		body.position = Vector3(0.12, -0.44, -0.10)
		body.scale = Vector3.ONE * 1.45

	func live(dt: float) -> void:
		if touching() and gap(body.position) < 0.95:
			if pressed:
				spot = body.global_transform.affine_inverse() * (global_transform * Vector3(finger.x, body.position.y + 0.4, finger.z))
				to = 1.0 - to
				wait = 9.0
				ring(finger, 0.7)
				cup.wet(0.2, 0.9)
		wait -= dt
		if wait <= 0.0:
			wait = randf_range(7.0, 11.0)
			spot = Vector3(randf_range(-0.6, 0.6), 0.1, 0.5)
			to = 1.0 - to
		paint = move_toward(paint, to, dt / 1.5)
		skin.set_shader_parameter("spot", spot)
		skin.set_shader_parameter("reach", smoothstep(0.0, 1.0, paint) * 1.75)
		skin.set_shader_parameter("own", Vector3(0.80, 0.30, 0.20))
		breath = 0.5 + 0.5 * sin(time * 1.5)
		body.scale = Vector3(1.45 + 0.05 * breath, 1.45 + 0.10 * (1.0 - breath), 1.45 + 0.05 * breath)
		var look: Vector3 = finger - body.position if touching() else cup.eye()
		face(body, look, 1.6, dt)
		body.rotation.z = 0.06 * sin(time * 0.6)
		body.position.y = -0.44 + 0.03 * sin(time * 0.75)


# --- Nothing but water ------------------------------------------------------------------------------------------------


## Only sea, and the sky in it, with a cloud or two going over. A finger breaks it, and it comes together again.
class OnlySky extends Tiny:
	var broken := 0.0

	func build() -> void:
		bed("deep")
		water({"tint": Vector3(0.12, 0.42, 0.52), "cover": 0.3, "sky": 1.0})

	func live(dt: float) -> void:
		broken = lerpf(broken, float(touching()), near(5.0 if touching() else 0.7, dt))
		water({"broken": broken})
		if pressed:
			ring(finger, 1.0)


## The moon is in the cup. Touch it and it goes to pieces. Leave it, and it gathers itself.
class Moon extends Tiny:
	var broken := 0.0

	func build() -> void:
		bed("night")
		water({"tint": Vector3(0.05, 0.12, 0.30), "cover": 0.5, "moon": 1.0})

	func live(dt: float) -> void:
		broken = lerpf(broken, float(touching()), near(6.0 if touching() else 0.55, dt))
		water({"broken": broken})
		if pressed:
			ring(finger, 1.0)
			cup.note([0, 4, 7].pick_random() + 24, 0.18)


## Dark, until it is stirred.
class Plankton extends Tiny:
	var note := 0.0

	func build() -> void:
		bed("night")
		water({"tint": Vector3(0.01, 0.05, 0.12), "cover": 0.9, "sparks": 1.0})

	func live(dt: float) -> void:
		note -= dt
		if touching():
			cup.stir(finger)
			if note <= 0.0:
				note = randf_range(0.5, 0.9)
				cup.note([12, 14, 16, 19, 21, 24].pick_random() + 12, 0.10)


# --- Out at sea -------------------------------------------------------------------------------------------------------


## A dozen small silver fish that part round a finger and close again behind it.
class School extends Tiny:
	const COUNT := 16
	var many := MultiMeshInstance3D.new()
	var at: Array[Vector3] = []
	var go: Array[Vector3] = []
	var yaw: Array[float] = []

	func build() -> void:
		bed("deep")
		water({"tint": Vector3(0.10, 0.42, 0.55), "cover": 0.18})
		many.multimesh = MultiMesh.new()
		many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		many.multimesh.mesh = SeaCupModels.piece("silver")
		many.multimesh.instance_count = COUNT
		many.material_override = cup.game.look.paint
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(many)
		for i in COUNT:
			var a := i * 2.4
			at.append(Vector3(cos(a), 0, sin(a)) * (0.25 + 0.05 * i))
			go.append(Vector3.ZERO)
			yaw.append(0.0)

	func live(dt: float) -> void:
		var lead := Vector3(sin(time * 0.55) * 0.75, 0, sin(time * 0.83 + 1.0) * 0.62)
		var heading := Vector3(cos(time * 0.55) * 0.42, 0, cos(time * 0.83 + 1.0) * 0.52)
		for i in COUNT:
			var a := i * 2.4
			var own := Vector3(cos(a), 0, sin(a)) * 0.135 * sqrt(i + 0.6) * 1.5
			var want := (inside(lead + own, 1.32) - at[i]) * 1.9 + heading * 0.6
			if touching():
				var off := flat(at[i] - finger)
				want += off.normalized() * 6.5 * smoothstep(0.85, 0.15, off.length())
			for j in COUNT:
				if j != i:
					var off := at[i] - at[j]
					if off.length_squared() < 0.06:
						want += off.normalized() * 0.5
			go[i] = go[i].lerp(want.limit_length(2.6), near(6.0, dt))
			at[i] = inside(at[i] + go[i] * dt, 1.38)
			yaw[i] = lerp_angle(yaw[i], atan2(go[i].x, go[i].z), near(9.0, dt))
			var deep := -0.24 - 0.05 * (i % 4) + 0.03 * sin(time + i)
			var wag := 0.16 * sin(time * (9.0 + go[i].length() * 5.0) + i)
			many.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw[i] + wag).scaled(Vector3.ONE * (1.65 + 0.12 * (i % 3))), at[i] + Vector3(0, deep, 0)))


## As long as a bean. It comes up, blows, and goes down again to think about it.
class Whale extends Tiny:
	var body := Node3D.new()
	var tail: Node3D
	var spout: Node3D
	var way := 0.0
	var blow := 9.0
	var round_ := 0.0
	var deep := -0.35
	var wait := 1.8

	func build() -> void:
		bed("deep")
		water({"tint": Vector3(0.08, 0.38, 0.52), "cover": 0.22})
		add_child(body)
		add("whale", body)
		tail = add("whale_tail", body, Vector3(0, 0.10, -0.56))
		spout = add("spout", body, Vector3(0, 0.27, 0.17))
		spout.visible = false
		body.scale = Vector3.ONE * 1.5

	func live(dt: float) -> void:
		blow += dt
		wait -= dt
		if pressed and blow > 1.6:
			wait = 0.0
		if wait <= 0.0 and blow > 1.0:
			blow = 0.0
			wait = randf_range(6.0, 9.0)
		# Up a moment before it blows, and down some seconds after.
		deep = lerpf(deep, -0.03 if wait < 1.3 or blow < 2.6 else -0.36, near(1.8 if blow > 0.3 else 5.0, dt))
		round_ += dt * 0.30
		var goal := Vector3(cos(round_) * 0.72, 0, sin(round_) * 0.62)
		if touching() and held > 0.5:
			goal = inside(finger, 0.8)
		var step := flat(goal - body.position)
		face(body, step, 1.1, dt)
		var ahead := Vector3(sin(body.rotation.y), 0, cos(body.rotation.y))
		body.position = inside(body.position + ahead * dt * clampf(step.length(), 0.12, 0.42), 0.95)
		body.position.y = deep + 0.02 * sin(time * 1.3)
		body.rotation.x = clampf((-0.18 - deep) * -0.35, -0.12, 0.12) + 0.03 * sin(time * 1.3)
		ends += dt * 2.4
		tail.rotation.x = 0.34 * sin(ends)
		var k := clampf(blow / 0.95, 0.0, 1.0)
		spout.visible = k < 1.0
		if spout.visible:
			spout.scale = Vector3(0.45 + k * 0.85, sin(minf(k * 1.25, 1.0) * PI * 0.62) * 1.25 * (1.0 - smoothstep(0.72, 1.0, k)) + 0.02, 0.45 + k * 0.85)
		if blow < dt * 1.01:
			ring(body.position + ahead * 0.2, 1.0)
			cup.wet(0.30, 1.9)
			cup.game.sound.effect("whale", 2.6, 0.13)


## Weather, for one very small ship. A thumb laid on it takes the wind out of it, and after a while it gets up again.
class Storm extends Tiny:
	var ship: Node3D
	var cloud: Node3D
	var wild := 1.0
	var calm := 0.0
	var at := Vector3(0.1, 0, 0.1)
	var far := 0.0

	func build() -> void:
		bed("deep")
		water({"cover": 0.95, "storm": 1.0})
		ship = add("ship", self, at, true)
		ship.scale = Vector3.ONE * 1.75
		cloud = add("cloud", self, Vector3(0.1, 1.35, -1.05), true)
		cloud.scale = Vector3.ONE * 1.3

	func live(dt: float) -> void:
		if touching():
			calm = minf(calm + dt * 1.4, 1.0) if held > 0.25 else calm
		else:
			calm = maxf(0.0, calm - dt / 45.0)
		var want := 1.0 - smoothstep(0.0, 0.7, calm)
		wild = lerpf(wild, want, near(1.8, dt))
		var amount := lerpf(0.10, 1.0, wild)
		water({"storm": amount})
		at += Vector3(cos(time * 0.23), 0, sin(time * 0.31)) * dt * 0.13
		at = inside(at, 0.62)
		var p: Vector2 = Vector2(at.x, at.z) * SeaCupModels.SMALL
		var now: float = cup.now
		var h := CupScenes.swell(p, now) * 0.26 * amount
		var e := 0.018
		var slope := Vector2(CupScenes.swell(p + Vector2(e, 0), now) - CupScenes.swell(p - Vector2(e, 0), now), CupScenes.swell(p + Vector2(0, e), now) - CupScenes.swell(p - Vector2(0, e), now)) * 0.026 * amount / (2.0 * e)
		ship.position = ship.position.lerp(Vector3(at.x, h + 0.02, at.z), near(14.0, dt))
		var heel := Basis(Quaternion(Vector3.UP, Vector3(-slope.x * 1.1, 1.0, -slope.y * 1.1).normalized()))
		far = lerpf(far, 0.5 + 0.35 * sin(time * 0.2), near(1.0, dt))
		ship.basis = (ship.basis.orthonormalized().slerp(heel * Basis(Vector3.UP, far), near(9.0, dt))).scaled(Vector3.ONE * 1.75)
		# The cloud goes off beyond the rim, smaller and smaller, and comes back with the wind.
		var gone := 1.0 - smoothstep(0.05, 0.75, wild)
		cloud.position = Vector3(0.10 + 0.10 * sin(time * 0.4) - 1.9 * gone, 1.35 + 0.05 * sin(time * 0.9) + 0.8 * gone, -1.05 - 1.2 * gone)
		cloud.scale = Vector3.ONE * maxf(0.02, 1.3 - gone * 1.32)
		cloud.visible = gone < 0.97


# --- In the evening ---------------------------------------------------------------------------------------------------


class Jelly extends Tiny:
	var body := Node3D.new()
	var bell: Node3D
	var arms: Node3D
	var beat := 0.0
	var speed := Vector3.ZERO

	func build() -> void:
		bed("night" if cup.game.light_now() == "night" else "deep")
		water({"tint": Vector3(0.10, 0.32, 0.50), "cover": 0.14})
		add_child(body)
		bell = add("jelly", body)
		arms = add("jelly_arms", body)
		body.position = Vector3(0, -0.45, 0)
		body.scale = Vector3.ONE * 1.4

	func live(dt: float) -> void:
		var before := beat
		beat += dt * (0.42 + 0.35 * float(gap(body.position) < 1.0))
		var t := fmod(beat, 1.0)
		var squeeze := smoothstep(0.0, 0.22, t) * smoothstep(1.0, 0.30, t)
		if int(beat) != int(before):  # Each beat of the bell is one push.
			var way := Vector3(sin(time * 0.5), 0, cos(time * 0.37))
			if touching():
				way = flat(body.position - finger).normalized() * 2.0
			elif flat(body.position).length() > 0.45:
				way = -flat(body.position).normalized()
			speed += way * 0.22 + Vector3(0, 0.34, 0)
		speed *= exp(-dt * 1.3)
		speed.y -= dt * 0.13
		body.position += speed * dt
		body.position = inside(body.position, 0.95)
		body.position.y = clampf(body.position.y, -0.72, -0.40)
		if body.position.y <= -0.72:
			speed.y = maxf(speed.y, 0.0)
		bell.scale = Vector3(1.0 - 0.20 * squeeze, 1.0 + 0.22 * squeeze, 1.0 - 0.20 * squeeze)
		arms.scale = Vector3(1.0 - 0.28 * squeeze, 1.0 + 0.12 * squeeze, 1.0 - 0.28 * squeeze)
		body.rotation = Vector3(-0.55 + clampf(speed.z * 0.7, -0.35, 0.35), body.rotation.y + dt * 0.08, clampf(-speed.x * 0.7, -0.35, 0.35))
		if pressed:
			ring(finger, 0.7)


## A folded letter with a light in it. Rings push it along.
class Boat extends Tiny:
	var body := Node3D.new()
	var light: Node3D
	var speed := Vector3(0.05, 0, 0.03)
	var spin := 0.1
	var rock := 0.0
	var heel := Vector3.ZERO

	func build() -> void:
		bed("night" if cup.game.light_now() == "night" else "deep")
		water({"tint": Vector3(0.10, 0.28, 0.46), "cover": 0.42})
		add_child(body)
		add("boat", body)
		light = add("boat_light", body, Vector3(0, 0.56, 0.37))
		body.scale = Vector3.ONE * 1.35
		body.rotation.y = 0.8

	func live(dt: float) -> void:
		if touching():
			var off := flat(body.position - finger)
			if pressed:
				ring(finger, 1.0)
				rock = 1.0
			var push := smoothstep(1.7, 0.2, off.length())
			speed += off.normalized() * push * dt * 1.5
			spin += dt * push * 0.9 * signf(off.x * cos(body.rotation.y) - off.z * sin(body.rotation.y))
		speed *= exp(-dt * 0.75)
		spin *= exp(-dt * 0.8)
		speed += Vector3(sin(time * 0.21), 0, cos(time * 0.17)) * dt * 0.05
		rock = maxf(0.0, rock - dt * 0.35)
		body.position += speed * dt
		if flat(body.position).length() > 0.92:  # It touches the wall and turns.
			var out := flat(body.position).normalized()
			if speed.dot(out) > 0.08:
				cup.game.sound.effect("clay", 1.9, 0.12)
				spin += 0.5
			speed -= out * speed.dot(out) * 1.4
			body.position = inside(body.position, 0.92)
		body.position.y = 0.03 + 0.03 * sin(time * 1.6)
		body.rotation.y += (spin + 0.05) * dt
		heel = Vector3(0.05 * sin(time * 1.3) + 0.22 * rock * sin(time * 6.0), 0, 0.06 * sin(time * 1.7 + 1.0) + 0.28 * rock * sin(time * 5.2))
		body.rotation.x = heel.x
		body.rotation.z = heel.z
		var shines: float = clampf(cup.game.look.night + 0.65, 0.0, 1.0) * (0.92 + 0.08 * sin(time * 7.0) * sin(time * 3.1))
		water({"lamp": Vector3(body.position.x, body.position.z, 0) * SeaCupModels.SMALL + Vector3(0, 0, shines)})


# --- Now and then -----------------------------------------------------------------------------------------------------


## New to all this. It comes up to breathe, goes round whatever is put in its way, and rows as if the cup were the sea.
class Turtle extends Tiny:
	var body := Node3D.new()
	var oars: Array[Node3D] = []
	var way := 0.6
	var row := 0.0
	var breath := 4.0
	var eager := 0.0

	func build() -> void:
		bed("clear")
		water({"tint": Vector3(0.13, 0.50, 0.55), "cover": 0.12})
		add_child(body)
		add("turtle", body, Vector3.ZERO, true)
		for s: float in [1.0, -1.0]:
			var oar := add("turtle_oar", body, Vector3(s * 0.24, -0.02, 0.22))
			oar.scale.x = s
			oars.append(oar)
		body.scale = Vector3.ONE * 1.35
		body.position = Vector3(0.4, -0.42, 0)

	func live(dt: float) -> void:
		breath -= dt
		if breath < -2.6:
			breath = randf_range(7.0, 11.0)
		var up := smoothstep(0.0, -0.9, breath) * smoothstep(-2.6, -1.8, breath)
		if breath < -1.0 and breath + dt >= -1.0:
			ring(body.position + basis_way() * 0.5, 0.8)
			cup.wet(0.16, 1.7)
		eager = lerpf(eager, float(touching()), near(2.0, dt))
		var middle := finger if touching() else Vector3.ZERO  # Round the finger, close by, or round the cup.
		var off := flat(body.position - middle)
		var wide := lerpf(0.78, 0.62, eager)
		var round := Vector3(off.z, 0, -off.x).normalized()
		var want := round + off.normalized() * clampf((wide - off.length()) * 2.5, -1.2, 1.2)
		if flat(body.position).length() > 0.95:
			want -= flat(body.position).normalized() * 2.0
		way = lerp_angle(way, atan2(want.x, want.z), near(2.2, dt))
		var speed := (0.30 + 0.22 * eager) * (1.0 - 0.55 * up)
		row += dt * (2.6 + 2.4 * eager) * (1.0 - 0.5 * up)
		body.position = inside(body.position + basis_way() * speed * dt * (0.8 + 0.5 * maxf(0.0, sin(row))), 1.02)
		body.position.y = lerpf(-0.42, -0.10, up) + 0.03 * sin(row)
		body.rotation = Vector3(-0.30 * up + 0.05 * sin(row), way, 0.10 * sin(time * 0.8))
		for i in 2:
			var s := 1.0 if i == 0 else -1.0
			oars[i].rotation = Vector3(0.25 * cos(row), -s * 0.45 * sin(row), -s * (0.12 + 0.55 * sin(row + 0.8)))

	func basis_way() -> Vector3:
		return Vector3(sin(way), 0, cos(way))


## More leaf than fish. It drifts with the weed, and it is only when it looks round that anyone sees which is which.
class Dragon extends Tiny:
	var body := Node3D.new()
	var weed: Node3D
	var turn := 1.2
	var still := 0.0
	var at := Vector3(0.0, -0.42, 0.12)

	func build() -> void:
		bed("reef")
		water({"tint": Vector3(0.15, 0.54, 0.52), "cover": 0.12})
		weed = add("weed", self, Vector3(-0.15, 0.34, -0.55))
		add_child(body)
		add("dragon", body)
		body.scale = Vector3.ONE * 1.42
		body.position = at

	func live(dt: float) -> void:
		var close := gap(body.position) < 1.0
		still = move_toward(still, float(close), dt * (1.4 if close else 0.35))
		var k := smoothstep(0.0, 1.0, still)
		var wave := sin(time * 0.75)
		at = at.lerp(Vector3(0.24 * sin(time * 0.23), 0, 0.14 + 0.16 * cos(time * 0.19)) if not touching() else flat(finger) * 0.35, near(0.6, dt))
		body.position = Vector3(at.x, -0.40 + 0.05 * sin(time * 0.9) * (1.0 - 0.7 * k), at.z)
		var yaw := 1.35 + 0.5 * sin(time * 0.17)
		if k > 0.1:  # It comes round to face whoever that is.
			yaw = lerp_angle(yaw, atan2(finger.x - at.x, finger.z - at.z) if touching() and gap(at) > 0.2 else 0.5, k)
		turn = lerp_angle(turn, yaw, near(1.4, dt))
		body.rotation = Vector3(0.05 * sin(time * 1.1), turn, 0.12 * wave * (1.0 - 0.6 * k))
		weed.rotation = Vector3(0.05 * sin(time * 0.8), 0, 0.10 * wave)
		if pressed:
			ring(finger, 0.7)


# --- And once in a long while -----------------------------------------------------------------------------------------


## The crab they live on, and the garden on its back, and somebody in a yellow coat. When it is touched, it gets darker
## here for a moment, as if somebody had looked in.
class TinyHome extends Tiny:
	var body := Node3D.new()
	var legs: Node3D
	var dark := 9.0

	func build() -> void:
		bed("clear")
		water({"tint": Vector3(0.14, 0.46, 0.55), "cover": 0.42})
		add_child(body)
		add("home_crab", body, Vector3.ZERO, true)
		legs = add("home_legs", body)
		body.scale = Vector3.ONE * 1.55
		body.position = Vector3(0, 0.02, -0.05)
		body.rotation.y = -0.35

	func live(dt: float) -> void:
		dark += dt
		if pressed and gap(body.position) < 1.2 and dark > 4.0:
			dark = 0.0
			ring(finger, 0.8)
			cup.game.sound.effect("rumble", 1.4, 0.16)
		var ducks := smoothstep(0.1, 0.6, dark) * smoothstep(3.4, 2.4, dark)
		cup.dim = 0.62 * smoothstep(0.25, 1.1, dark) * smoothstep(3.2, 2.0, dark)
		var walks := 1.0 - ducks
		ends += dt * walks
		body.position = Vector3(0.10 * sin(ends * 0.25), 0.03 + 0.018 * sin(ends * 2.6) - 0.12 * ducks, -0.05 + 0.08 * cos(ends * 0.2))
		body.rotation = Vector3(0.02 * sin(ends * 1.3), -0.62 + 0.22 * sin(ends * 0.16), 0.025 * sin(ends * 1.3 + 1.0))
		legs.rotation.y = 0.07 * sin(ends * 2.6)
		legs.rotation.z = 0.05 * sin(ends * 1.3)
		if fmod(ends, 2.4) < dt and walks > 0.9:
			ring(body.position + Vector3(0.9 * (1.0 if fmod(ends, 4.8) < 2.4 else -1.0), 0, 0.2), 0.35)


## Older than fish. There is a lamp for every room of its shell, and a touch lights them one after another.
class Nautilus extends Tiny:
	const LAMPS := 7
	const TUNE := [12, 16, 19, 21, 24, 28, 31]
	var body := Node3D.new()
	var arms: Node3D
	var lamps: Array[Node3D] = []
	var lit := 0.0
	var to := 0.0
	var speed := Vector3.ZERO
	var turn := 0.9

	func build() -> void:
		bed("night")
		water({"tint": Vector3(0.06, 0.20, 0.36), "cover": 0.16})
		add_child(body)
		add("nautilus", body)
		arms = add("nautilus_arms", body, Vector3(0, -0.262, 0.10))
		for i in LAMPS:
			lamps.append(add("nautilus_lamp", body, SeaCupModels.lamp_of_nautilus(i)))
		body.scale = Vector3.ONE * 1.95
		body.position = Vector3(0, -0.55, 0)

	func live(dt: float) -> void:
		if pressed:
			ring(finger, 0.8)
			if gap(body.position) < 1.0:
				to = 0.0 if to > 0.5 else 1.0
		var before := lit
		lit = move_toward(lit, to * LAMPS, dt * 4.0)
		if to > 0.5 and int(before) < int(lit):
			cup.note(TUNE[mini(int(before), LAMPS - 1)], 0.16)
		for i in LAMPS:
			var on := clampf(lit - i, 0.0, 1.0)
			lamps[i].scale = Vector3.ONE * lerpf(0.35, 1.0, on) * (1.0 + 0.06 * on * sin(time * 2.0 + i))
			lamps[i].visible = on > 0.02
		if touching():
			speed += flat(body.position - finger).normalized() * dt * 0.10
		speed += Vector3(sin(time * 0.31), 0, cos(time * 0.24)) * dt * 0.035
		speed *= exp(-dt * 0.8)
		body.position += speed * dt
		body.position = inside(body.position, 0.55)
		body.position.y = -0.55 + 0.05 * sin(time * 0.7)
		turn = lerp_angle(turn, 1.05 + 0.45 * sin(time * 0.21), near(1.0, dt))
		body.basis = Basis(Vector3.RIGHT, -0.62) * Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.09 * sin(time * 0.7 + 0.5)) * Basis.from_scale(Vector3.ONE * 1.95)  # Leaning back, so its side can be seen from above.
		arms.rotation = Vector3(0.06 * sin(time * 1.3), 0.08 * sin(time * 0.9), 0)
		arms.scale = Vector3(1, 1, 0.94 + 0.08 * sin(time * 1.6))


## A street at the bottom of a cup. Somebody is in: put a finger over it and the lamps are lit, house by house.
class Village extends Tiny:
	const HOUSES := 5
	const FLOOR := -1.08
	const BIG := 1.28
	var lights: Array[Node3D] = []
	var bell := 0.0
	var next := 0.0
	var on := 1
	var fish: Node3D

	func build() -> void:
		bed("night")
		water({"tint": Vector3(0.06, 0.22, 0.38), "cover": 0.14})
		add("village", self, Vector3(0, FLOOR, 0), true)
		for i in HOUSES:
			lights.append(add("village_light%d" % i, self, Vector3(0, FLOOR, 0)))
			lights[i].visible = i == 0
		for each: Node3D in get_children():
			if is_equal_approx(each.position.y, FLOOR):
				each.scale = Vector3.ONE * BIG
		fish = add("silver", self)
		fish.scale = Vector3.ONE * 1.1

	func live(dt: float) -> void:
		next -= dt
		if pressed:
			ring(finger, 0.8)
		if touching() and next <= 0.0 and on < HOUSES:
			next = 0.55
			lights[on].visible = true
			on += 1
			cup.note([12, 16, 19, 24][on - 2], 0.14)
		elif not touching() and held > 0.0 and on == HOUSES and bell <= 0.0:
			bell = 24.0  # Later, with nobody touching it, they go to bed again.
		if bell > 0.0:
			bell -= dt
			if bell <= 0.0:
				on = 1
				held = 0.0
				for i in range(1, HOUSES):
					lights[i].visible = false
		for i in HOUSES:
			lights[i].position.y = FLOOR + 0.002 * sin(time * 3.0 + i)
		# Above the roofs, where birds would be.
		var a := time * 0.32
		fish.position = Vector3(sin(a) * 0.85, -0.38 + 0.06 * sin(time * 0.5), cos(a) * 0.70)
		fish.rotation.y = a + PI * 0.5 + 0.12 * sin(time * 8.0)
