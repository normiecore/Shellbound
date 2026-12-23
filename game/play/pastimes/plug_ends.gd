class_name PlugEnds
extends RefCounted
## What is at the bottom of the rock pool at Washing Cove when the water has gone: one of these. They go on by themselves,
## quietly, and can be touched.

const ALL := {
	"village": Village, "garden": Garden, "boat": Boat,
	"bath": Bath, "door": Knock,
	"eye": Eye,
}
const SELDOM := ["bath", "door"]
const RARE := ["eye"]
const ODDS := [0.32, 0.10]
const DRY := 3  ## After this many everyday ones a seldom one comes by itself.


static func kind(id: String) -> int:
	return 2 if id in RARE else int(id in SELDOM)


## Never the same twice running, those seen longest ago first. The first one ever is somebody in the bath.
static func choose(seen: Array) -> String:
	if seen.is_empty():
		return "bath"
	var luck := randf()
	var of := 2 if luck < ODDS[1] else int(luck < ODDS[1] + ODDS[0])
	var lately := seen.slice(-DRY)
	if lately.size() == DRY and lately.all(func(id: String) -> bool: return kind(id) == 0):
		of = maxi(of, 1)
	var last: String = seen[-1]
	var fit := ALL.keys().filter(func(id: String) -> bool: return kind(id) == of and id != last)
	if fit.is_empty():
		fit = ALL.keys().filter(func(id: String) -> bool: return kind(id) == 0 and id != last)
	fit.shuffle()
	fit.sort_custom(func(a: String, b: String) -> bool: return seen.rfind(a) < seen.rfind(b))
	return fit.slice(0, maxi(1, ceili(fit.size() * 0.5))).pick_random()


static func make(id: String, owner: Node) -> ShellRooms.Den:
	var one: ShellRooms.Den = (ALL[id] as GDScript).new()
	one.it = owner
	one.still = owner.game.view.still
	one.build()
	return one


class Bottom extends ShellRooms.Den:
	var bare := false  ## Whether it brings a floor of its own.
	var seen := 0.0  ## Seconds since the water went.

	func add(id: String, to: Node3D = self, at := Vector3.ZERO, shadow := false) -> MeshInstance3D:
		return it.game.look.put_mesh(PlugModels.piece(id), to, at, shadow)

	func on_floor(x: float, z: float) -> Vector3:
		return Vector3(x, PlugModels._height(Vector2(x, z).length()) - 0.01, z)


## A village of limpets. They have gone to bed, or they are just getting up.
class Village extends Bottom:
	const WHERE := [[-0.78, 0.22, 0, 1.0], [0.72, 0.36, 1, 0.92], [-0.28, 0.78, 2, 0.80], [0.36, -0.42, 0, 0.86], [-0.70, -0.62, 1, 0.94], [1.02, -0.40, 2, 0.80]]
	var lit: Array[Node3D] = []
	var on: Array[bool] = []
	var bell: Node3D
	var rung := 9.0
	var next := 2.5

	func build() -> void:
		for i in WHERE.size():
			var w: Array = WHERE[i]
			var house := add("house%d" % w[2], self, on_floor(w[0], w[1]), true)
			house.scale = Vector3.ONE * w[3]
			house.rotation.y = -0.5 * w[0]
			lit.append(add("lights", house))
			on.append(i % 3 == 0)
			lit[i].visible = on[i]
			spots.append([house, 0.34, 0.25])
		bell = add("tower", self, on_floor(-0.12, -0.95), true)
		spots.append([bell, 0.42, 0.7])

	func touch(i: int) -> void:
		next = 6.0
		if i == WHERE.size():
			rung = 0.0
			hear("bell", 0.8, 0.35)
			for k in WHERE.size():  # All of them look who that is.
				var tween := create_tween()
				tween.tween_interval(0.5 + 0.22 * k)
				tween.tween_callback(_light.bind(k, not on.all(func(o: bool) -> bool: return o) or k > 1))
			return
		_light(i, not on[i])

	func _light(i: int, yes: bool) -> void:
		if on[i] == yes:
			return
		on[i] = yes
		lit[i].visible = yes
		hear("lamp_on" if yes else "lamp_off", 1.1, 0.25)
		note(ShellRooms.SCALE[i] + (4 if yes else 0), 0.09)

	func live(dt: float) -> void:
		next -= dt
		if next <= 0.0:
			next = randf_range(4.0, 9.0)
			_light(randi() % on.size(), randf() < 0.6)
		rung += dt
		bell.rotation.z = calm(0.05 * exp(-rung * 1.5) * sin(rung * 9.0))


