class_name BucketEnds
extends RefCounted
## What the crab has put by over the years, and hands up in its old bucket: one small thing each. None of them does
## anything unless it is touched, and then it always does something. The first is always the chalk.

const ALL := {"chalk": Chalk, "star": Star, "boot": Boot, "barnacles": Barnacles, "bell": Bell, "float": Float, "buckets": Buckets, "fish": Fish}
const FIRST := "chalk"


## Those seen longest ago come first, and never the same twice running.
static func choose(seen: Array) -> String:
	if FIRST not in seen:
		return FIRST
	var fit := ALL.keys().filter(func(id: String) -> bool: return id != seen[-1])
	fit.shuffle()
	fit.sort_custom(func(a: String, b: String) -> bool: return seen.rfind(a) < seen.rfind(b))
	return fit.slice(0, 3).pick_random()


static func make(id: String, owner: Node) -> End:
	var one: End = (ALL[id] as GDScript).new()
	one.it = owner
	one.build()
	return one


class End extends Node3D:
	var it: Node  ## The pastime, for its look and its sounds.
	var time := 0.0
	var since := 99.0  ## Seconds since it was touched,
	var times := 0  ## and how often it has been.

	func build() -> void:
		pass

	func live(_dt: float) -> void:
		pass

	func touch() -> void:
		pass

	func add(piece: String, to: Node3D = self, at := Vector3.ZERO) -> MeshInstance3D:
		return it.game.look.put_mesh(BucketModels.piece(piece), to, at)

	func sound(what: String, pitch := 1.0, loud := 0.5) -> void:
		it.game.sound.effect(what, pitch, loud)

	func note(semitones: int, loud := 0.2) -> void:
		it.game.sound.effect("note", pow(2.0, (semitones - 12) / 12.0), loud)

	func calm(x: float) -> float:
		return x * (0.25 if it.game.view.still else 1.0)

	## 0 to 1 and back over so many seconds after a touch.
	func swell(seconds: float) -> float:
		return sin(clampf(since / seconds, 0.0, 1.0) * PI)


## The last of a stick of chalk. It rolls over.
class Chalk extends End:
	var stub: Node3D

	func build() -> void:
		stub = add("chalk", self, Vector3(0, 0.02, 0.04))
		stub.rotation.y = 0.5

	func touch() -> void:
		sound("carve", 1.5, 0.35)

	func live(_dt: float) -> void:
		var turned := times - 1 + smoothstep(0.0, 1.0, minf(since / 0.9, 1.0)) if times else 0.0
		stub.rotation = Vector3(turned * PI, 0.5 + calm(0.10 * sin(time * 0.7)), calm(0.03 * sin(time * 1.1)))
		stub.position.y = 0.02 + calm(0.006 * sin(time * 1.4)) + 0.05 * swell(0.9)


## A starfish. It waves with whichever arm is nearest.
class Star extends End:
	var arms: Array[Node3D] = []

	func build() -> void:
		add("star")
		for i in 5:
			var arm := add("star_arm")
			arm.rotation.y = i * TAU / 5.0
			arms.append(arm)

	func touch() -> void:
		sound("pat", 1.4, 0.4)

	func live(_dt: float) -> void:
		rotation.y = calm(time * 0.05)
		for i in 5:
			var up := calm(0.05 + 0.05 * sin(time * 0.8 + i * 1.7))
			if times > 0 and i == times % 5:
				up += swell(2.6) * (0.75 + 0.22 * sin(since * 9.0))
			arms[i].rotation.x = -up


## A boot, and whoever lives in it.
class Boot extends End:
	var who: Node3D

	func build() -> void:
		position.y = 0.05
		rotation.y = 0.7
		add("boot")
		who = it.game.look.put_mesh(SeaCupModels.piece("pea_crab"), self, Vector3(0, 0.0, -0.08))
		who.scale = Vector3.ONE * 0.36

	func touch() -> void:
		sound("knock", 1.5, 0.4)
		sound("scuttle", 1.2, 0.4)

	func live(_dt: float) -> void:
		var out := smoothstep(0.35, 0.8, since) * smoothstep(5.5, 4.6, since) if times else 0.0
		who.position.y = lerpf(0.10, 0.275, out)
		who.visible = out > 0.02
		who.rotation.y = -0.4 + 0.7 * sin(since * 1.3) * out


