class_name StringEnds
extends RefCounted
## What the string on Grass Shoulder can be tied to, above the clouds: one small scene each. They have all the time in
## the world, and a touch always gets an answer.

const ALL := {  ## Which it is, and at which hours it is there.
	"kite": [Kite, "dawn day dusk"],
	"kettle": [Kettle, "dawn day dusk night"],
	"washing": [Washing, "dawn day dusk"],
	"boat": [Boat, "dawn day dusk night"],
	"bed": [Bed, "dawn day dusk night"],
	"whale": [Whale, "dawn day dusk night"],
	"star": [Star, "dusk night"],
	"tower": [Tower, "dawn day dusk night"],
	"frog": [Frog, "dawn day dusk night"],
}
const SELDOM := ["bed", "whale", "star"]
const RARE := ["tower", "frog"]
const ODDS := [0.30, 0.10]  ## How often it is one of the seldom ones, and one of the rare ones.
const DRY := 4  ## After this many everyday ones a seldom one comes by itself.


static func kind(id: String) -> int:
	return 2 if id in RARE else int(id in SELDOM)


static func about(light: String, of: int) -> Array:
	return ALL.keys().filter(func(id: String) -> bool: return kind(id) == of and light in (ALL[id][1] as String).split(" "))


## Never the same twice running, those seen longest ago first. The first one ever is a seldom one.
static func choose(light: String, seen: Array) -> String:
	var luck := randf()
	var of := 2 if luck < ODDS[1] else int(luck < ODDS[1] + ODDS[0])
	var lately := seen.slice(-DRY)
	if seen.is_empty():
		of = 1
	elif lately.size() == DRY and lately.all(func(id: String) -> bool: return kind(id) == 0):
		of = maxi(of, 1)
	var fit := about(light, of).filter(func(id: String) -> bool: return seen.is_empty() or id != seen[-1])
	if fit.is_empty():
		fit = about(light, 0).filter(func(id: String) -> bool: return id != seen[-1])
	fit.shuffle()
	fit.sort_custom(func(a: String, b: String) -> bool: return seen.rfind(a) < seen.rfind(b))
	return fit.slice(0, maxi(1, ceili(fit.size() * 0.5))).pick_random()


static func make(id: String, owner: Node) -> End:
	var one: End = (ALL[id][0] as GDScript).new()
	one.it = owner
	one.still = owner.game.view.still
	one.build()
	return one


class End extends Node3D:
	var it: Node  ## The pastime, for its look and its sounds.
	var still := false  ## For players who want less movement.
	var time := 0.0
	var since := 99.0  ## Seconds since it was touched.
	var times := 0
	var middle := Vector3(0, 1.3, 0)  ## What a touch is measured from, and the view looks at.
	var wide := 1.9
	var _puffs: MultiMeshInstance3D

	func build() -> void:
		pass

	func live(_dt: float) -> void:
		pass

	func touch() -> void:
		pass

	## Where the string is tied, in the space of the scene.
	func tied() -> Vector3:
		return Vector3.ZERO

	func add(id: String, to: Node3D = self, at := Vector3.ZERO, shadow := true) -> MeshInstance3D:
		return it.game.look.put_mesh(SkyStringModels.piece(id), to, at, shadow)

	func borrow(id: String, to: Node3D = self, at := Vector3.ZERO) -> MeshInstance3D:
		return it.game.look.put_mesh(SeaCupModels.piece(id), to, at)

	func puffs(count: int) -> void:
		_puffs = MultiMeshInstance3D.new()
		_puffs.multimesh = MultiMesh.new()
		_puffs.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_puffs.multimesh.mesh = SkyStringModels.piece("puff")
		_puffs.multimesh.instance_count = count
		_puffs.material_override = it.white
		_puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_puffs.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(60, 40, 60))
		add_child(_puffs)
		for i in count:
			puff(i, Vector3.ZERO, 0.0)

	func puff(i: int, at: Vector3, size: float) -> void:
		_puffs.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(size, 0.0001)), at))

	func sound(what: String, pitch := 1.0, loud := 0.5) -> void:
		it.game.sound.effect(what, pitch, loud)

	func note(semitones: int, loud := 0.16) -> void:
		it.note(semitones, loud)

	## 0 to 1 and back over so many seconds after a touch.
	func swell(seconds: float) -> float:
		return sin(clampf(since / seconds, 0.0, 1.0) * PI)

	func calm(x: float) -> float:
		return x * (0.25 if still else 1.0)