## Anemones. They shut when they are touched, and think it over.
class Garden extends Bottom:
	const WHERE := [[-0.80, 0.10, 1.0], [0.02, 0.62, 0.86], [0.82, 0.02, 1.05], [-0.34, -0.72, 1.35], [0.52, -0.86, 1.20]]
	var crowns: Array[Node3D] = []
	var shut: Array[float] = []

	func build() -> void:
		for i in WHERE.size():
			var w: Array = WHERE[i]
			var body := add("column", self, on_floor(w[0], w[1]), true)
			body.scale = Vector3.ONE * w[2]
			crowns.append(add("crown%d" % i, body, Vector3(0, 0.50, 0), true))
			shut.append(-1.2 - 0.45 * i)
			spots.append([body, 0.44, 0.7])

	func touch(i: int) -> void:
		shut[i] = 0.0
		note(ShellRooms.SCALE[i + 2] - 5, 0.18, "pluck")

	func live(dt: float) -> void:
		for i in crowns.size():
			var before := shut[i]
			shut[i] += dt
			if before < 2.4 and shut[i] >= 2.4 or before < 0.0 and shut[i] >= 0.0:
				if before < 0.0:
					shut[i] = 2.4  # Each opens for the first time by itself.
				note(ShellRooms.SCALE[i + 2] + 7, 0.09)
			var open := smoothstep(2.4, 3.6, shut[i]) if shut[i] > 1.0 else (1.0 - smoothstep(0.0, 0.14, shut[i]) if shut[i] >= 0.0 else 0.0)
			crowns[i].scale = Vector3(lerpf(0.34, 1.0, open), lerpf(0.55, 1.0, open), lerpf(0.34, 1.0, open))
			crowns[i].rotation = Vector3(calm(0.09 * sin(time * 0.9 + i)), 0.3 * i + 0.5 * (1.0 - open), calm(0.09 * cos(time * 0.75 + i * 2.0)))


## A steamer that was sailing here a minute ago. The captain takes it well.
class Boat extends Bottom:
	var boat: Node3D
	var captain: Node3D
	var steam: Array = []
	var since := 9.0
	var turned := 0.0

	func build() -> void:
		boat = Node3D.new()
		add_child(boat)
		boat.position = on_floor(0, 0) + Vector3(0, 0.03, 0)
		add("boat", boat, Vector3.ZERO, true)
		captain = add("captain", boat, Vector3(0, 0.33, 0.42), true)
		for i in 4:
			steam.append([it.game.look.put_mesh(SkyStringModels.piece("puff"), self, Vector3.ZERO, false), 9.0])
			steam[i][0].material_override = it.cloud_paint()
			steam[i][0].visible = false
		spots.append([Vector3(0.0, 0.55, -0.15), 0.62])
		spots.append([Vector3(0.40, 0.60, 0.42), 0.40])

	func touch(i: int) -> void:
		if i == 1:
			turned = 4.0
			it.game.sound.effect("crab_ask", 1.6, 0.25)
			return
		since = 0.0
		hear("whale", 1.9, 0.35)
		for k in steam.size():
			steam[k][1] = -0.42 * k
			steam[k][0].position = boat.transform * Vector3(0.10 * sin(k * 2.2), 1.02, -0.27)

	func live(dt: float) -> void:
		since += dt
		turned = maxf(0.0, turned - dt)
		var afloat := smoothstep(1.6, 0.0, seen)  # Set down by the last of the water.
		boat.rotation = Vector3(calm(0.05 * sin(time * 2.0)) * afloat, 0.95 + calm(0.06 * sin(time * 0.9)) * afloat, 0.20 * (1.0 - afloat) + calm(0.05 * exp(-since * 2.0) * sin(since * 20.0)))
		boat.position.y = on_floor(0, 0).y + 0.03 + 0.10 * afloat
		var to := -1.0 if turned > 0.0 else 0.7 * sin(time * 0.35)  # Towards you, or the horizon, which has gone.
		captain.rotation.y = lerp_angle(captain.rotation.y, to, 1.0 - exp(-dt * 4.0))
		captain.position.y = 0.33 + calm(0.05 * absf(sin(turned * 7.0)) * float(turned > 3.1))
		for s: Array in steam:
			s[1] += dt
			var t: float = s[1] / 1.9
			s[0].visible = t > 0.0 and t < 1.0
			if t > 0.0:
				s[0].position += Vector3(0.30, 0.62, 0) * dt
			s[0].scale = Vector3.ONE * maxf(0.01, 0.17 * sin(clampf(t, 0.0, 1.0) * PI) * (0.6 + t))