## Five barnacles on a stone, eating. A touch shuts them all, and they come out again one at a time, each with a note.
class Barnacles extends End:
	var fans: Array[Node3D] = []
	var out := 5

	func build() -> void:
		add("rock")
		for at: Vector3 in BucketModels.FANS:
			fans.append(add("fan", self, at))

	func touch() -> void:
		out = 0
		sound("pick", 0.8, 0.4)

	func live(dt: float) -> void:
		for i in 5:
			var open := times == 0 or since > 1.0 + 0.55 * i
			if open and out == i:
				out += 1
				note([0, 4, 7, 9, 12][i])
			var size: float = lerpf(fans[i].scale.y, 1.0 if open else 0.02, 1.0 - exp(-dt * (6.0 if open else 26.0)))
			fans[i].scale = Vector3(lerpf(0.3, 1.0, size), size, lerpf(0.3, 1.0, size))
			fans[i].rotation.x = calm(0.35 * maxf(0.0, sin(time * 2.1 + i * 1.3)))
			fans[i].rotation.y = i * 1.1


## A bell off some boat. It still works.
class Bell extends End:
	var bell: Node3D

	func build() -> void:
		bell = Node3D.new()
		bell.position = Vector3(0, 0.25, 0)
		add_child(bell)
		add("bell", bell, Vector3(0, -0.27, 0))

	func touch() -> void:
		sound("bell", [1.0, 1.125, 1.26, 1.5][times % 4], 0.55)

	func live(_dt: float) -> void:
		bell.rotation = Vector3(0.18, 0, calm(0.03 * sin(time)) + (0.30 * exp(-since * 1.1) * sin(since * 7.0) if times else 0.0))


## A glass float in a net. Something in there is still alight.
class Float extends End:
	var ball: Node3D
	var way := 0.0

	func build() -> void:
		ball = add("float")

	func touch() -> void:
		way += 1.0
		sound("clink", 0.7, 0.4)
		note([0, 7, 4, 12][times % 4], 0.14)

	func live(dt: float) -> void:
		way *= exp(-dt * 0.8)
		ball.rotation.y += dt * (0.12 + way * 3.0)
		ball.position.y = calm(0.012 * sin(time * 1.3)) + 0.05 * exp(-since * 2.5) * sin(since * 8.0) * float(times > 0)
		ball.rotation.z = calm(0.10 * sin(time * 0.9))
		(ball as MeshInstance3D).set_instance_shader_parameter("flash", 0.45 * exp(-since * 1.6) if times else 0.0)


## A bucket. There's a bucket in it, and one in that. In the last one there's a bead.
class Buckets extends End:
	const BESIDE := [Vector3(0, -0.12, 0), Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.0)]
	var all: Array[Node3D] = []
	var out := 0

	func build() -> void:
		for i in 3:
			all.append(add("small_%d" % i))
		all.append(add("bead"))
		for one in all:
			one.position = BESIDE[0] + Vector3(0, 0.03, 0)

	func touch() -> void:
		out = (out + 1) % 4
		sound("wood" if out else "knock", 1.0 + 0.25 * out, 0.45)

	func live(dt: float) -> void:
		for i in 4:
			# Those that are out stand on the rim of the big one, round the front.
			var to: Vector3 = BESIDE[0] + Vector3(0, 0.03, 0)
			if i > 0 and i <= out:
				var a: float = [0.0, -0.95, 0.15, 0.95][i]
				to = Vector3(sin(a) * 0.40, BucketModels.HIGH - BucketModels.WATER, cos(a) * 0.40)
			var far := all[i].position.distance_to(to)
			all[i].position = all[i].position.lerp(to + Vector3(0, minf(far, 0.35) * 0.8, 0), 1.0 - exp(-dt * 6.0))


## A fish. It isn't sure this was the arrangement.
class Fish extends End:
	var fish: Node3D
	var tail: Node3D
	var dots: Array[Node3D] = []
	var round := 0.0
	var fast := 0.5

	func build() -> void:
		fish = it.game.look.put_mesh(SeaCupModels.piece("fish"), self)
		fish.scale = Vector3.ONE * 0.36
		tail = it.game.look.put_mesh(SeaCupModels.piece("fish_tail"), fish, Vector3(0, 0, -0.30))
		for i in 3:
			dots.append(add("dot"))

	func touch() -> void:
		fast = 3.4
		sound("bubble", 1.1, 0.5)

	func live(dt: float) -> void:
		fast = lerpf(fast, 0.5, 1.0 - exp(-dt * 0.9))
		round += dt * fast
		var at := Vector3(cos(round), 0, -sin(round)) * 0.17
		fish.position = at + Vector3(0, 0.025 + calm(0.01 * sin(time * 1.7)) + 0.22 * swell(0.8) * float(times > 0), 0)
		fish.rotation = Vector3(-0.5 * cos(clampf(since / 0.8, 0.0, 1.0) * PI) * float(times > 0 and since < 0.8), round + PI, 0)
		tail.rotation.y = 0.45 * sin(time * (5.0 + fast * 4.0))
		for i in 3:
			var t := (since - 0.7 - 0.25 * i) / 1.2
			dots[i].visible = times > 0 and t > 0.0 and t < 1.0
			dots[i].position = Vector3(0.05 * i - 0.05, 0.02 + 0.2 * t, 0.05)