# --- Everyday ---------------------------------------------------------------------------------------------------------


## A kite with a face. Touch it and it turns over in the air, tail and all.
class Kite extends End:
	var body := Node3D.new()
	var tail: Array[Node3D] = []
	var trail: Array[Vector3] = []
	var by := 1.0  ## Which way round it goes: the other way each time.

	func build() -> void:
		add_child(body)
		add("kite", body)
		for i in 7:
			tail.append(add("tail", self))
			trail.append(Vector3(0, 1.5 - i * 0.4, -0.5))
		middle = Vector3(0, 2.4, 0)
		wide = 2.0

	func touch() -> void:
		if since > 1.6:
			since = 0.0
			by = -by
			sound("cloth", 0.9, 0.8)
			sound("flap", 0.8, 0.5)

	func tied() -> Vector3:
		return body.transform * Vector3(0, 0.30, 0.10)

	func live(dt: float) -> void:
		var k := smoothstep(0.0, 1.0, clampf(since / 1.6, 0.0, 1.0)) if since < 1.6 else 0.0
		var round_ := Vector3(sin(k * TAU), 1.0 - cos(k * TAU), 0) * 0.85 * (0.0 if still else 1.0)
		body.position = Vector3(calm(0.45 * sin(time * 0.52)) + round_.x * by, 2.55 + calm(0.16 * sin(time * 0.83)) + round_.y, calm(0.3 * sin(time * 0.37)))
		body.rotation = Vector3(-0.22 + calm(0.10 * sin(time * 0.9)), calm(0.25 * sin(time * 0.41)), calm(0.16 * sin(time * 0.67)) - k * TAU * by * float(not still))
		var from: Vector3 = body.transform * Vector3(0, -1.55, 0)
		for i in tail.size():
			var way := trail[i] - from + Vector3(calm(sin(time * 1.9 - i * 0.7)) * 0.35, -1.1, -0.5) * dt * 3.0
			trail[i] = from + way.normalized() * 0.42
			tail[i].position = trail[i]
			tail[i].rotation.z = sin(time * 2.1 - i) * 0.4 + atan2(way.x, -way.y)
			from = trail[i]