## It was somebody's bath.
class Bath extends Bottom:
	var body: Node3D
	var curtain: Node3D
	var duck: Node3D
	var since := 9.0
	var quack := 9.0
	var scrub := 0.0

	func build() -> void:
		add("tub", self, Vector3(0, 0.0, -0.05), true)
		body = add("bather", self, Vector3(-0.10, 0, -0.12), true)
		duck = add("duck", self, Vector3(0.42, 0.62, 0.22), true)
		add("rail", self, Vector3(0, 0, 0.10), true)
		curtain = add("curtain", self, Vector3(-1.0, 0, 0.76), true)
		spots.append([duck, 0.20, 0.10])
		spots.append([Vector3(-0.10, 0.92, 0.0), 0.75])

	func touch(i: int) -> void:
		if i == 0 and since > 3.4:
			quack = 0.0
			hear("chirp", 1.5, 0.3)
		elif i == 1 and since > 3.8:
			since = 0.0
			hear("cloth", 1.0, 0.5)
			it.game.sound.effect("crab_ask", 1.15, 0.4)

	func live(dt: float) -> void:
		var before := since
		since += dt
		if before < 3.1 and since >= 3.1:
			hear("cloth", 1.15, 0.4)
		quack += dt
		var k := smoothstep(0.0, 0.35, since) * smoothstep(3.7, 3.1, since)
		curtain.scale.x = lerpf(0.13, 1.02, k)
		# Up over the curtain, to see if you have gone.
		var peep := smoothstep(1.0, 1.3, since) * smoothstep(3.0, 2.7, since)
		var busy := 1.0 - smoothstep(0.0, 0.3, since) * smoothstep(4.6, 4.0, since)
		scrub += dt * busy
		body.position.y = lerpf(0.0, -0.16, k) + 0.16 * peep + calm(0.02 * sin(scrub * 5.0)) * busy
		body.rotation = Vector3(0, 0.28 * sin(since * 4.0) * peep, calm(0.09 * sin(scrub * 5.0)) * busy)
		if busy > 0.9 and fposmod(scrub, 5.0) < 1.6 and fposmod(scrub * 5.0, TAU) < dt * 5.0:
			hear("brush", 1.3, 0.12)
		duck.position.y = 0.61 + calm(0.015 * sin(time * 1.7)) + 0.12 * exp(-quack * 3.0) * absf(sin(quack * 9.0))
		duck.rotation.y = 0.5 * sin(time * 0.4) + quack * 9.0 * float(quack < TAU / 9.0)