## So that is where they come from. Touch it and it whistles, and the next cloud is somebody.
class Kettle extends End:
	const SPOUT := Vector3(1.85, 1.65, 0)
	const SHAPES := [  # Rings of balls that look like something: x, y, size.
		[[-0.62, 0.0, 0.34], [-0.12, 0.03, 0.52], [0.48, 0.03, 0.56], [1.0, 0.0, 0.38], [-1.18, 0.30, 0.27], [-1.52, 0.60, 0.24], [-1.18, -0.28, 0.27], [-1.52, -0.56, 0.24], [0.15, 0.66, 0.22], [-0.18, 0.62, 0.15]],  # A fish.
		[[0.0, 0.0, 0.70], [-0.55, 0.0, 0.5], [0.55, 0.0, 0.5], [-1.1, 0.55, 0.32], [1.1, 0.55, 0.32], [-0.3, 0.72, 0.17], [0.3, 0.72, 0.17], [-0.7, -0.5, 0.2], [0.7, -0.5, 0.2], [-0.25, -0.65, 0.2], [0.25, -0.65, 0.2]],  # A crab.
		[[-0.45, -0.05, 0.5], [0.15, -0.1, 0.52], [0.55, 0.0, 0.44], [0.0, -0.55, 0.36], [1.05, 0.25, 0.2], [1.2, -0.05, 0.2], [1.0, -0.3, 0.2], [-0.5, 0.42, 0.22], [0.0, 0.45, 0.24], [0.5, 0.42, 0.22]],  # A teacup.
	]
	var body := Node3D.new()
	var shape := 0
	var whistle := 99.0

	func build() -> void:
		add_child(body)
		add("kettle", body)
		body.rotation.y = 0.25
		puffs(20)
		middle = Vector3(0, 1.2, 0)

	func touch() -> void:
		if since > 7.0:
			since = 0.0
			shape = randi() % SHAPES.size() if times < 2 else (shape + 1) % SHAPES.size()
			sound("kettle", 1.0, 0.45)
			if Links.cloud(it.game.sim):
				it.say(it.game.words.links.cloud, 5.0)
		else:
			sound("clay", 0.7, 0.5)
			whistle = 0.0

	func tied() -> Vector3:
		return body.transform * Vector3(-0.60, 2.0, 0)

	func live(dt: float) -> void:
		whistle += dt
		var shake := maxf(swell(1.6) * float(since < 1.6), exp(-whistle * 5.0))
		body.rotation.z = calm(0.05 * sin(time * 31.0) * shake)
		body.position.y = -0.12 + calm(0.03 * sin(time * 1.1))
		var from := body.transform * SPOUT
		for i in 8:  # The usual ones: up, away, and down into the rest of them.
			var t := fposmod(time * 0.115 + i / 8.0, 1.0)
			var at := from + Vector3(0.3 + t * 5.5, sin(t * PI * 0.62) * 2.1 - t * t * 1.6, -t * 3.5 + 0.35 * sin(i * 2.4))
			puff(i, at, 0.62 * smoothstep(0.0, 0.35, t) * (0.75 + 0.35 * absf(sin(i * 1.7))) * smoothstep(1.0, 0.92, t))
		var t := clampf((since - 0.7) / 6.3, 0.0, 1.0)
		var middle_ := from + Vector3(0.1 - 2.1 * smoothstep(0.0, 0.5, t), 0.5 + 2.1 * smoothstep(0.0, 0.45, t) + t * 0.8, 0.2)
		for i in 12:
			var parts: Array = SHAPES[shape]
			if i >= parts.size() or t <= 0.0 or t >= 1.0:
				puff(8 + i, Vector3.ZERO, 0.0)
				continue
			var p: Array = parts[i]
			var open := smoothstep(0.05, 0.42, t)
			var swim := 0.10 * sin(time * 3.0 + p[0] * 2.0) * open
			puff(8 + i, middle_ + Vector3(p[0], p[1] + swim, 0.12 * sin(i * 2.0)) * open, p[2] * smoothstep(0.0, 0.3, t) * smoothstep(1.0, 0.86, t))


## Somebody's washing day. A touch sets it all swinging, one after another.
class Washing extends End:
	var all: Array[Node3D] = []
	var speed: Array[float] = []

	func build() -> void:
		add("line")
		for i in 4:
			var x: float = [-1.35, -0.55, 0.32, 1.42][i]
			all.append(add(["sock0", "sock1", "sheet", "sock2"][i], self, Vector3(x, 2.24 + absf(x) * 0.045, 0)))
			speed.append(0.0)
		rotation.y = 0.22
		scale = Vector3.ONE * 0.86
		position.z = -0.6
		wide = 2.4

	func touch() -> void:
		since = 0.0
		sound("cloth", 1.0, 0.7)
		for i in all.size():
			var tween := create_tween()
			tween.tween_interval(0.13 * i)
			tween.tween_callback(func() -> void:
				speed[i] += 5.5 if not still else 1.0
				note([7, 9, 12, 16][i], 0.09))

	func tied() -> Vector3:
		return transform * Vector3(-2.0, 2.2, 0)

	func live(dt: float) -> void:
		for i in all.size():
			speed[i] += (-all[i].rotation.x * 16.0 + calm(1.6 * sin(time * 1.3 + i * 0.8) + 1.1)) * dt
			speed[i] *= exp(-dt * 1.3)
			all[i].rotation.x += speed[i] * dt
			all[i].rotation.z = calm(0.06 * sin(time * 1.7 + i * 2.0))


## A paper boat riding at anchor. Touch it, and something jumps over it.
class Boat extends End:
	var body := Node3D.new()

	func build() -> void:
		add_child(body)
		borrow("boat", body).scale = Vector3.ONE * 2.1
		body.rotation.y = 0.9
		puffs(16)
		middle = Vector3(0, 1.0, 0)

	func touch() -> void:
		if since > 3.2:
			since = 0.0
			sound("bell", 1.2, 0.4)

	func tied() -> Vector3:
		return body.transform * Vector3(0, 0.80, 1.36)

	func live(_dt: float) -> void:
		var hit := exp(-since * 1.2) * sin(since * 6.0)
		body.position.y = 0.05 + calm(0.14 * sin(time * 0.9))
		body.rotation = Vector3(calm(0.08 * sin(time * 0.9 + 0.8) + 0.22 * hit), 0.9 + calm(0.2 * sin(time * 0.23)), calm(0.07 * sin(time * 0.7) + 0.18 * hit))
		var t := (since - 0.35) / 2.4
		for i in 16:
			if t < -0.1 or t > 1.35:
				puff(i, Vector3.ZERO, 0.0)
				continue
			if i < 10:  # A fish made of the same as everything here.
				var p: Array = Kettle.SHAPES[0][i]
				var k: float = t - float(p[0]) * -0.055
				var arc := Vector3(-2.7 + 5.4 * k, sin(k * PI) * 3.7 - 0.9, -1.1)
				var slope := atan2(cos(k * PI) * PI * 3.7, 5.4) * 0.8
				puff(i, arc + Vector3(0, float(p[1]), 0).rotated(Vector3.BACK, slope) * 0.85, float(p[2]) * 0.85)
			else:  # And the splash it makes, going out and coming in.
				var a := i * 1.05
				var s := clampf((t - (0.0 if i < 13 else 0.95)) / 0.35, 0.0, 1.0)
				puff(i, Vector3((-2.7 if i < 13 else 2.7) + cos(a) * s * 1.1, sin(s * PI) * 1.2 - 0.5, -0.7 + sin(a) * s), 0.24 * sin(s * PI))


# --- Seldom -----------------------------------------------------------------------------------------------------------


## Somebody asleep. The string is tied to the bedpost so that it doesn't drift off.
class Bed extends End:
	var body := Node3D.new()
	var cover: Node3D
	var feet: Array[Node3D] = []
	var out := 0.0

	func build() -> void:
		add_child(body)
		add("bed", body)
		cover = add("cover", body)
		for x: float in [-0.17, 0.17]:
			feet.append(add("foot", body, Vector3(x, 0.86, 1.1)))
		body.rotation.y = -0.95
		body.scale = Vector3.ONE * 0.86
		body.position.y = 0.05
		puffs(3)
		middle = Vector3(0, 1.0, 0)

	func touch() -> void:
		since = 0.0
		sound("creak", 0.9, 0.45)
		sound("place_cloth", 1.0, 0.4)

	func tied() -> Vector3:
		return body.transform * Vector3(0.85, 0.85, 1.45)

	func live(dt: float) -> void:
		var breath := 0.5 + 0.5 * sin(time * 1.15)
		cover.scale.y = 1.0 + 0.045 * breath
		cover.position.y = -0.03 * breath
		body.position.y = 0.05 + calm(0.07 * sin(time * 0.5))
		body.rotation.z = calm(0.025 * sin(time * 0.43))
		out = move_toward(out, float(since > 0.25 and since < 5.5), dt * (2.2 if since < 5.5 else 0.6))
		var k := smoothstep(0.0, 1.0, out)
		for i in 2:
			feet[i].visible = k > 0.01
			feet[i].position.z = lerpf(1.0, 1.52, k)
			var wag := sin(since * 5.5 + i * PI) * 0.35 * smoothstep(0.6, 1.2, since) * smoothstep(4.6, 3.8, since)
			feet[i].rotation = Vector3(0.10 + calm(wag), (0.18 if i else -0.18), 0)
		for i in 3:  # Breath, or a dream, going up.
			var t := fposmod(time * 0.18 + i / 3.0, 1.0)
			var at := body.transform * Vector3(0.1 + 0.25 * sin(t * 5.0), 1.35 + t * 1.9, -0.9)
			puff(i, at, 0.17 * sin(t * PI) * (0.7 + 0.6 * t))