## A door. Knock, and see who is in.
class Knock extends Bottom:
	var leaf: Node3D
	var who: Node3D
	var since := 99.0
	var blink := 0.0

	func build() -> void:
		add("frame", self, Vector3(0, 0, -0.35), true)
		who = add("someone", self, Vector3(0, 0.55, -0.27))
		leaf = add("leaf", self, Vector3(-0.60, 0.72, -0.27), true)
		spots.append([Vector3(0, 0.72, -0.2), 0.75])

	func touch(_i: int) -> void:
		if since < 7.5:
			return
		since = 0.0
		hear("knock_door", 1.0, 0.6)

	func live(dt: float) -> void:
		var before := since
		since += dt
		if before < 1.3 and since >= 1.3:
			hear("creak", 1.1, 0.35)
		if before < 2.2 and since >= 2.2:
			it.game.sound.effect("crab_sleepy", 1.0, 0.4)
		if before < 6.5 and since >= 6.5:
			hear("close", 1.0, 0.35)
		var open := smoothstep(1.2, 2.0, since) * smoothstep(6.8, 6.1, since)
		leaf.rotation.y = -1.75 * open
		leaf.position.x = -0.60 + calm(0.012 * sin(since * 60.0)) * float(since < 0.35)
		who.visible = open > 0.02
		var lean := smoothstep(1.9, 2.6, since) * smoothstep(6.2, 5.6, since)
		who.position = Vector3(0.06, 0.62 + calm(0.012 * sin(time * 1.5)), lerpf(-0.30, 0.02, lean))
		who.rotation = Vector3(0.12 * lean, 0.45 * sin(maxf(0.0, since - 2.8) * 1.5) * lean, calm(0.05 * sin(time)))
		# Two slow blinks.
		var b := absf(since - 3.4) < 0.09 or absf(since - 4.6) < 0.09
		who.scale = Vector3.ONE * Vector3(1.0, 0.97 if b else 1.0, 1.0)


## It was never the bottom.
class Eye extends Bottom:
	const LIES := 0.36
	var ball: Node3D
	var lids: Array[Node3D] = []
	var open := 0.0
	var since := 99.0
	var way := Vector2.ZERO

	func build() -> void:
		bare = true
		add("skin", self, Vector3.ZERO, true)
		ball = add("eye", self, Vector3(0, LIES - 0.42, 0))
		for s: float in [1.0, -1.0]:
			var lid := Node3D.new()
			add_child(lid)
			lid.position = ball.position
			lid.scale = Vector3(1.0, 1.0, s)
			add("lid", lid)
			lids.append(lid)
		spots.append([Vector3(0, 0.45, 0), 1.3])

	func touch(_i: int) -> void:
		if since < 2.0:
			return
		since = 0.0
		hear("whale", 0.8, 0.3)

	func live(dt: float) -> void:
		since += dt
		var before := open
		open = move_toward(open, 1.0 if seen > 1.4 else 0.0, dt * 0.38)
		if before == 0.0 and open > 0.0:
			hear("whale", 0.65, 0.4)
		var by_itself := fposmod(seen, 7.3)
		var shut := maxf(smoothstep(0.0, 0.25, since) * smoothstep(1.3, 0.6, since), smoothstep(0.0, 0.12, by_itself) * smoothstep(0.5, 0.25, by_itself) * float(seen > 8.0))
		var wide := smoothstep(0.0, 1.0, open) * (1.0 - shut)
		for i in 2:
			lids[i].rotation.x = 1.02 * wide * (-1.0 if i == 0 else 1.0)
		# It looks about, and then at you, which is most of the time.
		var step_ := int(seen / 2.6) % 5
		var to: Vector2 = [Vector2(0.0, 0.62), Vector2(-0.38, 0.40), Vector2(0.0, 0.62), Vector2(0.36, 0.50), Vector2(0.0, 0.66)][step_]
		way = way.lerp(to, 1.0 - exp(-dt * 5.0))
		ball.rotation = Vector3(way.y, 0, -way.x)