## It has the string round its tail, for some reason, and comes round to see who pulled.
class Whale extends End:
	var body := Node3D.new()
	var tail: Node3D
	var way := 2.4

	func build() -> void:
		add_child(body)
		borrow("whale", body).scale = Vector3.ONE * 3.0
		tail = Node3D.new()
		body.add_child(tail)
		tail.position = Vector3(0, 0.30, -1.68)
		borrow("whale_tail", tail).scale = Vector3.ONE * 3.0
		puffs(16)
		wide = 3.6

	func touch() -> void:
		if since > 4.0:
			since = 0.0
			sound("whale", 1.25, 0.55)

	func tied() -> Vector3:
		return body.transform * Vector3(0, 0.30, -1.8)

	func live(dt: float) -> void:
		way += dt * calm(0.16)
		var dive := sin(time * 0.35)
		body.position = Vector3(sin(way) * 2.4, 0.35 + calm(0.5 * dive), cos(way) * 1.8 - 2.6)
		body.rotation = Vector3(calm(-0.16 * cos(time * 0.35)), way + PI * 0.5, calm(0.10 * sin(time * 0.5)))
		tail.rotation.x = calm(0.30 * sin(time * 1.6))
		middle = body.position + Vector3(0, 0.3, 0)
		for i in 16:  # It breathes out what it swims in.
			var t := (since - 0.25 - i * 0.05) / 2.2
			if t <= 0.0 or t >= 1.0:
				puff(i, Vector3.ZERO, 0.0)
				continue
			var a := i * 2.4
			var from := body.transform * Vector3(0, 0.85, 0.5)
			puff(i, from + Vector3(cos(a) * t * 1.5, 3.4 * sin(t * PI * 0.72), sin(a) * t * 1.5), 0.30 * sin(t * PI))


## Tied up so that it will not fall, or because it once did. It hums, and the others answer.
class Star extends End:
	const COUNT := 5
	var body := Node3D.new()
	var falling: Array[Node3D] = []

	func build() -> void:
		add_child(body)
		add("star", body)
		for i in COUNT:
			var one := add("star", self, Vector3.ZERO, false)
			one.visible = false
			falling.append(one)
		middle = Vector3(0, 2.0, 0)

	func touch() -> void:
		if since > 1.2:
			since = 0.0
			for i in 4:
				var tween := create_tween()
				tween.tween_interval(0.16 * i)
				tween.tween_callback(note.bind([12, 16, 19, 24][i], 0.15))

	func tied() -> Vector3:
		return body.transform * Vector3(0, -0.45, 0)

	func live(_dt: float) -> void:
		var hit := exp(-since * 1.6)
		body.position = Vector3(calm(0.25 * sin(time * 0.4)), 2.1 + calm(0.18 * sin(time * 0.7)) + calm(0.25 * hit * sin(since * 7.0)), 0)
		body.rotation = Vector3(calm(0.08 * sin(time * 0.6)), calm(0.35 * sin(time * 0.33)), calm(0.12 * sin(time * 0.5)))
		body.scale = Vector3.ONE * (1.0 + 0.03 * sin(time * 1.4) + 0.10 * hit)
		for i in COUNT:  # Far off, one after another.
			var t := (since - 0.9 - i * 0.55) / 1.5
			falling[i].visible = t > 0.0 and t < 1.0 and times > 0
			if falling[i].visible:
				var a := -0.7 + i * 0.37 + 0.2 * sin(i * 4.0)
				var from: Vector3 = it.ahead(a, 58.0) + Vector3(0, 34.0 - 3.0 * (i % 3), 0)
				falling[i].position = from + it.ahead(a + PI * 0.5, 24.0) * t + Vector3(0, -17.0 * t, 0)
				falling[i].rotation.z = t * 5.0
				falling[i].scale = Vector3.ONE * 1.3 * sin(t * PI)


# --- Rare -------------------------------------------------------------------------------------------------------------


## A lighthouse for whoever sails up here. Its windows are lit one at a time, and then another one answers it.
class Tower extends End:
	var body := Node3D.new()
	var beam: Node3D
	var panes: Array[Node3D] = []
	var far := Node3D.new()
	var far_beam: Node3D
	var on := 0
	var answer := 0.0

	func build() -> void:
		add_child(body)
		add("tower", body)
		add("lamp", body, Vector3(0, 3.20, 0), false)
		beam = add("beam", body, Vector3(0, 3.20, 0), false)
		for i in 3:
			panes.append(add("pane%d" % i, body, Vector3.ZERO, false))
			panes[i].visible = false
		add_child(far)
		far.position = it.ahead(0.32, 46.0) + Vector3(0, 1.6, 0)
		far.scale = Vector3.ONE * 1.7
		add("tower", far)
		add("lamp", far, Vector3(0, 3.20, 0), false)
		far_beam = add("beam", far, Vector3(0, 3.20, 0), false)
		far.visible = false
		body.scale = Vector3.ONE * 0.86
		body.position.y = -0.15
		middle = Vector3(0, 1.9, 0)

	func touch() -> void:
		since = 0.0
		if on < 3:
			panes[on].visible = true
			on += 1
			sound("lamp_on", 1.0, 0.5)
			note([12, 16, 19][on - 1], 0.13)
		else:
			sound("bell", 0.8, 0.35)

	func tied() -> Vector3:
		return body.transform * Vector3(-0.68, 2.86, 0.2)

	func live(dt: float) -> void:
		beam.rotation.y = time * (0.45 if not still else 0.08)
		if on == 3 and since > 1.1 and answer == 0.0:
			answer = 0.01
			sound("bell", 0.6, 0.18)
		if answer > 0.0:
			answer = minf(1.0, answer + dt * 0.5)
			far.visible = true
			var k := smoothstep(0.0, 1.0, answer)
			far.position.y = lerpf(-6.0, 1.6, k)
			far_beam.rotation.y = -time * (0.45 if not still else 0.08) + 1.0


## Somebody with a rod, at the other end of all that string. It lifts its hat, and goes on fishing.
class Frog extends End:
	var body := Node3D.new()
	var hat: Node3D
	var arm: Node3D
	var rod: Node3D
	var hold: Node3D

	func build() -> void:
		add_child(body)
		add("frog", body)
		hat = add("frog_cap", body, Vector3(0, 1.98, 0))
		arm = add("frog_arm", body, Vector3(-0.42, 1.20, 0.05))
		hold = add("frog_arm", body, Vector3(0.42, 1.20, 0.05))
		rod = Node3D.new()
		body.add_child(rod)
		rod.position = Vector3(0.42, 0.98, 0.55)
		var cane: MeshInstance3D = it.game.look.put_mesh(SeaCupModels.rod(SeaCupModels.LINE), rod)
		cane.rotation.y = PI * 0.5
		cane.scale = Vector3.ONE * 0.62
		body.rotation.y = -0.85
		body.position = it.ahead(PI * 0.5, 1.0)
		middle = body.position + Vector3(0, 1.4, 0)

	func touch() -> void:
		if since > 2.6:
			since = 0.0
			sound("creature_pool_turtle", 1.3, 0.35)
			note(12, 0.08)

	func tied() -> Vector3:
		var last: Vector3 = SeaCupModels.LINE[-1]
		return body.transform * (rod.transform * (Basis(Vector3.UP, PI * 0.5) * last * 0.62))

	func live(_dt: float) -> void:
		var k := smoothstep(0.0, 0.45, since) * smoothstep(2.6, 2.0, since)
		arm.rotation = Vector3(-2.5 * k, 0, 0.12 * k)
		arm.scale = Vector3.ONE * (1.0 + 0.45 * k)
		hat.position = Vector3(-0.22 * k, 1.98 + 0.30 * k, 0.05 * k)
		hat.rotation.z = 0.25 * k
		rod.rotation.x = calm(0.035 * sin(time * 0.8))
		body.rotation.z = calm(0.015 * sin(time * 0.6))
